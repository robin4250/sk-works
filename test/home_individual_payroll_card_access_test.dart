import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'scoped_required_document_attention_test.dart' as fixture;
import 'package:sk_works/features/people/member_card_permission.dart';

class CardFixture extends fixture.Fixture {
  Object? cardResponse = {
    'contract_version': 2,
    'company_id': fixture.company,
    'cards': {'payroll_settings': 'read'},
  };
  @override
  Future<http.Response> respond(http.Request request) async {
    final name = request.url.path;
    if (name == '/rest/v1/rpc/my_member_card_access') {
      requests.add(request);
      expect(jsonDecode(request.body), {'p_company_id': fixture.company});
      return http.Response(
        jsonEncode(unavailable ? {'code': 'PGRST202'} : cardResponse),
        unavailable ? 404 : 200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }
    if (name == '/rest/v1/rpc/my_tax_rate_card_access') {
      return http.Response(
        '"none"',
        200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }
    if (name == '/rest/v1/rpc/current_feature_permissions') {
      // Legacy flags cannot grant this new, company-scoped capability.
      return http.Response(
        '{"can_manage_attendance":true,"can_view_attendance_list":true,"can_view_individual_payroll_settings":true,"can_manage_individual_payroll_settings":true,"can_view_card_company_documents":true,"can_edit_card_company_documents":true,"can_view_card_unknown":true}',
        200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }
    return super.respond(request);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final role in ['manager', 'viewer']) {
    test(
      '$role receives only its current company card grant, then loses it on revocation',
      () async {
        final f = CardFixture()
          ..members = [
            {'company_id': fixture.company, 'role': role},
          ];
        addTearDown(f.client.dispose);
        await f.login(fixture.sidA);
        final repo = HomeMembershipRepository.forClient(f.client);
        var identity = await repo.loadIdentity();
        expect(identity.can('can_view_individual_payroll_settings'), isTrue);
        expect(identity.can('can_manage_individual_payroll_settings'), isFalse);
        f.cardResponse = {
          'contract_version': 2,
          'company_id': fixture.company,
          'cards': {'payroll_settings': 'edit'},
        };
        identity = await repo.loadIdentity();
        expect(identity.can('can_manage_individual_payroll_settings'), isTrue);
        f.cardResponse = {
          'contract_version': 2,
          'company_id': fixture.company,
          'cards': {'payroll_settings': 'none'},
        };
        identity = await repo.loadIdentity();
        expect(identity.can('can_view_individual_payroll_settings'), isFalse);
        expect(identity.can('can_manage_individual_payroll_settings'), isFalse);
      },
    );
  }
  test(
    'foreign, malformed and missing contracts do not enable a card',
    () async {
      final f = CardFixture()
        ..members = [
          {'company_id': fixture.company, 'role': 'viewer'},
        ];
      addTearDown(f.client.dispose);
      await f.login(fixture.sidA);
      final repo = HomeMembershipRepository.forClient(f.client);
      for (final response in [
        null,
        [],
        {
          'contract_version': 1,
          'company_id': fixture.company,
          'cards': {'payroll_settings': 'edit'},
        },
        {
          'contract_version': 2,
          'company_id': fixture.other,
          'cards': {'payroll_settings': 'edit'},
        },
        {
          'contract_version': 2,
          'company_id': fixture.company,
          'cards': {'payroll_settings': true},
        },
      ]) {
        f.cardResponse = response;
        final identity = await repo.loadIdentity();
        expect(identity.can('can_view_individual_payroll_settings'), isFalse);
        expect(identity.can('can_manage_individual_payroll_settings'), isFalse);
      }
      f.unavailable = true;
      expect(
        (await repo.loadIdentity()).can('can_view_individual_payroll_settings'),
        isFalse,
      );
    },
  );
  test('general user cannot inherit legacy individual payroll flags', () async {
    final f = CardFixture()
      ..members = [
        {'company_id': fixture.company, 'role': 'worker'},
      ];
    addTearDown(f.client.dispose);
    await f.login(fixture.sidA);
    final identity = await HomeMembershipRepository.forClient(
      f.client,
    ).loadIdentity();
    expect(identity.can('can_view_individual_payroll_settings'), isFalse);
    expect(identity.can('can_manage_individual_payroll_settings'), isFalse);
    expect(
      f.requests.any((r) => r.url.path.endsWith('/my_member_card_access')),
      isFalse,
    );
  });
  test('all known card flags derive only from a company-scoped V2 receipt', () async {
    final f = CardFixture()..members = [
      {'company_id': fixture.company, 'role': 'viewer'},
    ];
    addTearDown(f.client.dispose);
    await f.login(fixture.sidA);
    final cards = <String, String>{};
    var i = 0;
    for (final key in knownMemberCardKeys) {
      cards[key] = ['none', 'read', 'edit'][i++ % 3];
    }
    f.cardResponse = {'contract_version': 2, 'company_id': fixture.company, 'cards': cards};
    final identity = await HomeMembershipRepository.forClient(f.client).loadIdentity();
    for (final entry in cards.entries) {
      expect(identity.can('can_view_card_${entry.key}'), entry.value != 'none');
      expect(identity.can('can_edit_card_${entry.key}'), entry.value == 'edit');
    }
    expect(identity.permissions.containsKey('can_view_card_unknown'), isFalse);
  });
  test('an unknown or malformed card receipt grants no generic capabilities', () async {
    final f = CardFixture()..members = [
      {'company_id': fixture.company, 'role': 'manager'},
    ];
    addTearDown(f.client.dispose);
    await f.login(fixture.sidA);
    final repo = HomeMembershipRepository.forClient(f.client);
    for (final cards in [
      {'company_documents': 'edit', 'unknown': 'edit'},
      {'company_documents': true},
      {'company_documents': 'owner'},
    ]) {
      f.cardResponse = {'contract_version': 2, 'company_id': fixture.company, 'cards': cards};
      final identity = await repo.loadIdentity();
      for (final key in knownMemberCardKeys) {
        expect(identity.can('can_view_card_$key'), isFalse);
        expect(identity.can('can_edit_card_$key'), isFalse);
      }
      expect(identity.can('can_view_individual_payroll_settings'), isFalse);
    }
  });

  test('attendance edit flag follows receipt rather than raw legacy true', () async {
    final f = CardFixture()..members = [{'company_id':fixture.company,'role':'viewer'}];
    addTearDown(f.client.dispose);
    await f.login(fixture.sidA);
    final repo = HomeMembershipRepository.forClient(f.client);
    for (final mode in ['read','edit','none']) {
      f.cardResponse = {'contract_version':2,'company_id':fixture.company,'cards':{'attendance_list':mode}};
      final identity = await repo.loadIdentity();
      expect(identity.can('can_manage_attendance'),mode=='edit');
      expect(identity.can('can_view_attendance_list'),mode!='none');
    }
  });

}

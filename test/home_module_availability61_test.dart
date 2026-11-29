import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'scoped_required_document_attention_test.dart' as base;
import 'home_individual_payroll_card_access_test.dart' as cards;

class AvailabilityFixture extends cards.CardFixture {
  int status = 200;
  Completer<void>? cardEntered;
  Completer<void>? cardRelease;
  @override
  Future<http.Response> respond(http.Request request) async {
    if (request.url.path.endsWith('/my_member_card_access')) {
      cardEntered?.complete();
      await cardRelease?.future;
      if (status != 200) {
        return http.Response(
          jsonEncode({'code': '42501', 'message': 'denied'}),
          status,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }
    }
    return super.respond(request);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final role in ['owner', 'admin']) {
    test(
      '$role advertised modules choose routes without changing authorization',
      () async {
        final f = AvailabilityFixture()
          ..members = [
            {'company_id': base.company, 'role': role},
          ];
        addTearDown(f.client.dispose);
        await f.login(base.sidA);
        final repo = HomeMembershipRepository.forClient(f.client);
        var identity = await repo.loadIdentity();
        expect(
          f.requests.any((r) => r.url.path.endsWith('/my_member_card_access')),
          true,
        );
        expect(identity.can('can_view_card_employee_resources'), true);
        expect(
          identity.routeForCard('employee_resources'),
          HomeCardRoute.legacyOwner,
        );
        f.cardResponse = {
          'contract_version': 2,
          'company_id': base.company,
          'cards': {'employee_resources': 'none', 'invoice_payments': 'edit'},
        };
        identity = await repo.loadIdentity();
        expect(
          identity.routeForCard('employee_resources'),
          HomeCardRoute.current,
        );
        expect(
          identity.routeForCard('invoice_payments'),
          HomeCardRoute.legacyOwner,
        );
        f.status = 403;
        identity = await repo.loadIdentity();
        expect(identity.moduleAvailability.verified, false);
        expect(
          identity.routeForCard('employee_resources'),
          HomeCardRoute.unavailable,
        );
        expect(identity.can('can_view_card_employee_resources'), true);
      },
    );
  }
  for (final role in ['manager', 'viewer']) {
    test('$role missing or none never selects a legacy owner route', () async {
      final f = AvailabilityFixture()
        ..members = [
          {'company_id': base.company, 'role': role},
        ];
      addTearDown(f.client.dispose);
      await f.login(base.sidA);
      final repo = HomeMembershipRepository.forClient(f.client);
      var identity = await repo.loadIdentity();
      expect(
        identity.routeForCard('employee_resources'),
        HomeCardRoute.unavailable,
      );
      f.cardResponse = {
        'contract_version': 2,
        'company_id': base.company,
        'cards': {'employee_resources': 'none'},
      };
      identity = await repo.loadIdentity();
      expect(
        identity.routeForCard('employee_resources'),
        HomeCardRoute.unavailable,
      );
      f.cardResponse = {
        'contract_version': 2,
        'company_id': base.company,
        'cards': {'employee_resources': 'read', 'invoice_payments': 'read'},
      };
      identity = await repo.loadIdentity();
      expect(
        identity.routeForCard('employee_resources'),
        HomeCardRoute.current,
      );
      expect(
        identity.routeForCard('invoice_payments'),
        HomeCardRoute.current,
      );
    });
  }
  test(
    'session replacement during availability read rejects stale result',
    () async {
      final f = AvailabilityFixture();
      addTearDown(f.client.dispose);
      await f.login(base.sidA);
      f.cardEntered = Completer<void>();
      f.cardRelease = Completer<void>();
      final future = HomeMembershipRepository.forClient(
        f.client,
      ).loadIdentity();
      final rejection = expectLater(future, throwsStateError);
      await f.cardEntered!.future;
      await f.login(base.sidB);
      f.cardRelease!.complete();
      await rejection;
    },
  );
  test('foreign or malformed availability remains unknown', () {
    for (final raw in [
      null,
      {'contract_version': 2, 'company_id': base.other, 'cards': {}},
      {
        'contract_version': 2,
        'company_id': base.company,
        'cards': {'untrusted': 'edit'},
      },
    ]) {
      expect(
        HomeModuleAvailability.fromResponse(raw, base.company).verified,
        false,
      );
    }
  });
}

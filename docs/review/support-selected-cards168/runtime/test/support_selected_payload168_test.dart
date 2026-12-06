import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/member_card_permission.dart';
import 'package:sk_works/features/support/issued_support_repository147.dart';
import 'app_auth_mutation_gateway_test.dart' as fixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late fixture.Wire wire;
  late SupportIssuerRepository147 repository;
  const company = '60000000-0000-0000-0000-000000000006';
  setUp(() async {
    wire = fixture.Wire();
    final seeded=fixture.session();
    final parts=(seeded['access_token']as String).split('.');
    final claims=jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))as Map;
    claims['role']='authenticated';
    parts[1]=base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=','');
    seeded['access_token']=parts.join('.');
    await wire.client.auth.setInitialSession(jsonEncode(seeded));
    await Future<void>.delayed(Duration.zero);
    repository = SupportIssuerRepository147(wire.client, company);
    wire.respond = (_) async => fixture.Wire.json({
      'protocol': 'sko-support-issued-v1',
      'actor_id': fixture.actor,
      'company_id': company,
      'sub_id': fixture.other,
      'issued_name': '仮名先生',
      'invite_url':
          'https://app.skojapan.com/#/support-invite?token=${List.filled(64, 'a').join()}',
      'expires_at': DateTime.now()
          .add(const Duration(days: 1))
          .toUtc()
          .toIso8601String(),
      'access_effective': false,
    });
  });
  tearDown(() async => wire.client.dispose());
  test(
    'mixed card choices reach the server exactly without requesting full access',
    () async {
      await repository.createSelected('仮名先生', {
        'employee_resources': MemberCardAccess.edit,
        'payroll_review': MemberCardAccess.read,
        'invoice_payments': MemberCardAccess.none,
      });
      final request = wire.calls.singleWhere(
        (r) => r.url.path.endsWith('/issue_support_sub147'),
      );
      final body = jsonDecode(request.body) as Map;
      expect(body['p_profile'], 'company_selected');
      expect(body['p_cards'], {
        'employee_resources': 'edit',
        'payroll_review': 'read',
        'invoice_payments': 'none',
      });
      expect(body['p_company_id'], company);
    },
  );
  test(
    'unsupported edit, excluded cards and empty selection never issue an invitation',
    () async {
      for (final cards in <Map<String, MemberCardAccess>>[
        {},
        {'employee_resources': MemberCardAccess.none},
        {'attendance_list': MemberCardAccess.edit},
        {'shift_schedule': MemberCardAccess.edit},
        {'company_documents': MemberCardAccess.read},
        {'global_master': MemberCardAccess.edit},
      ]) {
        expect(
          () => repository.createSelected('仮名先生', cards),
          throwsFormatException,
        );
      }
      expect(wire.calls, isEmpty);
    },
  );
}

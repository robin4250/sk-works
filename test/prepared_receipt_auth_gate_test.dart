import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/data/supabase_backend.dart';
import 'package:sk_works/features/auth/auth_gate.dart';
import 'package:sk_works/features/auth/employee_onboarding_pages.dart';
import 'package:sk_works/features/auth/invitation_launch_context.dart';
import 'package:sk_works/features/auth/prepared_company_page.dart';
import 'package:sk_works/features/auth/secure_onboarding_pages.dart';
import 'package:sk_works/features/companies/trade_company_invitation_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

const actor = '10000000-0000-0000-0000-000000000001';
const company = '20000000-0000-0000-0000-000000000001';
const partner = '30000000-0000-0000-0000-000000000001';
const code = '0123456789abcdef0123456789abcdef0123456789abcdef';
bool received = false;
bool failReceipt = false;
bool employeeOffer = false;
final calls = <String>[];
String session() {
  String enc(Object v) =>
      base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
  return jsonEncode({
    'access_token':
        '${enc({'alg': 'HS256'})}.${enc({'sub': actor, 'role': 'authenticated', 'session_id': '40000000-0000-0000-0000-000000000001', 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.fixture',
    'refresh_token': 'fixture-refresh',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {
      'id': actor,
      'aud': 'authenticated',
      'created_at': '2026-11-27T00:00:00Z',
      'app_metadata': {},
      'user_metadata': {},
    },
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pumpAndSettle();
}

Widget gate(
  InvitationGuideLifecycle lifecycle, {
  String? title,
  bool employee = false,
}) => MaterialApp(
  home: SupabaseAuthGate(
    companyInvitation: title == null ? null : (code: code, title: title),
    invitationLifecycle: lifecycle,
    employeeInvitationOnly: employee,
    homeBuilder: (logout) => Scaffold(
      body: Column(
        children: [
          const Text('fixture home'),
          TextButton(onPressed: logout, child: const Text('fixture logout')),
        ],
      ),
    ),
  ),
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKO_PREPARED_GATE_FIXTURE')) {
    test(
      'requires synthetic Auth configuration',
      () {},
      skip: 'Run dedicated fixture with synthetic URL/key',
    );
    return;
  }
  setUpAll(() async {
    expect(SupabaseBackendConfig.url, 'https://prepared-gate-fixture.invalid');
    expect(SupabaseBackendConfig.publishableKey, 'public_fixture');
    SharedPreferences.setMockInitialValues({});
    await SupabaseBackend.initializeIfConfigured(
      httpClient: MockClient((r) async {
        expect(r.url.host, 'prepared-gate-fixture.invalid');
        calls.add(r.url.path);
        http.Response reply(Object? v, [int status = 200]) => http.Response(
          jsonEncode(v),
          status,
          headers: {'content-type': 'application/json'},
          request: r,
        );
        if (r.url.path == '/auth/v1/logout') {
          return http.Response('', 204, request: r);
        }
        if (r.url.path.endsWith('/employee_onboarding_state')) {
          return reply(
            received && employeeOffer
                ? {
                    'invite_id': '50000000-0000-0000-0000-000000000001',
                    'company_id': company,
                    'worker_id': '60000000-0000-0000-0000-000000000001',
                    'name': 'Fixture employee',
                    'phone': '+819000000001',
                    'status': 'profile_pending',
                    'claimed_existing_account': false,
                    'password_changed_at': null,
                  }
                : null,
          );
        }
        if (r.url.path.endsWith('/employee_onboarding_photo_capability')) {
          return reply(null);
        }
        if (r.url.path.endsWith('/company_members')) {
          return reply(
            received
                ? [
                    {'company_id': company, 'role': 'owner'},
                  ]
                : [],
          );
        }
        if (r.url.path.endsWith('/admin_initial_setup_state')) {
          return reply({'required': false, 'completed': true});
        }
        if (r.url.path.endsWith('/special_partner_registration')) {
          final params = jsonDecode(r.body) as Map;
          if (params['p_action'] == 'workspace') {
            return reply({
              'contract_version': 1,
              'items': [
                {
                  'partner_id': partner,
                  'company_id': company,
                  'company_name': 'Fixture company',
                  'representative_name': 'Fixture owner',
                  'revision': 1,
                  'can_accept_test': false,
                  'can_claim_owner': !employeeOffer,
                  if (employeeOffer) ...{
                    'recipient_role': 'employee',
                    'person_name': 'Fixture employee',
                    'worker_id': '60000000-0000-0000-0000-000000000001',
                    'can_claim_employee': true,
                  },
                },
              ],
            });
          }
          expect(
            params['p_action'],
            employeeOffer ? 'claim_employee' : 'claim_owner',
          );
          if (failReceipt) {
            return reply({'message': 'fixture denied', 'code': '42501'}, 403);
          }
          received = true;
          return reply({
            'company_id': company,
            'state': employeeOffer ? 'profile_pending' : 'claimed',
            if (employeeOffer) ...{
              'worker_id': '60000000-0000-0000-0000-000000000001',
              'invite_id': '50000000-0000-0000-0000-000000000001',
            },
          });
        }
        // Trade invitations deliberately remain open and follow their own server read.
        if (r.url.path.contains('trade_company_invitation')) {
          return reply({
            'message': 'fixture trade pending',
            'code': '42501',
          }, 403);
        }
        throw StateError(
          'Unexpected endpoint; no SMS/signup/credential calls permitted: ${r.url.path}',
        );
      }),
    );
  });
  setUp(() async {
    received = false;
    failReceipt = false;
    employeeOffer = false;
    calls.clear();
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
    await SupabaseBackend.client.auth.setInitialSession(session());
  });
  tearDown(() async {
    await SupabaseBackend.client.auth.signOut(scope: SignOutScope.local);
  });
  tearDownAll(() async => Supabase.instance.dispose());
  Future<void> receive(WidgetTester tester) async {
    await tester.tap(find.text(employeeOffer ? '従業員として本登録へ進む' : 'この会社を受け取る'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('確認して受け取る'));
    await settle(tester);
  }

  for (final title in [companySignupInvitationTitle, workPassInvitationTitle]) {
    testWidgets('$title receipt then logout returns ordinary sign-in', (
      tester,
    ) async {
      final lifecycle = InvitationGuideLifecycle();
      await tester.pumpWidget(gate(lifecycle, title: title));
      await settle(tester);
      expect(find.byType(PreparedCompanyPage), findsOneWidget);
      await receive(tester);
      expect(lifecycle.completed, true);
      expect(find.text('fixture home'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.text('fixture logout'));
      });
      await settle(tester);
      final form = tester.widget<SecureAuthPage>(find.byType(SecureAuthPage));
      expect(form.companyInvitationCode, isNull);
      expect(form.employeeInvitationOnly, false);
      expect(find.text('承認コードで登録する'), findsNothing);
      expect(find.text('初回登録へ進む'), findsOneWidget);
    });
  }
  testWidgets('failed receipt keeps signup context for retry', (tester) async {
    failReceipt = true;
    final lifecycle = InvitationGuideLifecycle();
    await tester.pumpWidget(
      gate(lifecycle, title: companySignupInvitationTitle),
    );
    await settle(tester);
    await receive(tester);
    expect(lifecycle.completed, false);
    expect(find.byType(PreparedCompanyPage), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('ログアウト'));
    });
    await settle(tester);
    expect(
      tester
          .widget<SecureAuthPage>(find.byType(SecureAuthPage))
          .companyInvitationCode,
      code,
    );
  });
  testWidgets('trade invitation remains separate after owner receipt', (
    tester,
  ) async {
    final lifecycle = InvitationGuideLifecycle();
    await tester.pumpWidget(gate(lifecycle, title: customerInvitationTitle));
    await settle(tester);
    await receive(tester);
    expect(lifecycle.completed, false);
    expect(find.byType(TradeCompanyInvitationAcceptancePage), findsOneWidget);
    expect(find.text('fixture home'), findsNothing);
  });
  for (final guideOnly in [false, true]) {
    testWidgets(
      guideOnly
          ? 'employee guide remains pending after ID link'
          : 'employee signup context clears but profile approval stays required',
      (tester) async {
        employeeOffer = true;
        final lifecycle = InvitationGuideLifecycle();
        await tester.pumpWidget(
          gate(
            lifecycle,
            title: guideOnly ? null : companySignupInvitationTitle,
            employee: guideOnly,
          ),
        );
        await settle(tester);
        await receive(tester);
        expect(find.byType(EmployeeProfileOnboardingPage), findsOneWidget);
        expect(find.text('fixture home'), findsNothing);
        expect(lifecycle.completed, !guideOnly);
        await tester.runAsync(() async {
          await tester.tap(find.text('ログアウト'));
        });
        await settle(tester);
        final form = tester.widget<SecureAuthPage>(find.byType(SecureAuthPage));
        expect(form.companyInvitationCode, isNull);
        expect(form.employeeInvitationOnly, guideOnly);
        expect(
          calls.where((p) => p.endsWith('/approve_employee_onboarding')),
          isEmpty,
        );
      },
    );
  }
}

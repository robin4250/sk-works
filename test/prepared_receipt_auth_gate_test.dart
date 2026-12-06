import 'package:flutter/services.dart';
import 'package:sk_works/features/auth/invitation_registration_refresh131.dart';
import 'package:sk_works/features/auth/invitation_approval_waiting131.dart';
import 'package:sk_works/features/auth/initial_or_returning_auth131.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/data/supabase_backend.dart';
import 'package:sk_works/features/auth/auth_gate.dart';
import 'package:sk_works/features/auth/admin_initial_setup_page.dart';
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
Map<String, dynamic> registrationGate131 = {
  'status': 'none',
  'has_existing_access': true,
};
bool resumedTradeAccepted131 = false;
bool received = false;
bool ownSetupRequired160 = false;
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
  bool support = false,
}) => MaterialApp(
  home: SupabaseAuthGate(
    supportInvitationPending: support,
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
    for (final name in [
      'com.llfbandit.app_links/events',
      'com.llfbandit.app_links/methods',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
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
        // Existing branding listener is independently scoped by memberships.
        if (r.url.path.endsWith('/company_logos113')) return reply([]);
        if (r.url.path.endsWith('/invitation_registration_gate131')) {
          return reply(
            resumedTradeAccepted131
                ? {'status': 'none', 'has_existing_access': true}
                : registrationGate131,
          );
        }
        if (r.url.path.endsWith('/approved_trade_invitation_resume131')) {
          final params = jsonDecode(r.body) as Map;
          expect(params['p_request_id'], partner);
          if (params['p_accept'] == true) resumedTradeAccepted131 = true;
          return reply({
            'accepted': resumedTradeAccepted131,
            'sender': 'Fixture inviter',
            'receiver': 'Fixture company',
            'local_role': 'customer',
            'start_month': '2026-11-01',
          });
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
          return reply({
            'required': ownSetupRequired160,
            'completed': !ownSetupRequired160,
          });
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
    registrationGate131 = {'status': 'none', 'has_existing_access': true};
    resumedTradeAccepted131 = false;
    received = false;
    ownSetupRequired160 = false;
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

  testWidgets(
    'support entry defers own-company wizard without marking it completed',
    (tester) async {
      received = true;
      ownSetupRequired160 = true;
      await tester.pumpWidget(gate(InvitationGuideLifecycle(), support: true));
      await settle(tester);
      expect(find.text('fixture home'), findsOneWidget);
      expect(find.byType(AdminInitialSetupWizardPage), findsNothing);
      expect(
        calls.where((p) => p.endsWith('/mark_admin_initial_setup_step')),
        isEmpty,
      );
      expect(
        calls.where((p) => p.endsWith('/admin_initial_setup_state')),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      await tester.pumpWidget(gate(InvitationGuideLifecycle()));
      await settle(tester);
      expect(find.byType(AdminInitialSetupWizardPage), findsOneWidget);
      expect(find.text('fixture home'), findsNothing);
    },
  );
  testWidgets(
    'support entry still blocks unapproved registration before every company read',
    (tester) async {
      registrationGate131 = {
        'status': 'approval_pending',
        'kind': 'sko',
        'request_id': partner,
        'has_existing_access': false,
      };
      await tester.pumpWidget(gate(InvitationGuideLifecycle(), support: true));
      await settle(tester);
      expect(find.byType(InvitationApprovalWaiting131), findsOneWidget);
      expect(find.text('fixture home'), findsNothing);
      expect(calls.where((p) => p.endsWith('/company_members')), isEmpty);
    },
  );
  testWidgets(
    'support entry still requires an own-company registration before its destination',
    (tester) async {
      // A server-prepared offer must still be received; support presentation never creates membership.
      await tester.pumpWidget(gate(InvitationGuideLifecycle(), support: true));
      await settle(tester);
      expect(find.byType(PreparedCompanyPage), findsOneWidget);
      expect(find.text('fixture home'), findsNothing);
      expect(
        calls.where((p) => p.endsWith('/mark_admin_initial_setup_step')),
        isEmpty,
      );
    },
  );
  for (final kind in ['employee', 'viewer', 'sko', 'trade']) {
    testWidgets(
      '$kind pending approval blocks every company/profile read and survives reentry',
      (tester) async {
        registrationGate131 = {
          'status': 'approval_pending',
          'kind': kind,
          'request_id': partner,
          'recipient_name': 'Fixture',
          'has_existing_access': false,
        };
        await tester.pumpWidget(gate(InvitationGuideLifecycle()));
        await settle(tester);
        expect(find.byType(InvitationApprovalWaiting131), findsOneWidget);
        expect(find.text('fixture home'), findsNothing);
        expect(
          calls.where(
            (p) =>
                !p.endsWith('/invitation_registration_gate131') &&
                !p.endsWith('/company_logos113'),
          ),
          isEmpty,
        );
        requestInvitationRegistrationRefresh131();
        await settle(tester);
        expect(find.byType(InvitationApprovalWaiting131), findsOneWidget);
        expect(
          calls.where(
            (p) =>
                !p.endsWith('/invitation_registration_gate131') &&
                !p.endsWith('/company_logos113'),
          ),
          isEmpty,
        );
        registrationGate131 = {
          'status': 'approved',
          'kind': kind,
          'request_id': partner,
          'has_existing_access': true,
        };
        received = true;
        requestInvitationRegistrationRefresh131();
        await settle(tester);
        if (kind == 'trade') {
          expect(
            find.byType(TradeCompanyInvitationAcceptancePage),
            findsOneWidget,
          );
          expect(
            tester
                .widget<TradeCompanyInvitationAcceptancePage>(
                  find.byType(TradeCompanyInvitationAcceptancePage),
                )
                .approvedRequestId131,
            partner,
          );
          await tester.tap(find.text('④ 承認して連携する'));
          await settle(tester);
          expect(resumedTradeAccepted131, isTrue);
          await tester.tap(find.text('⑤ 完了して進む'));
          await settle(tester);
        }
        expect(find.text('fixture home'), findsOneWidget);
      },
    );
  }
  testWidgets(
    'approved trade resumes from server request after receiving a prepared company without a saved code',
    (tester) async {
      registrationGate131 = {
        'status': 'approved',
        'kind': 'trade',
        'request_id': partner,
        'has_existing_access': false,
      };
      await tester.pumpWidget(gate(InvitationGuideLifecycle()));
      await settle(tester);
      expect(find.byType(PreparedCompanyPage), findsOneWidget);
      await receive(tester);
      final receiver = tester.widget<TradeCompanyInvitationAcceptancePage>(
        find.byType(TradeCompanyInvitationAcceptancePage),
      );
      expect(receiver.approvedRequestId131, partner);
      expect(receiver.code, isEmpty);
    },
  );
  testWidgets(
    'legacy approved membership remains usable without a new enrollment or approval request',
    (tester) async {
      received = true;
      await tester.pumpWidget(gate(InvitationGuideLifecycle()));
      await settle(tester);
      expect(find.text('fixture home'), findsOneWidget);
      expect(find.byType(InvitationApprovalWaiting131), findsNothing);
      expect(
        calls.where((p) => p.contains('prepare-invitation-registration131')),
        isEmpty,
      );
    },
  );
  for (final review in ['expired', 'rejected']) {
    testWidgets('$review registration stays blocked with a useful next step', (
      tester,
    ) async {
      registrationGate131 = {
        'status': 'approval_pending',
        'state': review,
        'kind': 'sko',
        'request_id': partner,
        'has_existing_access': false,
      };
      await tester.pumpWidget(gate(InvitationGuideLifecycle()));
      await settle(tester);
      expect(find.byType(InvitationApprovalWaiting131), findsOneWidget);
      expect(
        find.text(review == 'expired' ? '招待の期限が切れました' : '招待元へ確認してください'),
        findsOneWidget,
      );
      expect(find.text('fixture home'), findsNothing);
      expect(calls.where((p) => p.endsWith('/company_members')), isEmpty);
    });
  }
  testWidgets(
    'existing company access remains available and an unapproved trade invite is not accepted',
    (tester) async {
      registrationGate131 = {
        'status': 'approval_pending',
        'kind': 'trade',
        'request_id': partner,
        'has_existing_access': true,
      };
      received = true;
      await tester.pumpWidget(
        gate(InvitationGuideLifecycle(), title: customerInvitationTitle),
      );
      await settle(tester);
      expect(find.text('fixture home'), findsOneWidget);
      expect(find.byType(TradeCompanyInvitationAcceptancePage), findsNothing);
      expect(
        calls.where((p) => p.contains('trade_company_invitation')),
        isEmpty,
      );
    },
  );
  testWidgets(
    'unavailable or malformed approval status fails closed before company reads',
    (tester) async {
      registrationGate131 = {
        'status': 'approval_pending',
        'has_existing_access': 'true',
      };
      await tester.pumpWidget(gate(InvitationGuideLifecycle()));
      await settle(tester);
      expect(find.text('fixture home'), findsNothing);
      expect(
        calls.where(
          (p) =>
              !p.endsWith('/invitation_registration_gate131') &&
              !p.endsWith('/company_logos113'),
        ),
        isEmpty,
      );
    },
  );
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
          .widget<InitialOrReturningAuth131>(
            find.byType(InitialOrReturningAuth131),
          )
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
      guideOnly ? 'employee guide remains pending after ID link' : 'employee signup context clears but profile approval stays required',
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
        final form = tester.widget<InitialOrReturningAuth131>(
          find.byType(InitialOrReturningAuth131),
        );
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

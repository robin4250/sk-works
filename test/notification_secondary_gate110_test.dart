import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/data/supabase_backend.dart';
import 'package:sk_works/features/auth/secondary_protected_page.dart';
import 'package:sk_works/features/notifications/app_notification_repository.dart';
import 'package:sk_works/features/notifications/notifications_page.dart';
import 'common_allowance_entry_access_test.dart' show session;

class SensitiveContent extends StatefulWidget {
  const SensitiveContent(this.onLoad, {super.key});
  final VoidCallback onLoad;
  @override
  State<SensitiveContent> createState() => _SensitiveContentState();
}

class _SensitiveContentState extends State<SensitiveContent> {
  @override
  void initState() {
    super.initState();
    widget.onLoad();
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Text('private invoice'));
}

const protectedActions = [
  'invoice_approval',
  'route_billing_quantity_request',
  'site_order_package',
  'site_payment_agreement',
  'payroll_settings',
  'payroll_review',
  'admin_sites',
  'payment_certificate_settings',
];
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var verifications = 0;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/local_auth'),
          (_) async => false,
        );
    await SupabaseBackend.initializeForTesting(
      url: 'https://notification-security.invalid',
      publishableKey: 'synthetic-public',
      httpClient: MockClient((r) async {
        expect(r.url.host, 'notification-security.invalid');
        Object body;
        if (r.url.path.endsWith('/secondary_password_configured')) {
          body = true;
        } else if (r.url.path.endsWith('/verify_secondary_password')) {
          verifications++;
          body = jsonDecode(r.body)['p_password'] == 'synthetic-correct';
        } else {
          throw StateError('Unexpected request ${r.url.path}');
        }
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    if (SupabaseBackend.isInitialized) {
      await SupabaseBackend.client.auth.setInitialSession(
        jsonEncode(session('00000000-0000-4000-8000-000000000099')),
      );
      SupabaseBackend.client.auth.stopAutoRefresh();
    }
  });
  for (final action in protectedActions) {
    test('saved $action target has a second-password gate', () {
      final page = notificationDestination(
        AppNotificationRecord(
          id: '00000000-0000-4000-8000-000000000001',
          kind: 'approval',
          title: 'saved',
          body: '',
          createdAt: DateTime(2026),
          read: false,
          actionKey: action,
          actionId: '00000000-0000-4000-8000-000000000002',
        ),
      );
      expect(page, isA<SecondaryProtectedPage>());
      expect(
        identical(protectNotificationDestination(action, page), page),
        isTrue,
        reason:
            'Special target resolution must not create a second nested gate',
      );
    });
    testWidgets(
      '$action blocks child initialization and wrong password; reopening locks again',
      (t) async {
        expect(
          SupabaseBackend.isInitialized,
          isTrue,
          reason: 'Use synthetic compile-time config',
        );
        var loads = 0;
        Widget page() => MaterialApp(
          home: protectNotificationDestination(
            action,
            SensitiveContent(() => loads++),
          )!,
        );
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        SupabaseBackend.client.auth.stopAutoRefresh();
        await t.pumpWidget(page());
        await t.pumpAndSettle();
        expect(loads, 0);
        expect(find.text('private invoice'), findsNothing);
        final before = verifications;
        await t.enterText(find.byType(TextField).first, 'synthetic-wrong');
        await t.tap(find.text('第2パスワードで開く'));
        await t.pumpAndSettle();
        expect(verifications, before + 1);
        expect(loads, 0);
        expect(find.text('第2パスワードが違います。'), findsOneWidget);
        await t.enterText(find.byType(TextField).first, 'synthetic-correct');
        await t.tap(find.text('第2パスワードで開く'));
        await t.pumpAndSettle();
        expect(loads, 1);
        expect(find.text('private invoice'), findsOneWidget);
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump();
        await t.pumpWidget(page());
        await t.pumpAndSettle();
        expect(loads, 1);
        expect(find.text('private invoice'), findsNothing);
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump();
      },
    );
  }
  test(
    'ordinary notices and unresolved targets keep their existing behavior',
    () {
      const child = Text('ordinary');
      expect(
        identical(
          protectNotificationDestination('document_register', child),
          child,
        ),
        true,
      );
      expect(protectNotificationDestination('invoice_approval', null), isNull);
    },
  );
}

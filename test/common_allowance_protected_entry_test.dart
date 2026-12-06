import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/data/supabase_backend.dart';
import 'package:sk_works/features/auth/secondary_protected_page.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'package:sk_works/features/payroll/common_allowance_override_repository.dart';
import 'common_allowance_entry_access_test.dart' show session;
import 'common_allowance_override_test.dart' show cid, wid;

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 20));
  }
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKO_ALLOWANCE_ENTRY_FIXTURE')) {
    test(
      'isolated secondary entry workflow',
      () {},
      skip: 'Dedicated fixture flag required',
    );
    return;
  }
  final calls = <String>[];
  bool deny = false;
  setUpAll(() async {
    expect(
      SupabaseBackendConfig.url,
      'https://allowance-entry-fixture.invalid',
    );
    expect(SupabaseBackendConfig.publishableKey, 'public_fixture');
    // No native deep-link plugin is registered in a widget runner. The entry
    // guard uses mocked HTTP, not OS links; acknowledge stream setup explicitly
    // so its delayed startup cannot leak an unrelated plugin error into a test.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.app_links/events'),
      (call) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.app_links/methods'),
      (call) async => null,
    );
    SharedPreferences.setMockInitialValues({});
    await SupabaseBackend.initializeIfConfigured(
      httpClient: MockClient((r) async {
        final name = r.url.path.split('/').last;
        calls.add(name);
        Object? body;
        int status = 200;
        if (name == 'secondary_password_configured') {
          body = true;
        } else if (name == 'open_individual_common_allowance_access')
          { body = {
            'protocol': 'sko-individual-common-entry-v1',
            'ok': true,
            'company_id': cid,
            'grant': 'b' * 64,
            'expires_at': DateTime.now()
                .add(const Duration(minutes: 15))
                .toUtc()
                .toIso8601String(),
          }; }
        else if (name == 'close_individual_common_allowance_access')
          { body = null; }
        else if (name == 'individual_common_allowance_workspace') {
          if (deny) {
            body = {'code': '42501', 'message': 'revoked'};
            status = 403;
          } else {
            body = jsonDecode(
              File(
                'test/fixtures/common_allowance_override/workspace.json',
              ).readAsStringSync(),
            );
          }
        } else
          { throw StateError('Unexpected endpoint'); }
        return http.Response(
          jsonEncode(body),
          status,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
  });
  tearDownAll(() => Supabase.instance.dispose());
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/local_auth'),
          (call) async {
            if (call.method == 'isDeviceSupported' ||
                call.method == 'deviceSupportsBiometrics') {
              return false;
            }
            if (call.method == 'getAvailableBiometrics') { return <String>[]; }
            throw StateError('Unexpected native auth');
          },
        );
  });
  testWidgets(
    'existing protected page unlock opens server entry once and revocation relocks child',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.runAsync(
        () => Supabase.instance.client.auth.setInitialSession(
          jsonEncode(session('00000000-0000-0000-0000-000000000099')),
        ),
      );
      final entry = CommonAllowanceEntryAccess(Supabase.instance.client, cid);
      final repo = SupabaseCommonAllowanceOverrideRepository(
        Supabase.instance.client,
        entryAccess: entry,
      );
      var completed = 0;
      final errors = <String>[];
      await t.pumpWidget(
        MaterialApp(
          home: SecondaryProtectedPage(
            title: '個別給与設定',
            entryAccess: () => entry,
            child: Scaffold(
              body: TextButton(
                onPressed: () async {
                  try {
                    await repo.load(cid, wid, '2021-06-01');
                    completed++;
                  } catch (error) {
                    errors.add(error.toString());
                  }
                },
                child: const Text('Synthetic allowance workspace'),
              ),
            ),
          ),
        ),
      );
      await settle(t);
      expect(find.text('Synthetic allowance workspace'), findsNothing);
      expect(
        calls.where((x) => x == 'individual_common_allowance_workspace'),
        isEmpty,
      );
      expect(
        find.byType(TextField),
        findsWidgets,
        reason: t
            .widgetList<Text>(find.byType(Text))
            .map((x) => x.data)
            .join(' | '),
      );
      await t.enterText(find.byType(TextField).first, 'synthetic-secondary');
      await t.tap(find.text('第2パスワードで開く'));
      await settle(t);
      expect(find.text('Synthetic allowance workspace'), findsOneWidget);
      for (var n = 0; n < 3; n++) {
        await t.tap(find.text('Synthetic allowance workspace'));
        await settle(t);
      }
      expect(completed, 3, reason: errors.join(" | "));
      expect(
        calls.where((x) => x == 'open_individual_common_allowance_access'),
        hasLength(1),
      );
      expect(calls.where((x) => x == 'verify_secondary_password'), isEmpty);
      deny = true;
      await t.tap(find.text('Synthetic allowance workspace'));
      await settle(t);
      expect(completed, 3, reason: errors.join(" | "));
      expect(entry.isOpen, false);
      expect(find.text('Synthetic allowance workspace'), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
      Supabase.instance.client.auth.stopAutoRefresh();
      await settle(t);
    },
  );
  test(
    'actual app payroll entry passes the same server delegate to guard and child',
    () {
      final app = File('lib/app_v2.dart').readAsStringSync();
      final code = app
          .split("case 'payroll_settings':")
          .last
          .split("case 'payroll_adjustments':")
          .first;
      expect(code, contains('entryAccess: () => commonOverrideEntry'));
      expect(code, contains('commonOverrideAccess: commonOverrideEntry'));
      expect(code, contains('_identity.companyId'));
    },
  );
}

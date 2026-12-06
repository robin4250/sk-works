import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/data/supabase_backend.dart';
import 'package:sk_works/features/auth/secondary_protected_page.dart';

const actorA = '20000000-0000-0000-0000-000000000001';
const actorB = '20000000-0000-0000-0000-000000000002';
Completer<bool>? pending;
Completer<bool>? nativePending;
bool configured = true;
Completer<bool>? pendingConfigured;
Completer<void>? pendingSave;
final requests = <http.Request>[];
void restoreForeground() {
  final binding = TestWidgetsFlutterBinding.instance;
  if (binding.lifecycleState == AppLifecycleState.paused) {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  }
  if (binding.lifecycleState == AppLifecycleState.hidden) {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  }
  if (binding.lifecycleState != AppLifecycleState.resumed) {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }
}

String session(String actor, {int epoch = 0}) {
  String part(Object value) => base64Url.encode(utf8.encode(jsonEncode(value)));
  return jsonEncode({
    'access_token':
        '${part({'alg': 'HS256'})}.${part({'sub': actor, 'exp': 4102444800, 'fixture_epoch': epoch})}.synthetic',
    'refresh_token': 'synthetic-only',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {
      'id': actor,
      'aud': 'authenticated',
      'created_at': '2026-10-17T00:00:00Z',
    },
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pumpAndSettle();
}

Future<void> open(
  WidgetTester tester, {
  bool setup = false,
  bool loading = false,
}) async {
  restoreForeground();
  await tester.runAsync(
    () => Supabase.instance.client.auth.setInitialSession(session(actorA)),
  );
  expect(SupabaseBackend.client.auth.currentUser?.id, actorA);
  await tester.pumpWidget(
    const MaterialApp(
      home: SecondaryProtectedPage(
        title: 'synthetic protected',
        child: Text('private payload'),
      ),
    ),
  );
  if (loading) {
    await tester.pump();
    return;
  }
  await settle(tester);
  expect(
    find.text(setup ? '第2パスワードを設定' : '第2認証が必要です'),
    findsOneWidget,
    reason: tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .join('|'),
  );
}

Future<void> begin(WidgetTester tester) async {
  pending = Completer<bool>();
  await tester.enterText(find.byType(TextField).first, 'synthetic-secondary');
  await tester.tap(find.text('第2パスワードで開く'));
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKO_R38_FIXTURE')) {
    test(
      'dedicated synthetic configuration required',
      () {},
      skip: 'Use R38 workflow.',
    );
    return;
  }
  setUpAll(() async {
    expect(SupabaseBackendConfig.url, 'https://r38-fixture.invalid');
    expect(SupabaseBackendConfig.publishableKey, 'public_fixture');
    SharedPreferences.setMockInitialValues({
      'sko_secondary_biometric_enabled_$actorA': true,
    });
    await Supabase.initialize(
      url: SupabaseBackendConfig.url,
      publishableKey: SupabaseBackendConfig.publishableKey,
      debug: false,
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
      httpClient: MockClient((request) async {
        expect(request.url.host, 'r38-fixture.invalid');
        requests.add(request);
        if (request.url.path.endsWith('/company_logos113')) {
          return http.Response(
            '[]',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        if (request.url.path.endsWith('/secondary_password_configured')) {
          return http.Response(
            jsonEncode(
              pendingConfigured == null
                  ? configured
                  : await pendingConfigured!.future,
            ),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        if (request.url.path.endsWith('/set_secondary_password')) {
          await pendingSave?.future;
          return http.Response(
            'null',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        if (request.url.path.endsWith('/verify_secondary_password')) {
          expect(jsonDecode(request.body), {
            'p_password': 'synthetic-secondary',
          });
          return http.Response(
            jsonEncode(await pending!.future),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        throw StateError('Unexpected synthetic endpoint');
      }),
    );
    await SupabaseBackend.initializeIfConfigured();
  });
  tearDownAll(() async {
    await Supabase.instance.dispose();
  });
  setUp(() {
    restoreForeground();
    requests.clear();
    pending = null;
    nativePending = null;
    pendingConfigured = null;
    pendingSave = null;
    configured = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/local_auth'),
          (call) async {
            if (call.method == 'isDeviceSupported' ||
                call.method == 'deviceSupportsBiometrics') {
              return true;
            }
            if (call.method == 'getAvailableBiometrics') return ['face'];
            if (call.method == 'authenticate') {
              return await nativePending!.future;
            }
            throw StateError(
              'No native authentication permitted in password fixture',
            );
          },
        );
  });
  tearDown(() {
    restoreForeground();
    for (final p in [pending, nativePending, pendingConfigured]) {
      if (p != null && !p.isCompleted) p.complete(false);
    }
    if (pendingSave != null && !pendingSave!.isCompleted) {
      pendingSave!.complete();
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/local_auth'),
          null,
        );
  });
  if (kIsWeb) {
    testWidgets(
      'all protected page titles accept the existing password on Web',
      (tester) async {
        var nativeCalls = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/local_auth'),
              (call) async {
                nativeCalls++;
                throw MissingPluginException(call.method);
              },
            );
        await tester.runAsync(
          () =>
              Supabase.instance.client.auth.setInitialSession(session(actorA)),
        );
        const titles = [
          '請求書',
          '社内共通手当',
          '給与明細',
          '個別給与設定',
          '給与調整',
          '給料一覧',
          '支払証明書',
          '支払証明書設定',
          '現場管理',
          '注文・請書',
          '退職手続き',
          '管理者用現場データ',
          '住民税の年度一括更新',
          '出勤表一覧',
          '勤怠管理',
        ];
        for (final title in titles) {
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey(title),
              home: SecondaryProtectedPage(
                title: title,
                child: const Text('private payload'),
              ),
            ),
          );
          await settle(tester);
          expect(find.text('第2認証が必要です'), findsOneWidget, reason: title);
          expect(find.text('第2パスワードを設定'), findsNothing, reason: title);
          expect(find.text('private payload'), findsNothing, reason: title);
          await begin(tester);
          pending!.complete(title != '現場管理');
          await settle(tester);
          if (title == '現場管理') {
            expect(find.text('private payload'), findsNothing, reason: title);
            await begin(tester);
            pending!.complete(true);
            await settle(tester);
          }
          expect(find.text('private payload'), findsOneWidget, reason: title);
        }
        expect(nativeCalls, 0);
        expect(
          requests.where(
            (request) => request.url.path.endsWith('/set_secondary_password'),
          ),
          isEmpty,
        );
      },
    );
    testWidgets(
      'stale Web setup preserves a password already configured on the server',
      (tester) async {
        configured = false;
        await open(tester, setup: true);
        configured = true;
        for (final field in find.byType(TextField).evaluate().toList()) {
          await tester.enterText(
            find.byWidget(field.widget),
            'synthetic-secondary',
          );
        }
        await tester.tap(find.text('設定して開く'));
        await settle(tester);
        expect(find.text('第2パスワードで開く'), findsOneWidget);
        expect(find.text('private payload'), findsNothing);
        expect(
          requests.where(
            (request) => request.url.path.endsWith('/set_secondary_password'),
          ),
          isEmpty,
        );
      },
    );
    return;
  }
  testWidgets(
    'background rejects delayed password success; fresh foreground retry still works',
    (tester) async {
      await open(tester);
      await begin(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      pending!.complete(true);
      await settle(tester);
      expect(find.text('private payload'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text('private payload'), findsNothing);
      await begin(tester);
      pending!.complete(true);
      await settle(tester);
      expect(find.text('private payload'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          'sko_secondary_biometric_enabled_$actorA',
        ),
        true,
      );
      expect(
        requests
            .where((r) => r.url.path.endsWith('/verify_secondary_password'))
            .length,
        2,
      );
    },
  );
  testWidgets(
    'actor switch rejects delayed success without identity or password mutation',
    (tester) async {
      await open(tester);
      await begin(tester);
      await tester.runAsync(
        () => Supabase.instance.client.auth.setInitialSession(session(actorB)),
      );
      pending!.complete(true);
      await settle(tester);
      expect(find.text('private payload'), findsNothing);
      expect(Supabase.instance.client.auth.currentUser!.id, actorB);
      expect(
        requests.every(
          (r) =>
              r.url.path.endsWith('/secondary_password_configured') ||
              r.url.path.endsWith('/verify_secondary_password') ||
              r.url.path.endsWith('/company_logos113'),
        ),
        true,
        reason: requests.map((r) => r.url.path).join(','),
      );
    },
  );
  testWidgets(
    'native inactive completion waits for resumed before revealing content',
    (tester) async {
      await open(tester);
      nativePending = Completer<bool>();
      await tester.tap(find.text('Face ID / Touch IDで開く'));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      nativePending!.complete(true);
      await settle(tester);
      expect(find.text('private payload'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text('private payload'), findsOneWidget);
    },
  );
  testWidgets(
    'old resumed completion cannot release busy state owned by a fresh retry',
    (tester) async {
      await open(tester);
      await begin(tester);
      final old = pending!;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      await begin(tester);
      final fresh = pending!;
      old.complete(true);
      await settle(tester);
      expect(find.text('private payload'), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      fresh.complete(true);
      await settle(tester);
      expect(find.text('private payload'), findsOneWidget);
    },
  );
  testWidgets('native real background rejects delayed success after resume', (
    tester,
  ) async {
    await open(tester);
    nativePending = Completer<bool>();
    await tester.tap(find.text('Face ID / Touch IDで開く'));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    nativePending!.complete(true);
    await settle(tester);
    expect(find.text('private payload'), findsNothing);
  });
  testWidgets(
    'setup native callback after background never submits cleared password',
    (tester) async {
      configured = false;
      await open(tester, setup: true);
      nativePending = Completer<bool>();
      await tester.enterText(
        find.byType(TextField).at(0),
        'synthetic-new-secondary',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'synthetic-new-secondary',
      );
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      await tester.ensureVisible(find.text('設定して開く'));
      await tester.tap(find.text('設定して開く'));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      nativePending!.complete(true);
      await settle(tester);
      expect(
        requests.where((r) => r.url.path.endsWith('/set_secondary_password')),
        isEmpty,
      );
      expect(find.text('private payload'), findsNothing);
    },
  );
  testWidgets(
    'setup native inactive waits then submits captured password once on resume',
    (tester) async {
      configured = false;
      await open(tester, setup: true);
      nativePending = Completer<bool>();
      await tester.enterText(
        find.byType(TextField).at(0),
        'synthetic-new-secondary',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'synthetic-new-secondary',
      );
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      await tester.ensureVisible(find.text('設定して開く'));
      await tester.tap(find.text('設定して開く'));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      nativePending!.complete(true);
      await settle(tester);
      expect(
        requests.where((r) => r.url.path.endsWith('/set_secondary_password')),
        isEmpty,
      );
      expect(find.text('private payload'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      final saves = requests
          .where((r) => r.url.path.endsWith('/set_secondary_password'))
          .toList();
      expect(saves.length, 1);
      expect(jsonDecode(saves.single.body), {
        'p_password': 'synthetic-new-secondary',
      });
      expect(find.text('private payload'), findsOneWidget);
    },
  );
  testWidgets(
    'token refresh during verification rejects old proof and permits reload and retry',
    (tester) async {
      await open(tester);
      await begin(tester);
      await tester.runAsync(
        () => Supabase.instance.client.auth.setInitialSession(
          session(actorA, epoch: 1),
        ),
      );
      pending!.complete(true);
      await settle(tester);
      expect(find.text('private payload'), findsNothing);
      await tester.tap(find.text('再読み込み'));
      await settle(tester);
      await begin(tester);
      pending!.complete(true);
      await settle(tester);
      expect(find.text('private payload'), findsOneWidget);
    },
  );
  testWidgets(
    'token refresh during initial status load does not leave an endless spinner',
    (tester) async {
      pendingConfigured = Completer<bool>();
      await open(tester, loading: true);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.runAsync(
        () => Supabase.instance.client.auth.setInitialSession(
          session(actorA, epoch: 2),
        ),
      );
      pendingConfigured!.complete(true);
      await settle(tester);
      pendingConfigured = null;
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('private payload'), findsNothing);
      await tester.tap(find.text('再読み込み'));
      await settle(tester);
      expect(find.text('第2認証が必要です'), findsOneWidget);
    },
  );
  testWidgets(
    'setup native exception ends before a delayed server save becomes inactive',
    (tester) async {
      configured = false;
      await open(tester, setup: true);
      nativePending = Completer<bool>();
      pendingSave = Completer<void>();
      await tester.enterText(
        find.byType(TextField).at(0),
        'synthetic-new-secondary',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'synthetic-new-secondary',
      );
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      await tester.ensureVisible(find.text('設定して開く'));
      await tester.tap(find.text('設定して開く'));
      await tester.pump();
      nativePending!.complete(true);
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      expect(
        requests
            .where((r) => r.url.path.endsWith('/set_secondary_password'))
            .length,
        1,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      pendingSave!.complete();
      await settle(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text('private payload'), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      expect(
        requests
            .where((r) => r.url.path.endsWith('/set_secondary_password'))
            .length,
        1,
      );
    },
  );
  for (final setup in [false, true]) {
    for (final error in [false, true]) {
      testWidgets(
        'native inactive ${error ? "error" : "cancel"} setup=$setup permits resumed retry',
        (tester) async {
          configured = !setup;
          await open(tester, setup: setup);
          nativePending = Completer<bool>();
          if (setup) {
            await tester.enterText(
              find.byType(TextField).at(0),
              'synthetic-new-secondary',
            );
            await tester.enterText(
              find.byType(TextField).at(1),
              'synthetic-new-secondary',
            );
            await tester.ensureVisible(find.byType(SwitchListTile));
            await tester.tap(find.byType(SwitchListTile));
            await tester.pump();
          }
          final button = find.text(setup ? '設定して開く' : 'Face ID / Touch IDで開く');
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pump();
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          if (error) {
            nativePending!.completeError(
              PlatformException(code: 'synthetic_native_error'),
            );
          } else {
            nativePending!.complete(false);
          }
          await settle(tester);
          expect(find.text('private payload'), findsNothing);
          expect(
            requests.where(
              (r) => r.url.path.endsWith('/set_secondary_password'),
            ),
            isEmpty,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await settle(tester);
          nativePending = Completer<bool>();
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pump();
          nativePending!.complete(true);
          await settle(tester);
          expect(find.text('private payload'), findsOneWidget);
          expect(
            requests
                .where((r) => r.url.path.endsWith('/set_secondary_password'))
                .length,
            setup ? 1 : 0,
          );
        },
      );
    }
  }
}

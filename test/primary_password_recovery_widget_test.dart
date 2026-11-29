import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sk_works/features/auth/secure_onboarding_pages.dart';
import 'package:sk_works/features/auth/existing_google_login.dart';
import 'package:sk_works/features/auth/secure_onboarding_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _id = '20000000-0000-0000-0000-000000000001';
Map<String, dynamic> _user() => {
  'id': _id,
  'aud': 'authenticated',
  'app_metadata': <String, dynamic>{},
  'user_metadata': <String, dynamic>{},
  'created_at': '2026-10-16T00:00:00Z',
};
String _token() {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.${part({'sub': _id, 'session_id': '20000000-0000-0000-0000-000000000099', 'role': 'authenticated', 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.synthetic';
}

class _Wire {
  _Wire() {
    client = SupabaseClient(
      'https://primary-recovery-fixture.invalid',
      'public_fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        if (r.url.path == '/functions/v1/register-approved-phone')
          return http.Response('', 204, request: r);
        if (r.url.path == '/auth/v1/token' || r.url.path == '/auth/v1/verify')
          return http.Response(
            jsonEncode({
              'access_token': _token(),
              'refresh_token': 'synthetic',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': _user(),
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        if (r.url.path == '/auth/v1/resend')
          return http.Response(
            '{}',
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        throw StateError('Unexpected authentication request: ${r.url.path}');
      }),
    );
    repository = SecureOnboardingRepository.forClient(client);
  }
  late final SupabaseClient client;
  late final SecureOnboardingRepository repository;
  final calls = <http.Request>[];
}

Future<void> _show(
  WidgetTester tester,
  _Wire w,
  VoidCallback onAuthenticated, {
  ExistingGoogleLogin? googleLogin,
}) async {
  debugPrint('primary fixture: prepare surface');
  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  debugPrint('primary fixture: mount');
  await tester.pumpWidget(
    MaterialApp(
      home: SecureAuthPage(
        repository: w.repository,
        onAuthenticated: onAuthenticated,
        googleLogin: googleLogin,
      ),
    ),
  );
  debugPrint('primary fixture: mounted');
}

// The pinned SDK subscription cancellation may complete in the real setup
// zone; drain that work as well as Flutter's fake UI scheduler.
Future<void> _settleAuth(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump(const Duration(milliseconds: 10));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
  }
  await tester.pumpAndSettle();
}

void main() {
  late List<_Wire> wires;
  setUpAll(() {
    wires = List.generate(6, (_) => _Wire());
  });
  tearDownAll(() async {
    for (final w in wires) {
      await w.client.dispose();
    }
  });
  testWidgets(
    'forgot is unavailable: no SMS, no update, no fake biometric and back clears credentials',
    (tester) async {
      final w = wires[0];
      var authenticated = 0;
      await _show(tester, w, () => authenticated++);
      await tester.enterText(find.byType(TextField).at(0), '09012345678');
      await tester.enterText(
        find.byType(TextField).at(1),
        'synthetic-password',
      );
      await tester.tap(find.text('本パスワードを忘れた方'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('本パスワードはログイン用で、第2パスワードとは別です。'),
        findsOneWidget,
      );
      expect(find.textContaining('本パスワードは変わりません。'), findsOneWidget);
      expect(find.textContaining('この環境ではGoogleログインは利用できません。'), findsOneWidget);
      expect(find.textContaining('Googleでログインできる方は'), findsNothing);
      expect(
        find.textContaining('登録済みの電話番号または確認済みメールと、保存した本パスワードを使います。'),
        findsOneWidget,
      );
      expect(find.textContaining('Google用のパスワードとは別です。'), findsOneWidget);
      expect(find.textContaining('この画面からの再設定・SMS復旧は利用できません。'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('本人確認SMSを送信'), findsNothing);
      expect(find.byIcon(Icons.fingerprint), findsNothing);
      expect(w.calls, isEmpty);
      expect(authenticated, 0);
      expect(w.client.auth.currentSession, isNull);
      await tester.tap(find.text('通常ログインへ戻る'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('本パスワード（ログイン用）'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        isEmpty,
      );
      expect(find.text('従業員登録QRでログイン'), findsNothing);
      expect(
        find.byKey(const ValueKey('initial-registration-entry')),
        findsOneWidget,
      );
      expect(w.calls, isEmpty);
      debugPrint('primary fixture: forgot assertions complete');
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
  testWidgets('ordinary phone password login still authenticates through SDK', (
    tester,
  ) async {
    final w = wires[1];
    var authenticated = 0;
    await _show(tester, w, () => authenticated++);
    await tester.enterText(find.byType(TextField).at(0), '09012345678');
    await tester.enterText(find.byType(TextField).at(1), 'synthetic-password');
    await tester.tap(find.text('ログイン').last);
    await _settleAuth(tester);
    expect(authenticated, 1);
    expect(w.client.auth.currentUser!.id, _id);
    expect(w.calls.length, 1);
    expect(w.calls.single.url.path, '/auth/v1/token');
    expect(w.calls.single.url.queryParameters['grant_type'], 'password');
    expect(
      jsonDecode(w.calls.single.body),
      containsPair('phone', '+819012345678'),
    );
    expect(
      w.calls.where(
        (r) => r.url.path == '/auth/v1/otp' || r.url.path == '/auth/v1/user',
      ),
      isEmpty,
    );
  }, timeout: const Timeout(Duration(seconds: 30)));
  testWidgets(
    'available Google entry keeps recovery guidance on the current environment',
    (tester) async {
      final w = wires[3];
      var authenticated = 0;
      await _show(
        tester,
        w,
        () => authenticated++,
        googleLogin: ExistingGoogleLogin(w.client),
      );
      expect(find.text('登録済みのGoogleでログイン'), findsOneWidget);
      await tester.tap(find.text('本パスワードを忘れた方'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Googleでログインできる方は'), findsOneWidget);
      expect(find.textContaining('この環境ではGoogleログインは利用できません。'), findsNothing);
      expect(w.calls, isEmpty);
      expect(authenticated, 0);
      expect(find.byType(TextField), findsNothing);
    },
  );
  testWidgets(
    'dedicated administrator registration uses approval code without recovery or employee QR',
    (tester) async {
      final w = wires[2];
      var authenticated = 0;
      await _show(tester, w, () => authenticated++);
      expect(find.text('従業員登録QRでログイン'), findsNothing);
      expect(
        find.byKey(const ValueKey('initial-registration-entry')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('initial-registration-entry')),
      );
      await tester.tap(
        find.byKey(const ValueKey('initial-registration-entry')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('initial-choice-administrator')),
      );
      await tester.pumpAndSettle();
      final code = 'a' * 48;
      await tester.enterText(find.byType(TextField).at(0), '09012345678');
      await tester.enterText(
        find.byType(TextField).at(1),
        'synthetic-password',
      );
      await tester.enterText(
        find.byKey(const ValueKey('registration-approval-code')),
        code,
      );
      await tester.enterText(
        find.byType(TextField).at(3),
        'synthetic-password',
      );
      final submit = find.text('承認コードで登録する');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await _settleAuth(tester);
      expect(authenticated, 1);
      expect(w.calls.map((r) => r.url.path), [
        '/functions/v1/register-approved-phone',
        '/auth/v1/token',
      ]);
      expect(
        jsonDecode(w.calls.first.body),
        containsPair('approvalCode', code),
      );
      expect(w.calls.last.url.queryParameters['grant_type'], 'password');
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
  for (final googleAvailable in [false, true]) {
    testWidgets(
      'English recovery guidance preserves availability and never sends SMS ($googleAvailable)',
      (tester) async {
        final w = wires[googleAvailable ? 5 : 4];
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
        addTearDown(
          () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
            'ja',
          ),
        );
        var authenticated = 0;
        await _show(
          tester,
          w,
          () => authenticated++,
          googleLogin: googleAvailable ? ExistingGoogleLogin(w.client) : null,
        );
        final forgot = find.text(SkoLanguageController.tr('本パスワードを忘れた方'));
        await tester.ensureVisible(forgot);
        await tester.tap(forgot);
        await tester.pumpAndSettle();
        for (final text in tester.widgetList<Text>(find.byType(Text))) {
          final value = text.data ?? text.textSpan?.toPlainText() ?? '';
        // The language switch deliberately names Japanese in Japanese.
        if (value == '日本語') continue;
          expect(
            RegExp(r'[\u3040-\u30ff\u3400-\u9fff]').hasMatch(value),
            isFalse,
            reason: value,
          );
        }
        expect(
          find.textContaining('Google sign-in is unavailable'),
          googleAvailable ? findsNothing : findsOneWidget,
        );
        expect(
          find.textContaining('If you can sign in with Google'),
          googleAvailable ? findsOneWidget : findsNothing,
        );
        expect(find.byType(TextField), findsNothing);
        expect(w.calls, isEmpty);
        expect(authenticated, 0);
      },
    );
  }
}

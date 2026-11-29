import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:sk_works/features/auth/existing_google_login.dart';

import 'app_auth_mutation_gateway_test.dart' show Wire;
import 'existing_google_gateway_boundary_test.dart'
    show BrowserSpy, MemoryPkce, nativeClient;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment(
    'SKO_ANDROID_EXISTING_GOOGLE_LOGIN_ENABLED',
  );

  test(
    'Android Google gate preserves callback and enforces browser PKCE',
    () async {
      final wire = Wire();
      final pkce = MemoryPkce();
      final client = nativeClient(wire, pkce: pkce);
      final previous = UrlLauncherPlatform.instance;
      final browser = BrowserSpy();
      UrlLauncherPlatform.instance = browser;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        expect(ExistingGoogleLogin.supportedPlatform, enabled);
        if (!enabled) {
          await expectLater(
            ExistingGoogleLogin(client).launch(),
            throwsUnsupportedError,
          );
          expect(pkce.writes, 0);
          expect(browser.urls, isEmpty);
        } else {
          expect(await ExistingGoogleLogin(client).launch(), isTrue);
          final request = browser.urls.single;
          expect(request.path, '/auth/v1/authorize');
          expect(request.queryParameters['provider'], 'google');
          expect(
            request.queryParameters['redirect_to'],
            ExistingGoogleLogin.nativeRedirect,
          );
          expect(request.queryParameters['code_challenge'], isNotEmpty);
          expect(
            request.queryParameters['code_challenge_method']?.toLowerCase(),
            's256',
          );
          expect(
            browser.options.single.mode,
            PreferredLaunchMode.externalApplication,
          );
          expect(pkce.writes, 1);
        }
        expect(wire.calls, isEmpty);
        expect(client.auth.currentSession, isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
        UrlLauncherPlatform.instance = previous;
        await client.dispose();
      }
    },
  );
}

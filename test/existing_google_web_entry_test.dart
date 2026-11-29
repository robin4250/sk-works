import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:sk_works/features/auth/app_auth_mutation_gateway.dart';
import 'package:sk_works/features/auth/existing_google_login.dart';

import 'app_auth_mutation_gateway_test.dart' as auth;
import 'existing_google_gateway_boundary_test.dart' as fixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Web Google uses the canonical HTTPS callback and SDK PKCE without signing in', () async {
    final wire = auth.Wire();
    final storage = fixture.MemoryPkce();
    final client = fixture.nativeClient(wire, pkce: storage);
    final previous = UrlLauncherPlatform.instance;
    final browser = fixture.BrowserSpy();
    UrlLauncherPlatform.instance = browser;
    try {
      expect(ExistingGoogleLogin.supportedPlatform, ExistingGoogleLogin.webEnabled);
      if (!ExistingGoogleLogin.webEnabled) {
        await expectLater(ExistingGoogleLogin(client).launch(), throwsUnsupportedError);
        expect(browser.urls, isEmpty);
        expect(storage.writes, 0);
      } else {
        expect(await ExistingGoogleLogin(client).launch(), isTrue);
        final request = browser.urls.single;
        expect(request.queryParameters['provider'], 'google');
        expect(request.queryParameters['redirect_to'], 'https://app.skojapan.com/');
        expect(request.queryParameters['prompt'], 'select_account');
        expect(request.queryParameters['code_challenge'], isNotEmpty);
        expect(request.queryParameters['code_challenge_method']?.toLowerCase(), 's256');
        expect(browser.options.single.webOnlyWindowName, '_self');
        expect(storage.writes, 1);
      }
      expect(wire.calls, isEmpty);
      expect(client.auth.currentSession, isNull);
    } finally {
      UrlLauncherPlatform.instance = previous;
      await client.dispose();
      await wire.client.dispose();
    }
  }, skip: !kIsWeb);

  test('Web Google never opens an OAuth page after a logout during PKCE storage', () async {
    final wire = auth.Wire();
    final storage = fixture.MemoryPkce()..writeGate = Completer<void>();
    final client = fixture.nativeClient(wire, pkce: storage);
    final previous = UrlLauncherPlatform.instance;
    final browser = fixture.BrowserSpy();
    UrlLauncherPlatform.instance = browser;
    try {
      final handoff = ExistingGoogleLogin(client).launch();
      final rejected = expectLater(handoff, throwsStateError);
      for (var i = 0; i < 40 && storage.writes == 0; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(storage.writes, 1);
      await AppAuthMutationGateway.forClient(client).signOut();
      storage.writeGate!.complete();
      await rejected;
      expect(browser.urls, isEmpty);
      expect(client.auth.currentSession, isNull);
      expect(wire.calls, isEmpty);
    } finally {
      UrlLauncherPlatform.instance = previous;
      await client.dispose();
      await wire.client.dispose();
    }
  }, skip: !kIsWeb || !ExistingGoogleLogin.webEnabled);
}

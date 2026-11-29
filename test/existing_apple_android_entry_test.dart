import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:sk_works/features/auth/app_auth_mutation_gateway.dart';
import 'package:sk_works/features/auth/existing_google_login.dart';

import 'app_auth_mutation_gateway_test.dart' as auth;
import 'existing_google_gateway_boundary_test.dart' as fixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android Apple handoff requires both configured native callback gates', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final wire = auth.Wire();
    final storage = fixture.MemoryPkce();
    final client = fixture.nativeClient(wire, pkce: storage);
    final previous = UrlLauncherPlatform.instance;
    final browser = fixture.BrowserSpy();
    UrlLauncherPlatform.instance = browser;
    try {
      final login = ExistingGoogleLogin(client, provider: OAuthProvider.apple);
      if (!ExistingGoogleLogin.androidEnabled || !ExistingGoogleLogin.androidAppleEnabled) {
        await expectLater(login.launch(), throwsUnsupportedError);
        expect(browser.urls, isEmpty);
        expect(storage.writes, 0);
      } else {
        expect(await login.launch(), isTrue);
        final request = browser.urls.single;
        expect(request.queryParameters['provider'], 'apple');
        expect(request.queryParameters['redirect_to'], ExistingGoogleLogin.nativeRedirect);
        expect(request.queryParameters['prompt'], isNull);
        expect(request.queryParameters['code_challenge'], isNotEmpty);
        expect(request.queryParameters['code_challenge_method']?.toLowerCase(), 's256');
        expect(browser.options.single.mode, PreferredLaunchMode.externalApplication);
      }
      expect(client.auth.currentSession, isNull);
      expect(wire.calls, isEmpty);
    } finally {
      UrlLauncherPlatform.instance = previous;
      await client.dispose();
      await wire.client.dispose();
    }
  });

  test('Apple native handoff is cancelled before browser launch if logout wins the PKCE race', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final wire = auth.Wire();
    final storage = fixture.MemoryPkce()..writeGate = Completer<void>();
    final client = fixture.nativeClient(wire, pkce: storage);
    final previous = UrlLauncherPlatform.instance;
    final browser = fixture.BrowserSpy();
    UrlLauncherPlatform.instance = browser;
    try {
      final handoff = ExistingGoogleLogin(client, provider: OAuthProvider.apple).launch();
      final rejected = expectLater(handoff, throwsStateError);
      for (var i = 0; i < 40 && storage.writes == 0; i++) {
        await Future<void>.value();
      }
      expect(storage.writes, 1);
      await AppAuthMutationGateway.forClient(client).signOut();
      storage.writeGate!.complete();
      await rejected;
      expect(browser.urls, isEmpty);
      expect(client.auth.currentSession, isNull);
    } finally {
      if (!storage.writeGate!.isCompleted) storage.writeGate!.complete();
      UrlLauncherPlatform.instance = previous;
      await client.dispose();
      await wire.client.dispose();
    }
  }, skip: !ExistingGoogleLogin.androidEnabled || !ExistingGoogleLogin.androidAppleEnabled);

  test('iOS cannot accidentally bypass the existing-Apple broker using the Android OAuth path', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final wire = auth.Wire();
    final storage = fixture.MemoryPkce();
    final client = fixture.nativeClient(wire, pkce: storage);
    try {
      await expectLater(
        ExistingGoogleLogin(client, provider: OAuthProvider.apple).launch(),
        throwsUnsupportedError,
      );
      expect(storage.writes, 0);
      expect(client.auth.currentSession, isNull);
      expect(wire.calls, isEmpty);
    } finally {
      await client.dispose();
      await wire.client.dispose();
    }
  });
}

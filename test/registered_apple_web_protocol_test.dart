import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:sk_works/features/auth/registered_apple_login.dart';
import 'package:sk_works/features/auth/registered_apple_web_protocol.dart';
import 'package:sk_works/features/auth/registered_apple_web.dart' as platform;

void main() {
  test(
    'only explicitly enabled native Android selects the owned OAuth route',
    () {
      final before = debugDefaultTargetPlatformOverride;
      addTearDown(() => debugDefaultTargetPlatformOverride = before);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(
        RegisteredAppleLogin.usesAndroidOAuth,
        const bool.fromEnvironment(
          'SKO_ANDROID_REGISTERED_APPLE_LOGIN_ENABLED',
        ),
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(RegisteredAppleLogin.usesAndroidOAuth, isFalse);
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(RegisteredAppleLogin.usesAndroidOAuth, isFalse);
    },
  );
  final state = List.filled(43, 'S').join();
  final nonce = List.filled(43, 'N').join();
  test(
    'exact correlated credential retains ID token and memory-only raw nonce',
    () {
      expect(
        completeAppleWebCredential(
          expectedState: state,
          rawNonce: nonce,
          returnedState: state,
          idToken: 'header.claims.signature',
        ),
        {'id_token': 'header.claims.signature', 'nonce': nonce},
      );
    },
  );
  test('missing or another request state refuses all credentials', () {
    for (final returned in [null, '', '$state-other']) {
      expect(
        () => completeAppleWebCredential(
          expectedState: state,
          rawNonce: nonce,
          returnedState: returned,
          idToken: 'header.claims.signature',
        ),
        throwsStateError,
      );
    }
  });
  test('malformed token and nonce never proceed to the broker', () {
    for (final token in [
      null,
      '',
      'header.claims',
      'header..signature',
      List.filled(16385, 'x').join(),
    ]) {
      expect(
        () => completeAppleWebCredential(
          expectedState: state,
          rawNonce: nonce,
          returnedState: state,
          idToken: token,
        ),
        throwsStateError,
      );
    }
    expect(
      () => completeAppleWebCredential(
        expectedState: state,
        rawNonce: 'bad',
        returnedState: state,
        idToken: 'header.claims.signature',
      ),
      throwsStateError,
    );
  });
  test('VM native stub cannot invoke browser credentials', () async {
    expect(platform.available, isFalse);
    await expectLater(platform.requestCredential(), throwsUnsupportedError);
  });
}

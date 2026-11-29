import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'registered_apple_web_protocol.dart';

const _origin = 'https://app.skojapan.com';
const _clientId = 'com.skworks.skWorks.signin';

@JS('AppleID.auth')
external _AppleAuth? get _appleAuth;

extension type _AppleAuth(JSObject _) implements JSObject {
  external void init(JSObject configuration);
  external JSPromise<_AppleResponse> signIn();
}

extension type _AppleResponse(JSObject _) implements JSObject {
  external _AppleAuthorization? get authorization;
}

extension type _AppleAuthorization(JSObject _) implements JSObject {
  external String? get state;
  @JS('id_token')
  external String? get idToken;
}

bool get available =>
    const bool.fromEnvironment('SKO_REGISTERED_APPLE_WEB_ENABLED') &&
    Uri.base.origin == _origin;

Future<Map<String, Object?>> requestCredential() async {
  final auth = _appleAuth;
  if (!available || auth == null) {
    throw StateError('Appleログインを読み込めませんでした。');
  }
  final random = Random.secure();
  String randomValue() => base64Url
      .encode(List<int>.generate(32, (_) => random.nextInt(256)))
      .replaceAll('=', '');
  final nonce = randomValue();
  final state = randomValue();
  auth.init(
    {
          'clientId': _clientId,
          'redirectURI': '$_origin/',
          'nonce': sha256.convert(utf8.encode(nonce)).toString(),
          'state': state,
          'usePopup': true,
        }.jsify()!
        as JSObject,
  );
  final result = (await auth.signIn().toDart).authorization;
  return completeAppleWebCredential(
    expectedState: state,
    rawNonce: nonce,
    returnedState: result?.state,
    idToken: result?.idToken,
  );
}

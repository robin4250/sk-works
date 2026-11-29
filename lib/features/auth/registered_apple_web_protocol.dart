/// Validates browser callback correlation before any credential reaches Auth.
/// Cryptographic Apple token validation belongs to the existing-account broker.
Map<String, Object?> completeAppleWebCredential({
  required String expectedState,
  required String rawNonce,
  required String? returnedState,
  required String? idToken,
}) {
  final noncePattern = RegExp(r'^[A-Za-z0-9_-]{43,128}$');
  if (!noncePattern.hasMatch(expectedState) ||
      !noncePattern.hasMatch(rawNonce) ||
      returnedState != expectedState ||
      idToken == null ||
      idToken.length > 16384 ||
      idToken.split('.').length != 3 ||
      idToken.split('.').any((part) => part.isEmpty)) {
    throw StateError('Appleの本人確認を完了できませんでした。');
  }
  return {'id_token': idToken, 'nonce': rawNonce};
}

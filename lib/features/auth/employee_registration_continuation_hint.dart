/// Display hint only, consumed after the employee guide was verified. It never
/// changes the invitation UUID, account, password or any authorization decision.
/// The verified guide gate survives startup consuming its URL fragment.
bool employeeRegistrationContinuationHint(
  Uri uri, {
  required bool verifiedEmployeeGuide,
}) =>
    verifiedEmployeeGuide &&
    uri.scheme == 'https' &&
    uri.host == 'app.skojapan.com' &&
    uri.queryParametersAll['continue']?.length == 1 &&
    uri.queryParameters['continue'] == '1';

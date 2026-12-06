bool isSupportInvitationRoute147(Uri uri) =>
    uri.fragment.startsWith('/support-invite') ||
    (uri.scheme == 'com.skworks.sko' &&
        uri.host == 'login-callback' &&
        uri.path == '/support-invite');
String? supportInvitationToken147(Uri uri) {
  if (uri.scheme == 'com.skworks.sko') {
    if (uri.host != 'login-callback' ||
        uri.path != '/support-invite' ||
        uri.fragment.isNotEmpty ||
        uri.queryParametersAll.keys.any((k) => k != 'token' && k != 'lang') ||
        uri.queryParametersAll.values.any((v) => v.length != 1)) {
      return null;
    }
    final lang = uri.queryParameters['lang'];
    if (lang != null && lang != 'ja' && lang != 'en') return null;
    final token = uri.queryParameters['token'];
    return token != null && RegExp(r'^[a-f0-9]{64}$').hasMatch(token)
        ? token
        : null;
  }
  return RegExp(
    r'^/support-invite\?token=([a-f0-9]{64})$',
  ).firstMatch(uri.fragment)?.group(1);
}

Uri? supportInvitationLaunchUri147(Uri uri) {
  final token = supportInvitationToken147(uri);
  return token == null
      ? null
      : Uri.https(
          'app.skojapan.com',
          '/',
          uri.queryParameters['lang'] == null
              ? null
              : {'lang': uri.queryParameters['lang']!},
        ).replace(fragment: '/support-invite?token=$token');
}

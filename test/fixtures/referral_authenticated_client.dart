import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A live SDK session with a stable actor/session pair, backed only by mocks.
Future<SupabaseClient> referralAuthenticatedClient() async {
  const actor = '10000000-0000-0000-0000-000000000001';
  final user = {
    'id': actor,
    'aud': 'authenticated',
    'created_at': '2026-10-16T00:00:00Z',
    'app_metadata': <String, dynamic>{},
    'user_metadata': <String, dynamic>{},
  };
  final client = SupabaseClient(
    'https://referral-fixture.invalid',
    'fixture-public',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((r) async => http.Response(
      jsonEncode(r.url.path == '/auth/v1/user'
          ? user
          : {'code': '42501', 'message': 'fixture denied'}),
      r.url.path == '/auth/v1/user' ? 200 : 403,
      headers: {'content-type': 'application/json'},
      request: r,
    )),
  );
  String part(Object v) => base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
  await client.auth.recoverSession(jsonEncode({
    'access_token': '${part({'alg': 'HS256'})}.${part({'sub': actor, 'role': 'authenticated', 'session_id': 'fixture-session', 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.synthetic',
    'refresh_token': 'fixture-refresh',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': user,
  }));
  return client;
}

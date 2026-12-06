import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import '../auth/app_auth_mutation_gateway.dart';
import '../auth/apple_session_navigation_binding.dart';
import '../shared/trade_document_form_session.dart';

class SupportCompanyLogin146 {
  SupportCompanyLogin146(
    this.main, {
    http.Client Function()? httpClientFactory,
    String? endpoint148,
    String? publicKey148,
  }) : _httpClientFactory = httpClientFactory ?? http.Client.new,
       _endpoint148 = endpoint148 ?? SupabaseBackendConfig.url,
       _publicKey148 = publicKey148 ?? SupabaseBackendConfig.publishableKey;
  final SupabaseClient main;
  final http.Client Function() _httpClientFactory;
  final String _endpoint148, _publicKey148;

  Future<void> login({
    required String subId,
    required String companyId,
    required String actualRole,
    bool? fullBusiness,
    required String password,
    required bool Function() isCurrent,
  }) async {
    final captured = AppleSessionNavigationBinding.fromSession(
      main.auth.currentSession,
    );
    if (captured == null || password.isEmpty || !isCurrent()) {
      throw StateError('Current main sign-in required');
    }
    final lease = TradeDocumentFormSession(main);
    late final Map context;
    try {
      await lease.ready();
      final raw = await lease.rpc('prepare_support_login165', {
        'p_sub_id': subId,
      });
      await lease.ready();
      if (raw is! Map ||
          raw['protocol'] != 'sko-support-login-v2' ||
          raw['secondary_handoff'] is! String ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(raw['secondary_handoff']) ||
          raw['main_actor_id'] != captured.actorId ||
          raw['main_session_id'] != captured.sessionId ||
          raw['sub_id'] != subId ||
          raw['company_id'] != companyId ||
          raw['support_actor_id'] is! String ||
          !RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
          ).hasMatch(raw['support_actor_id']) ||
          raw['support_actor_id'] == captured.actorId ||
          raw['login_email'] !=
              'support-${raw['support_actor_id']}@subid.skojapan.invalid') {
        throw StateError('Unverified support login context');
      }
      context = raw;
    } finally {
      lease.dispose();
    }
    bool current() =>
        isCurrent() &&
        AppleSessionNavigationBinding.fromSession(main.auth.currentSession) ==
            captured;
    _SupportAuthHttp148? candidate;
    var completed = false;
    try {
      await AppAuthMutationGateway.forClient(
        main,
      ).switchVerifiedSupportSession146(
        () async {
          final isolated = candidate = _SupportAuthHttp148(
            _httpClientFactory(),
            _endpoint148,
            _publicKey148,
          );
          final session = await isolated.signIn(
            email: context['login_email'],
            password: password,
          );
          final binding = AppleSessionNavigationBinding.fromSession(session);
          final user = await isolated.user();
          if (session == null ||
              session.isExpired ||
              binding == null ||
              binding.actorId != context['support_actor_id'] ||
              user?.id != binding.actorId ||
              user?.appMetadata['sko_support_sub_id'] != subId) {
            throw StateError('Unverified support account');
          }
          final bound = await isolated.completeSecondary165(
            context['secondary_handoff'],
          );
          if (bound is! Map ||
              bound['protocol'] != 'sko-support-secondary-bound-v1' ||
              bound['actor_id'] != binding.actorId ||
              bound['session_id'] != binding.sessionId ||
              bound['main_actor_id'] != captured.actorId ||
              bound['main_session_id'] != captured.sessionId ||
              bound['sub_id'] != subId ||
              bound['company_id'] != companyId ||
              bound['verified'] != true ||
              !current()) {
            throw StateError('Unverified main secondary handoff');
          }
          final scope = await isolated.scope();
          if (scope is! Map ||
              scope['protocol'] != 'sko-support-business-v1' ||
              scope['actor_id'] != binding.actorId ||
              scope['session_id'] != binding.sessionId ||
              scope['main_actor_id'] != captured.actorId ||
              scope['sub_id'] != subId ||
              scope['company_id'] != companyId ||
              scope['actual_role'] != actualRole ||
              scope['full_business'] !=
                  (fullBusiness ?? (actualRole == 'manager')) ||
              !current()) {
            throw StateError('Unverified support company');
          }
          return session;
        },
        mainActorId: captured.actorId,
        supportActorId: context['support_actor_id'],
        isCurrent: current,
      );
      completed = true;
    } finally {
      final isolated = candidate;
      if (isolated != null) {
        if (!completed &&
            isolated.session != null &&
            isolated.session!.user.id != captured.actorId) {
          try {
            await isolated.retire();
          } catch (_) {}
        }
        isolated.close();
      }
    }
  }
}

/// Password verification must not create a GoTrueClient: its Web constructor
/// joins the project BroadcastChannel even when automatic refresh is disabled.
/// These explicit requests have no persistent session or cross-tab broadcasts.
class _SupportAuthHttp148 {
  _SupportAuthHttp148(this._client, String endpoint, this._key)
    : _base = Uri.parse(endpoint);
  final http.Client _client;
  final Uri _base;
  final String _key;
  Session? session;
  Map<String, String> get _headers => {
    'apikey': _key,
    'content-type': 'application/json',
    if (session != null) 'authorization': 'Bearer ${session!.accessToken}',
  };
  Uri _uri(String path, [Map<String, String>? query]) =>
      _base.replace(path: path, queryParameters: query);
  Future<http.Response> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
  }) async {
    final request = http.Request(method, _uri(path, query))
      ..headers.addAll(_headers);
    if (body != null) request.body = jsonEncode(body);
    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 20));
    final response = await http.Response.fromStream(
      streamed,
    ).timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Support authentication could not be verified.');
    }
    return response;
  }

  Future<Session?> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      'POST',
      '/auth/v1/token',
      query: {'grant_type': 'password'},
      body: {'email': email, 'password': password},
    );
    final raw = jsonDecode(response.body);
    if (raw is! Map<String, dynamic>) {
      throw StateError('Invalid support authentication response.');
    }
    return session = Session.fromJson(raw);
  }

  Future<User?> user() async {
    final raw = jsonDecode((await _send('GET', '/auth/v1/user')).body);
    return raw is Map<String, dynamic> ? User.fromJson(raw) : null;
  }

  Future<Object?> completeSecondary165(String handoff) async => jsonDecode(
    (await _send(
      'POST',
      '/rest/v1/rpc/complete_support_login165',
      body: {'p_handoff': handoff},
    )).body,
  );

  Future<Object?> scope() async => jsonDecode(
    (await _send(
      'POST',
      '/rest/v1/rpc/support_business_identity146',
      body: <String, Object?>{},
    )).body,
  );
  Future<void> retire() async {
    await _send('POST', '/auth/v1/logout', query: {'scope': 'local'});
    session = null;
  }

  void close() {
    session = null;
    _client.close();
  }
}

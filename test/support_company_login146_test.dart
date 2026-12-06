import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/support/support_company_login146.dart';
import 'app_auth_mutation_gateway_test.dart' as fixture;

const sub = '60000000-0000-0000-0000-000000000005';
const company = '60000000-0000-0000-0000-000000000006';
Map<String, dynamic> authenticatedSession({
  String uid = fixture.actor,
  String sid = fixture.sid,
}) {
  final value = fixture.session(uid: uid, sessionId: sid);
  final parts = (value['access_token'] as String).split('.');
  final claims =
      jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
          as Map;
  claims['role'] = 'authenticated';
  parts[1] = base64Url
      .encode(utf8.encode(jsonEncode(claims)))
      .replaceAll('=', '');
  value['access_token'] = parts.join('.');
  return value;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late fixture.Wire main;
  late List<http.Request> isolatedCalls;
  late Map<String, dynamic> context, scope, bound;
  late Map<String, dynamic> supportUser;
  late bool current;
  late bool rejectPassword;
  late SupportCompanyLogin146 service;
  setUp(() async {
    main = fixture.Wire();
    await main.client.auth.setInitialSession(
      jsonEncode(authenticatedSession()),
    );
    await Future<void>.delayed(Duration.zero);
    isolatedCalls = [];
    current = true;
    rejectPassword = false;
    supportUser = {
      ...fixture.user(fixture.other),
      'app_metadata': {'sko_support_sub_id': sub},
    };
    context = {
      'protocol': 'sko-support-login-v2',
      'secondary_handoff': List.filled(64, 'a').join(),
      'main_actor_id': fixture.actor,
      'main_session_id': fixture.sid,
      'sub_id': sub,
      'company_id': company,
      'support_actor_id': fixture.other,
      'login_email': 'support-${fixture.other}@subid.skojapan.invalid',
    };
    bound = {
      'protocol': 'sko-support-secondary-bound-v1',
      'actor_id': fixture.other,
      'session_id': fixture.nextSid,
      'main_actor_id': fixture.actor,
      'main_session_id': fixture.sid,
      'sub_id': sub,
      'company_id': company,
      'verified': true,
    };
    scope = {
      'protocol': 'sko-support-business-v1',
      'actor_id': fixture.other,
      'session_id': fixture.nextSid,
      'main_actor_id': fixture.actor,
      'sub_id': sub,
      'company_id': company,
      'actual_role': 'manager',
      'full_business': true,
    };
    main.respond = (request) async => fixture.Wire.json(
      request.url.path.endsWith('/prepare_support_login165')
          ? context
          : supportUser,
    );
    service = SupportCompanyLogin146(
      main.client,
      endpoint148: 'https://support-fixture.invalid',
      publicKey148: 'public-fixture',
      httpClientFactory: () => MockClient((request) async {
        http.Response json(Object value) => http.Response(
          jsonEncode(value),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
        isolatedCalls.add(request);
        expect(
          main.client.auth.currentUser?.id,
          fixture.actor,
          reason:
              'Candidate HTTP checks must not publish a sign-in or sign-out to the main SDK.',
        );
        if (request.url.path.endsWith('/token') && rejectPassword) {
          return http.Response('{}', 401, request: request);
        }
        if (request.url.path.endsWith('/token')) {
          return json({
            ...authenticatedSession(uid: fixture.other, sid: fixture.nextSid),
            'user': supportUser,
          });
        }
        if (request.url.path.endsWith('/user')) return json(supportUser);
        if (request.url.path.endsWith('/complete_support_login165')) {
          return json(bound);
        }
        if (request.url.path.endsWith('/support_business_identity146')) {
          return json(scope);
        }
        if (request.url.path.endsWith('/logout')) {
          return http.Response('', 204, request: request);
        }
        throw StateError('Unexpected fixture request');
      }),
    );
  });
  tearDown(() async {
    await main.client.dispose();
  });
  Future<void> login() => service.login(
    subId: sub,
    companyId: company,
    actualRole: 'manager',
    password: 'fixture-password',
    isCurrent: () => current,
  );
  test(
    'isolated Auth and exact server scope precede main session adoption',
    () async {
      await login();
      expect(main.client.auth.currentUser?.id, fixture.other);
      expect(
        isolatedCalls
            .map((r) => r.url.path)
            .any((p) => p.endsWith('/support_business_identity146')),
        true,
      );
      expect(
        isolatedCalls.where((r) => r.url.path.endsWith('/logout')),
        isEmpty,
      );
      expect(main.calls.any((r) => r.body.contains('fixture-password')), false);
      final token = isolatedCalls.singleWhere(
        (r) => r.url.path.endsWith('/token'),
      );
      expect(jsonDecode(token.body)['password'], 'fixture-password');
    },
  );
  test(
    'a different company scope rejects and retires only the candidate session',
    () async {
      scope['company_id'] = fixture.actor;
      await expectLater(login(), throwsStateError);
      expect(main.client.auth.currentUser?.id, fixture.actor);
      expect(
        isolatedCalls.where((r) => r.url.path.endsWith('/logout')),
        hasLength(1),
      );
    },
  );
  test('main SID mismatch never attempts password authentication', () async {
    context['main_session_id'] = fixture.nextSid;
    await expectLater(login(), throwsStateError);
    expect(isolatedCalls, isEmpty);
    expect(main.client.auth.currentUser?.id, fixture.actor);
  });
  test(
    'user-editable metadata cannot impersonate the trusted sub binding',
    () async {
      supportUser['app_metadata'] = <String, dynamic>{};
      supportUser['user_metadata'] = {'sko_support_sub_id': sub};
      await expectLater(login(), throwsStateError);
      expect(main.client.auth.currentUser?.id, fixture.actor);
      expect(
        isolatedCalls.where((r) => r.url.path.endsWith('/logout')),
        hasLength(1),
      );
    },
  );
  test('a revoked business grant is rejected before adoption', () async {
    scope['full_business'] = false;
    await expectLater(login(), throwsStateError);
    expect(main.client.auth.currentUser?.id, fixture.actor);
    expect(
      isolatedCalls.where((r) => r.url.path.endsWith('/logout')),
      hasLength(1),
    );
  });
  test(
    'refused password preserves the main session without logout events',
    () async {
      rejectPassword = true;
      final events = <AuthState>[];
      final subscription = main.client.auth.onAuthStateChange.listen(
        events.add,
      );
      await expectLater(login(), throwsStateError);
      await Future<void>.delayed(Duration.zero);
      expect(main.client.auth.currentUser?.id, fixture.actor);
      expect(
        events.where((e) => e.event == AuthChangeEvent.signedOut),
        isEmpty,
      );
      expect(
        isolatedCalls.where((r) => r.url.path.endsWith('/logout')),
        isEmpty,
      );
      await subscription.cancel();
    },
  );
  test(
    'read-only company scope is verified before adopting its viewer session',
    () async {
      scope['actual_role'] = 'viewer';
      scope['full_business'] = false;
      await service.login(
        subId: sub,
        companyId: company,
        actualRole: 'viewer',
        password: 'fixture-password',
        isCurrent: () => current,
      );
      expect(main.client.auth.currentUser?.id, fixture.other);
      final requests = isolatedCalls.where(
        (r) => !r.url.path.endsWith('/token'),
      );
      expect(
        requests.every(
          (r) => r.headers['authorization']?.startsWith('Bearer ') == true,
        ),
        true,
      );
    },
  );
  test(
    'an unverified secondary handoff cannot adopt a company session',
    () async {
      bound['verified'] = false;
      await expectLater(login(), throwsStateError);
      expect(main.client.auth.currentUser?.id, fixture.actor);
      expect(
        isolatedCalls.any(
          (r) => r.url.path.endsWith('/support_business_identity146'),
        ),
        false,
      );
    },
  );
  test('another main session handoff is rejected before adoption', () async {
    bound['main_session_id'] = fixture.nextSid;
    await expectLater(login(), throwsStateError);
    expect(main.client.auth.currentUser?.id, fixture.actor);
  });
  test(
    'legacy prepare response cannot bypass main secondary binding',
    () async {
      context['protocol'] = 'sko-support-login-v1';
      await expectLater(login(), throwsStateError);
      expect(isolatedCalls, isEmpty);
    },
  );
  test(
    'selected manager uses scoped business access without an admin projection',
    () async {
      scope['full_business'] = false;
      await service.login(
        subId: sub,
        companyId: company,
        actualRole: 'manager',
        fullBusiness: false,
        password: 'fixture-password',
        isCurrent: () => current,
      );
      expect(main.client.auth.currentUser?.id, fixture.other);
    },
  );
}

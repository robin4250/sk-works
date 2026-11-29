import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/worker_document_repository.dart';
import 'package:sk_works/features/people/worker_document_exemption.dart';

const actor = '81000000-0000-0000-0000-000000000001';
const company = '81000000-0000-0000-0000-000000000002';
const worker = '81000000-0000-0000-0000-000000000003';
const requirement = '81000000-0000-0000-0000-000000000004';
Map<String, dynamic> session(String sid) {
  String p(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return {
    'access_token':
        '${p({'alg': 'HS256'})}.${p({'sub': actor, 'session_id': sid, 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.synthetic',
    'refresh_token': 'synthetic-$sid',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {
      'id': actor,
      'aud': 'authenticated',
      'created_at': '2026-11-20T00:00:00Z',
      'app_metadata': {},
      'user_metadata': {},
    },
  };
}

void main() {
  late SupabaseClient client;
  late WorkerDocumentRepository repository;
  late List<http.Request> requests;
  Object? reply;
  int responseStatus = 200;
  bool transportTimeout = false;
  Completer<void>? wait;
  setUp(() async {
    requests = [];
    responseStatus = 200;
    transportTimeout = false;
    wait = null;
    reply = {
      'capability_version': 1,
      'item': {
        'company_id': company,
        'worker_id': worker,
        'requirement_id': requirement,
        'active': true,
        'version': 1,
        'reason': ownDriverLicenseNotHeldReason,
      },
    };
    client = SupabaseClient(
      'https://license.synthetic.invalid',
      'synthetic-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        requests.add(r);
        if (wait != null) await wait!.future;
        if (transportTimeout) throw TimeoutException('unconfirmed transport');
        return http.Response(
          jsonEncode(reply),
          responseStatus,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.setInitialSession(jsonEncode(session('sid-a')));
    repository = WorkerDocumentRepository.forTesting(client);
  });
  tearDown(() async => client.dispose());
  Future<void> save() => repository.setOwnDriverLicensePossession(
    companyId: company,
    workerId: worker,
    requirementId: requirement,
    hasLicense: false,
    expectedVersion: 0,
  );
  test(
    'single own command is scoped to exact IDs and captured bearer',
    () async {
      final bearer = 'Bearer ${client.auth.currentSession!.accessToken}';
      await save();
      expect(requests, hasLength(1));
      expect(
        requests.single.url.path,
        '/rest/v1/rpc/set_own_driver_license_possession',
      );
      expect(requests.single.headers['Authorization'], bearer);
      expect(jsonDecode(requests.single.body), {
        'p_company_id': company,
        'p_worker_id': worker,
        'p_requirement_id': requirement,
        'p_has_license': false,
        'p_expected_version': 0,
      });
    },
  );
  test(
    'wrong company or target and malformed receipt are rejected without fallback',
    () async {
      final base = Map<String, dynamic>.from(reply as Map);
      for (final item in [
        null,
        {},
        {...(base['item'] as Map), 'company_id': 'foreign'},
        {...(base['item'] as Map), 'worker_id': 'other'},
        {...(base['item'] as Map), 'version': 1.0},
        {...(base['item'] as Map), 'active': false},
      ]) {
        reply = {...base, 'item': item};
        await expectLater(save(), throwsStateError);
      }
      expect(requests, hasLength(6));
      expect(
        requests.every(
          (r) => r.url.path.endsWith('set_own_driver_license_possession'),
        ),
        true,
      );
    },
  );
  test(
    'logout or session replacement while command is pending invalidates receipt',
    () async {
      wait = Completer<void>();
      final pending = save();
      while (requests.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      await client.auth.setInitialSession(jsonEncode(session('sid-b')));
      wait!.complete();
      await expectLater(pending, throwsStateError);
      expect(requests, hasLength(1));
    },
  );
  test('no session cannot issue a mutation', () async {
    await client.auth.signOut(scope: SignOutScope.local);
    requests.clear();
    await expectLater(save(), throwsStateError);
    expect(requests, isEmpty);
  });
  test(
    'HTTP CAS rejection is surfaced once without retry or administrator fallback',
    () async {
      responseStatus = 409;
      reply = {
        'code': '40001',
        'message': 'License declaration changed; reload',
      };
      await expectLater(
        save(),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '40001'),
        ),
      );
      expect(requests, hasLength(1));
      expect(
        requests.single.url.path,
        endsWith('/set_own_driver_license_possession'),
      );
    },
  );
  test(
    'transport timeout never retries an ambiguously committed declaration',
    () async {
      transportTimeout = true;
      await expectLater(save(), throwsA(isA<TimeoutException>()));
      expect(requests, hasLength(1));
    },
  );
}

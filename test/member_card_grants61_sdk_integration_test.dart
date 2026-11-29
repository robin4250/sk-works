import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/people/member_permission_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Only URL routing is adapted. GoTrue issues every session and PostgREST
// executes every permission request; no authorization response is mocked.
class _LoopbackRouter extends http.BaseClient {
  _LoopbackRouter(this.authPort, this.restPort);
  final int authPort;
  final int restPort;
  final _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    final int port;
    final String suffix;
    if (path.startsWith('/auth/v1/')) {
      port = authPort;
      suffix = path.substring('/auth/v1'.length);
    } else if (path.startsWith('/rest/v1/')) {
      port = restPort;
      suffix = path.substring('/rest/v1'.length);
    } else {
      throw StateError('Unexpected integration API path');
    }
    final url = Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: port,
      path: suffix,
      query: request.url.hasQuery ? request.url.query : null,
    );
    final forwarded = http.Request(request.method, url)
      ..headers.addAll(request.headers)
      ..bodyBytes = await request.finalize().toBytes();
    return _inner.send(forwarded);
  }

  @override
  void close() => _inner.close();
}

Future<String> _fixtureSql(String database, String query) async {
  if (!const {
    'permissions60_a1_rollback_normal4',
    'permissions60_integrated_2',
  }.contains(database)) {
    throw StateError('Unexpected fixture database');
  }
  final result = await Process.run('docker', [
    'exec',
    '-i',
    'sko-permissions60-db',
    'psql',
    '-XqAt',
    '-U',
    'postgres',
    '-d',
    database,
    '-v',
    'ON_ERROR_STOP=1',
    '-c',
    query,
  ]);
  if (result.exitCode != 0) {
    throw StateError('Isolated fixture setup failed: ${result.stderr}');
  }
  return result.stdout.toString().trim();
}

void main() {
  final enabled = Platform.environment['SKO_PERMISSION61_REAL_AUTH'] == '1';
  for (final full in [false, true]) {
    test(
      'real SDK grants, revocation and denial: ${full ? 14 : 3} cards',
      () async {
        final database = full
            ? 'permissions60_integrated_2'
            : 'permissions60_a1_rollback_normal4';
        final authPort = full ? 58500 : 58814;
        final restPort = full ? 58501 : 58815;
        final clients = <SupabaseClient>[];
        Future<SupabaseClient> signup(String role) async {
          final client = SupabaseClient(
            'http://127.0.0.1:$restPort',
            'local-fixture-anon',
            httpClient: _LoopbackRouter(authPort, restPort),
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          );
          clients.add(client);
          final email =
              'grants61-${DateTime.now().microsecondsSinceEpoch}-$role@example.test';
          const password = 'Local-fixture-permissions61-only';
          final created = await http.post(
            Uri.parse('http://127.0.0.1:$authPort/signup'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          );
          expect(created.statusCode, 200);
          await client.auth.signInWithPassword(
            email: email,
            password: password,
          );
          expect(client.auth.currentUser, isNotNull);
          expect(client.auth.currentSession, isNotNull);
          return client;
        }

        try {
          final owner = await signup('owner');
          final viewer = await signup('viewer');
          final manager = await signup('manager');
          final foreign = await signup('foreign');
          final ids = (await _fixtureSql(
            database,
            "select gen_random_uuid()::text||','||gen_random_uuid()::text",
          )).split(',');
          final company = ids[0], other = ids[1];
          final ownerId = owner.auth.currentUser!.id;
          final viewerId = viewer.auth.currentUser!.id;
          final managerId = manager.auth.currentUser!.id;
          final foreignId = foreign.auth.currentUser!.id;
          expect(
            [
              company,
              other,
              ownerId,
              viewerId,
              managerId,
              foreignId,
            ].every((v) => RegExp(r'^[0-9a-f-]{36}$').hasMatch(v)),
            isTrue,
          );
          // Administrative seed of this test's new synthetic companies only.
          // Requests under test below use normal SDK sessions, never SET ROLE/JWT.
          await _fixtureSql(database, """
insert into public.companies(id,name) values('$company','Synthetic grants61'),('$other','Synthetic grants61 foreign');
insert into public.company_members(company_id,user_id,role) values
('$company','$ownerId','owner'),('$company','$viewerId','viewer'),
('$company','$managerId','manager'),('$other','$foreignId','owner');
""");
          final repository = MemberPermissionRepository.forTesting(owner);
          MemberPermissionRecord record(
            MemberCardGrantSnapshot s,
            Map<String, MemberCardAccess> cards, {
            String? role,
          }) => MemberPermissionRecord(
            userId: s.userId,
            displayName: 'Synthetic',
            role: role ?? s.role,
            permissions: const {},
            cardGrantSnapshot: s,
            cardGrants: cards,
          );
          for (final target in [viewer, manager]) {
            final uid = target.auth.currentUser!.id;
            final prior = await repository.readCardGrants(uid);
            expect(prior.companyId, company);
            expect(prior.cards.length, full ? 14 : 3);
            final cards = <String, MemberCardAccess>{};
            var index = 0;
            for (final key in prior.cards.keys) {
              cards[key] = MemberCardAccess.values[index++ % 3];
            }
            await repository.save(record(prior, cards));
            var saved = await repository.readCardGrants(uid);
            expect(saved.revision, prior.revision + 1);
            expect(saved.cards, cards);
            final own =
                await target.rpc(
                      'my_member_card_access',
                      params: {'p_company_id': company},
                    )
                    as Map;
            expect(own['cards'], {
              for (final e in cards.entries) e.key: e.value.name,
            });
            await expectLater(
              repository.save(record(prior, cards)),
              throwsA(
                isA<PostgrestException>().having(
                  (e) => e.code,
                  'code',
                  anyOf('40001', 'PT409'),
                ),
              ),
            );
            for (final forbidden in [target, foreign]) {
              await expectLater(
                MemberPermissionRepository.forTesting(
                  forbidden,
                ).save(record(saved, cards)),
                throwsA(
                  isA<PostgrestException>().having(
                    (e) => e.code,
                    'code',
                    '42501',
                  ),
                ),
              );
            }
            final afterDenied = await repository.readCardGrants(uid);
            expect(afterDenied.revision, saved.revision);
            expect(afterDenied.cards, cards);
            final none = {
              for (final key in saved.cards.keys) key: MemberCardAccess.none,
            };
            await repository.save(record(saved, none, role: 'worker'));
            saved = await repository.readCardGrants(uid);
            expect(saved.role, 'worker');
            expect(saved.cards, none);
            final revoked =
                await target.rpc(
                      'my_member_card_access',
                      params: {'p_company_id': company},
                    )
                    as Map;
            expect(
              (revoked['cards'] as Map).values.every((v) => v == 'none'),
              isTrue,
            );
          }
        } finally {
          for (final client in clients) {
            try {
              await client.auth.signOut();
            } finally {
              await client.dispose();
            }
          }
        }
      },
      skip: enabled ? false : 'Requires owned loopback Auth/REST fixtures.',
      timeout: const Timeout(Duration(seconds: 90)),
    );
  }
}

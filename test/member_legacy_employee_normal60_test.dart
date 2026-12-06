import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/people/member_permission_repository.dart';

// URI routing only, no fabricated response/token/claim. Auth and all RPCs are
// genuine owned loopback GoTrue/PostgREST. SQL below is fixture bootstrap only.
class _Router extends http.BaseClient {
  _Router(this.auth, this.rest);
  final String auth, rest;
  final _http = http.Client();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest r) async {
    final path = r.url.path;
    final String host, suffix;
    if (path.startsWith('/auth/v1/')) {
      host = auth;
      suffix = path.substring(8);
    } else if (path.startsWith('/rest/v1/')) {
      host = rest;
      suffix = path.substring(8);
    } else
      { throw StateError('Unexpected loopback path'); }
    final to = Uri.parse(
      host + suffix,
    ).replace(query: r.url.hasQuery ? r.url.query : null);
    final forwarded = http.Request(r.method, to)
      ..headers.addAll(r.headers)
      ..bodyBytes = await r.finalize().toBytes();
    return _http.send(forwarded);
  }

  @override
  void close() => _http.close();
}

final _integrated = Platform.environment['SKO_CORE60_INTEGRATED']=='1';
Future<String> _sql(String value) async {
  final p = await Process.run('docker', [
    'exec',
    'sko-permissions60-db',
    'psql',
    '-XqAt',
    '-U',
    'postgres',
    '-d',
    _integrated?'permissions60_integrated_2':'permissions60_adjustments',
    '-v',
    'ON_ERROR_STOP=1',
    '-c',
    value,
  ]);
  if (p.exitCode != 0) { throw StateError('Owned fixture SQL failed'); }
  return p.stdout.toString().trim();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // This opt-in is an actual loopback integration test, not a mocked HTTP test.
  HttpOverrides.global = null;
  test(
    'normal SDK legacy employee list/Home/CAS promotion never implicitly edits cards',
    () async {
      final c =
          jsonDecode(
                File(
                  _integrated?'../all-card-integrated-runtime60/runtime.private.json':'../adjustment-runtime60/runtime.private.json',
                ).readAsStringSync(),
              )
              as Map;
      expect(c['database'], _integrated?'permissions60_integrated_2':'permissions60_adjustments');
      expect(c['authUrl'], _integrated?'http://127.0.0.1:58500':'http://127.0.0.1:58400');
      expect(c['restUrl'], _integrated?'http://127.0.0.1:58501':'http://127.0.0.1:58401');
      final clients = <SupabaseClient>[];
      var assertions = 0;
      void verify(Object? got, Object? expected) {
        expect(got, expected);
        assertions++;
      }

      Future<SupabaseClient> signup(String tag) async {
        final client = SupabaseClient(
          c['restUrl'] as String,
          'local-fixture-anon',
          httpClient: _Router(c['authUrl'] as String, c['restUrl'] as String),
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        clients.add(client);
        final email =
            'legacy60-${DateTime.now().microsecondsSinceEpoch}-$tag@example.test';
        const password = 'Synthetic-normal-home-60-password';
        final result = await http.post(
          Uri.parse('${c['authUrl']}/signup'),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        );
        expect(result.statusCode, 200);
        await client.auth.signInWithPassword(email: email, password: password);
        verify(client.auth.currentSession != null, true);
        return client;
      }

      try {
        final owner = await signup('owner'),
            employee = await signup('employee');
        final oid = owner.auth.currentUser!.id,
            uid = employee.auth.currentUser!.id;
        final cid = await _sql('select gen_random_uuid()');
        for (final id in [cid, oid, uid]) {
          expect(RegExp(r'^[0-9a-f-]{36}$').hasMatch(id), true);
        }
        await _sql(
          "insert into public.companies(id,name)values('$cid','Synthetic legacy employee SDK');insert into public.company_members(company_id,user_id,role)values('$cid','$oid','owner'),('$cid','$uid','employee')",
        );
        final repo = MemberPermissionRepository.forTesting(owner);
        var listed = (await repo.loadAll()).singleWhere((r) => r.userId == uid);
        verify(listed.role, 'worker');
        var snap = await repo.readCardGrants(uid);
        verify(snap.role, 'worker');
        verify(
          snap.cards.values.every((v) => v == MemberCardAccess.none),
          true,
        );
        var home = await HomeMembershipRepository.forClient(
          employee,
        ).loadIdentity(companyId: cid);
        verify(home.role, 'worker');
        verify(home.isAdmin, false);
        verify(home.isSubAdmin, false);
        for (final key in knownMemberCardKeys) {
          verify(home.can('can_edit_card_$key'), false);
          verify(home.can('can_view_card_$key'), false);
        }
        // UI's normalized no-op leaves the legacy storage role intact and none.
        await repo.save(
          MemberPermissionRecord(
            userId: uid,
            displayName: 'Synthetic employee',
            role: 'worker',
            permissions: const {},
            cardGrantSnapshot: snap,
            cardGrants: snap.cards,
          ),
        );
        verify(
          await _sql(
            "select role::text from public.company_members where company_id='$cid'and user_id='$uid'",
          ),
          'employee',
        );
        for (final role in ['manager', 'viewer']) {
          final target = role == 'manager'
              ? employee
              : await signup('legacy-viewer');
          final targetId = target.auth.currentUser!.id;
          if (role == 'viewer') {
            expect(RegExp(r'^[0-9a-f-]{36}$').hasMatch(targetId), true);
            await _sql(
              "insert into public.company_members(company_id,user_id,role)values('$cid','$targetId','employee')",
            );
          }
          verify(
            await _sql(
              "select role::text from public.company_members where company_id='$cid'and user_id='$targetId'",
            ),
            'employee',
          );
          snap = await repo.readCardGrants(targetId);
          verify(snap.role, 'worker');
          await repo.save(
            MemberPermissionRecord(
              userId: targetId,
              displayName: 'Synthetic employee',
              role: role,
              permissions: const {},
              cardGrantSnapshot: snap,
              cardGrants: {
                for (final key in snap.cards.keys) key: MemberCardAccess.none,
              },
            ),
          );
          var current = await repo.readCardGrants(targetId);
          verify(current.role, role);
          verify(
            current.cards.values.every((v) => v == MemberCardAccess.none),
            true,
          );
          verify(
            await _sql(
              "select role::text from public.company_members where company_id='$cid'and user_id='$targetId'",
            ),
            role,
          );
          home = await HomeMembershipRepository.forClient(
            target,
          ).loadIdentity(companyId: cid);
          verify(home.role, role);
          for (final key in knownMemberCardKeys) {
            verify(home.can('can_edit_card_$key'), false);
            verify(home.can('can_view_card_$key'), false);
          }
          final changed = {
            ...current.cards,
            'payroll_adjustments': MemberCardAccess.edit,
          };
          await repo.save(
            MemberPermissionRecord(
              userId: targetId,
              displayName: 'Synthetic employee',
              role: role,
              permissions: const {},
              cardGrantSnapshot: current,
              cardGrants: changed,
            ),
          );
          current = await repo.readCardGrants(targetId);
          verify(current.cards['payroll_adjustments'], MemberCardAccess.edit);
          verify(
            current.cards.entries
                .where((e) => e.key != 'payroll_adjustments')
                .every((e) => e.value == MemberCardAccess.none),
            true,
          );
          await repo.save(
            MemberPermissionRecord(
              userId: targetId,
              displayName: 'Synthetic employee',
              role: 'worker',
              permissions: const {},
              cardGrantSnapshot: current,
              cardGrants: {
                for (final key in current.cards.keys)
                  key: MemberCardAccess.none,
              },
            ),
          );
          verify((await repo.readCardGrants(targetId)).role, 'worker');
        }
        File(
          _integrated?'../all-card-integrated-runtime60/adjustment/legacy-employee-sdk60.json':'../adjustment-runtime60/legacy-employee-sdk60.json',
        ).writeAsStringSync(
          jsonEncode({
            'passed': assertions,
            'ordinaryGoTrueSDK': true,
            'HomeAndMemberList': true,
            'noImplicitGrants': true,
            'productionWrites': 0,
          }),
        );
      } finally {
        for (final client in clients) {
          await client.auth.signOut();
          await client.dispose();
        }
      }
    },
    skip: Platform.environment['SKO_CORE60_NORMAL_HOME'] != '1'
        ? 'Owned normal GoTrue runtime opt-in required'
        : false,
  );
}

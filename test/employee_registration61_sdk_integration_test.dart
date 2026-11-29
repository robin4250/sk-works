import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/member_permission_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _RegistrationRouter extends http.BaseClient {
  final _inner = http.Client();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final auth = request.url.path.startsWith('/auth/v1/');
    final prefix = auth ? '/auth/v1' : '/rest/v1';
    if (!request.url.path.startsWith('$prefix/')) {
      throw StateError('Unexpected local fixture API');
    }
    final bytes = await request.finalize().toBytes();
    final copy =
        http.Request(
            request.method,
            Uri(
              scheme: 'http',
              host: '127.0.0.1',
              port: auth ? 58960 : 58961,
              path: request.url.path.substring(prefix.length),
              query: request.url.hasQuery ? request.url.query : null,
            ),
          )
          ..headers.addAll(request.headers)
          ..bodyBytes = bytes;
    return _inner.send(copy);
  }

  @override
  void close() => _inner.close();
}

Future<String> _sql(String query) async {
  final result = await Process.run('docker', [
    'exec',
    '-i',
    'sko-permissions60-db',
    'psql',
    '-XqAt',
    '-U',
    'postgres',
    '-d',
    'permissions61_employee_register',
    '-v',
    'ON_ERROR_STOP=1',
    '-c',
    query,
  ]);
  if (result.exitCode != 0) throw StateError('Synthetic fixture setup failed');
  return result.stdout.toString().trim();
}

void main() {
  for (final role in ['manager', 'viewer']) {
    test('real SDK employee preregistration and revoked access: $role', () async {
      final clients = <SupabaseClient>[];
      Future<SupabaseClient> signup(String label) async {
        final client = SupabaseClient(
          'http://127.0.0.1:58961',
          'local-anon',
          httpClient: _RegistrationRouter(),
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        clients.add(client);
        final email =
            'registration-sdk61-${DateTime.now().microsecondsSinceEpoch}-$label@example.test';
        const password = 'Local-employee61-fixture-only';
        final created = await http.post(
          Uri.parse('http://127.0.0.1:58960/signup'),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        );
        expect(created.statusCode, 200);
        await client.auth.signInWithPassword(email: email, password: password);
        return client;
      }

      try {
        final owner = await signup('owner'), actor = await signup(role);
        final cid = await _sql('select gen_random_uuid()::text');
        final uid = actor.auth.currentUser!.id,
            oid = owner.auth.currentUser!.id;
        expect(
          [cid, uid, oid].every((x) => RegExp(r'^[0-9a-f-]{36}$').hasMatch(x)),
          true,
        );
        await _sql(
          "insert into public.companies(id,name)values('$cid','Synthetic SDK registration');"
          "insert into public.company_members(company_id,user_id,role)values"
          "('$cid','$oid','owner'),('$cid','$uid','$role');"
          "update private.member_card_capabilities set enabled=true where card='employee_register';",
        );
        final permissions = MemberPermissionRepository.forTesting(owner);
        Future<void> grant(MemberCardAccess access) async {
          final before = await permissions.readCardGrants(uid);
          final cards = Map<String, MemberCardAccess>.from(before.cards);
          expect(cards.containsKey('employee_register'), true);
          cards['employee_register'] = access;
          await permissions.save(
            MemberPermissionRecord(
              userId: uid,
              displayName: 'Synthetic',
              role: role,
              permissions: const {},
              cardGrantSnapshot: before,
              cardGrants: cards,
            ),
          );
        }

        final repository = EmployeeInviteRepository.forTesting(actor);
        await expectLater(
          repository.loadRegisteredEmployees(),
          throwsA(isA<PostgrestException>()),
        );
        await grant(MemberCardAccess.read);
        expect(await repository.loadRegisteredEmployees(), isEmpty);
        expect(repository.registrationCanEdit, false);
        await expectLater(
          repository.registerEmployee(name: 'Rejected', phone: '09000000000'),
          throwsStateError,
        );
        await grant(MemberCardAccess.edit);
        final phone =
            '090${DateTime.now().microsecondsSinceEpoch.toString().substring(8).padLeft(8, '0')}';
        await repository.registerEmployee(name: 'SDK employee', phone: phone);
        final rows = await repository.loadRegisteredEmployees();
        expect(rows.single.name, 'SDK employee');
        expect(rows.single.invited, false);
        expect(rows.single.progress, EmployeeRegistrationProgress.notInvited);
        expect(repository.registrationCompanyId, cid);
        expect(repository.registrationIsAdministrator, false);
        await grant(MemberCardAccess.none);
        await expectLater(
          repository.loadRegisteredEmployees(),
          throwsA(isA<PostgrestException>()),
        );
        expect(repository.registrationCompanyId, isNull);
        expect(repository.registrationCanEdit, false);
        expect(
          await _sql(
            "select count(*) from public.workers where company_id='$cid'",
          ),
          '1',
        );
      } finally {
        for (final client in clients) {
          await client.dispose();
        }
      }
    }, skip: Platform.environment['SKO_EMPLOYEE61_REAL_AUTH'] != '1');
  }
}

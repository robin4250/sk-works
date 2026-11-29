import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/payroll/company_common_allowance_repository.dart';
import 'package:sk_works/features/people/member_permission_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/common_allowance_scoped_transport61.dart';
import 'package:sk_works/features/settings/company_allowance_identity_repository.dart';
import 'package:sk_works/features/settings/company_rate_settings_repository.dart';

class _CommonRouter extends http.BaseClient {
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
              port: auth ? 58950 : 58951,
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
    'permissions60_common_scoped61_1',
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
    test('real SDK common allowance scoped edit and original CAS: $role', () async {
      final clients = <SupabaseClient>[];
      Future<SupabaseClient> signup(String label) async {
        final client = SupabaseClient(
          'http://127.0.0.1:58951',
          'local-anon',
          httpClient: _CommonRouter(),
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        clients.add(client);
        final email =
            'common-sdk61-${DateTime.now().microsecondsSinceEpoch}-$label@example.test';
        const password = 'Local-employee61-fixture-only';
        final created = await http.post(
          Uri.parse('http://127.0.0.1:58950/signup'),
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
          "insert into public.companies(id,name,tax_rate,default_welfare_rate)values('$cid','Synthetic SDK common',0,0);"
          "insert into public.company_members(company_id,user_id,role)values"
          "('$cid','$oid','owner'),('$cid','$uid','$role');"
          "update private.member_card_capabilities set enabled=true where card='company_common_allowances';",
        );
        final permissions = MemberPermissionRepository.forTesting(owner);
        Future<void> grant(MemberCardAccess access) async {
          final before = await permissions.readCardGrants(uid);
          final cards = Map<String, MemberCardAccess>.from(before.cards);
          expect(cards.containsKey('company_common_allowances'), true);
          cards['company_common_allowances'] = access;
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

        final repository =
            SupabaseCompanyCommonAllowanceRepository.forScopedClient(
              actor,
              companyId: cid,
            );
        final ownerRates = CompanyRateSettingsRepository.forTesting(owner,scoped61:true);
        final beforeRates = await ownerRates.loadDefaults(cid);
        final zeroRates = await ownerRates.saveDefaults(expected:beforeRates,
          taxRate:0,welfareRate:0,overtimeHourRateYen:0,earlyHourRateYen:0,
          nightHourRateYen:0,holidayDayRateYen:0);
        expect(zeroRates.defaultsValues.values.every((value)=>value==0),true);
        expect(await _sql("select count(*) from public.company_rate_settings where company_id='$cid'"),'1');
        final transport = CommonAllowanceScopedTransport61(
          actor,
          companyId: cid,
        );
        final identity = SupabaseCompanyAllowanceIdentityRepository(
          invoke: transport.call,
        );
        // A viewer's legacy implicit read is preserved; explicit none still denies it.
        await grant(MemberCardAccess.none);
        await expectLater(
          repository.read(cid),
          throwsA(isA<PostgrestException>()),
        );
        await grant(MemberCardAccess.read);
        final readState = await repository.read(cid);
        expect(readState.canEdit, false);
        await expectLater(identity.read(cid), throwsStateError);
        await grant(MemberCardAccess.edit);
        final editable = await repository.read(cid);
        expect(editable.canEdit, true);
        final before = await identity.read(cid);
        final adopted = await identity.adopt(cid, before.slots);
        expect(adopted.adopted, true);
        final slot = CompanyAllowanceSlot(
          slot: 1,
          name: 'SDK allowance',
          unit: '日',
          amountYen: 0,
        );
        final saved = await identity.save(cid, adopted.version, slot);
        expect(saved.version, adopted.version + 1);
        expect(saved.slots.firstWhere((s) => s.slot == 1).amountYen, 0);
        await expectLater(
          identity.save(cid, adopted.version, slot),
          throwsA(
            isA<PostgrestException>().having(
              (e) => e.code,
              'CAS code',
              'PT409',
            ),
          ),
        );
        await grant(MemberCardAccess.read);
        await expectLater(
          identity.save(cid, saved.version, slot),
          throwsA(isA<PostgrestException>()),
        );
        await grant(MemberCardAccess.none);
        await expectLater(
          repository.read(cid),
          throwsA(isA<PostgrestException>()),
        );
      } finally {
        for (final client in clients) {
          await client.dispose();
        }
      }
    }, skip: Platform.environment['SKO_COMMON61_REAL_AUTH'] != '1');
  }
}

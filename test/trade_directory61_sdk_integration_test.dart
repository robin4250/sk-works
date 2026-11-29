import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/companies/trade_company_repository.dart';
import 'package:sk_works/features/people/member_permission_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _TradeRouter extends http.BaseClient {
  final _inner = http.Client();
  bool loseNextWrite = false;
  int writes = 0;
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
              port: auth ? 58980 : 58981,
              path: request.url.path.substring(prefix.length),
              query: request.url.hasQuery ? request.url.query : null,
            ),
          )
          ..headers.addAll(request.headers)
          ..bodyBytes = bytes;
    final response = await _inner.send(copy);
    if (request.url.path.endsWith('/write_trade_company_directory61')) {
      writes++;
      if (loseNextWrite) {
        loseNextWrite = false;
        await response.stream.drain<void>();
        throw http.ClientException('Synthetic lost reply after real commit');
      }
    }
    return response;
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
    'permissions61_trade_companies_1',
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
    test('real SDK typed trade directory CAS and lost reply: $role', () async {
      final clients = <SupabaseClient>[];
      final routers = <SupabaseClient, _TradeRouter>{};
      Future<SupabaseClient> signup(String label) async {
        final router = _TradeRouter();
        final client = SupabaseClient(
          'http://127.0.0.1:58981',
          'local-anon',
          httpClient: router,
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        clients.add(client);
        routers[client] = router;
        final email =
            'registration-sdk61-${DateTime.now().microsecondsSinceEpoch}-$label@example.test';
        const password = 'Local-employee61-fixture-only';
        final created = await http.post(
          Uri.parse('http://127.0.0.1:58980/signup'),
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
          "update private.member_card_capabilities set enabled=true where card='trade_companies';",
        );
        final permissions = MemberPermissionRepository.forTesting(owner);
        Future<void> grant(MemberCardAccess access) async {
          final before = await permissions.readCardGrants(uid);
          final cards = Map<String, MemberCardAccess>.from(before.cards);
          expect(cards.containsKey('trade_companies'), true);
          cards['trade_companies'] = access;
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

        final repository = TradeCompanyRepository.forTesting(
          actor,
          companyId: cid,
        );
        await grant(MemberCardAccess.none);
        await expectLater(repository.loadAll(), throwsStateError);
        await grant(MemberCardAccess.read);
        expect(await repository.loadAll(), isEmpty);
        expect(repository.cardCanEdit, false);
        await expectLater(
          repository.saveCompany(name: 'Rejected', tradeRole: 'customer'),
          throwsStateError,
        );
        await grant(MemberCardAccess.edit);
        await repository.loadAll();
        final id = await repository.saveCompany(
          name: 'SDK trade company',
          tradeRole: 'both',
        );
        expect(id, isNotEmpty);
        expect(repository.cardCanAdminister, false);
        await repository.saveContract(
          tradeCompanyId: id,
          contractMethod: 'daily',
          dailyRateYen: 24000,
          monthlyRateYen: 0,
          squareMeterUnitPriceYen: 0,
          squareMeterQuantity: 0,
          contractAmountYen: 0,
        );
        final loaded = await repository.loadAll();
        expect(loaded.single.dailyRateYen, 24000);
        final ownerRepository = TradeCompanyRepository.forTesting(
          owner,
          companyId: cid,
        );
        await ownerRepository.loadAll();
        await ownerRepository.saveCompany(
          id: id,
          name: 'Concurrent owner change',
          tradeRole: 'both',
        );
        await expectLater(
          repository.saveCompany(
            id: id,
            name: 'Stale overwrite',
            tradeRole: 'both',
          ),
          throwsStateError,
        );
        await repository.loadAll();
        routers[actor]!.loseNextWrite = true;
        await expectLater(
          repository.saveCompany(
            id: id,
            name: 'Committed reply lost',
            tradeRole: 'both',
          ),
          throwsStateError,
        );
        final beforeCount = routers[actor]!.writes;
        await expectLater(
          repository.saveCompany(
            id: id,
            name: 'No duplicate retry',
            tradeRole: 'both',
          ),
          throwsStateError,
        );
        expect(routers[actor]!.writes, beforeCount);
        expect(
          (await repository.loadAll()).single.name,
          'Committed reply lost',
        );
        await grant(MemberCardAccess.none);
        await expectLater(repository.loadAll(), throwsStateError);
        expect(repository.cardCanEdit, false);
      } finally {
        for (final client in clients) {
          await client.dispose();
        }
      }
    }, skip: Platform.environment['SKO_TRADE61_REAL_AUTH'] != '1');
  }
}

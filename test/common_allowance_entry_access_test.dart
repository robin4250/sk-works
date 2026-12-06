import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'package:sk_works/features/payroll/common_allowance_override_repository.dart';
import 'common_allowance_override_test.dart' show cid, wid;

Map<String, dynamic> session(String sid) {
  String part(Object x) =>
      base64Url.encode(utf8.encode(jsonEncode(x))).replaceAll('=', '');
  return {
    'access_token':
        '${part({'alg': 'HS256'})}.${part({'sub': '00000000-0000-0000-0000-000000000010', 'role': 'authenticated', 'session_id': sid, 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.synthetic',
    'refresh_token': 'synthetic-$sid',
    'expires_in': 3600,
    'token_type': 'bearer',
    'user': {
      'id': '00000000-0000-0000-0000-000000000010',
      'aud': 'authenticated',
      'created_at': '2020-01-01T00:00:00Z',
      'app_metadata': {},
      'user_metadata': {},
    },
  };
}

void main() {
  late SupabaseClient client;
  late CommonAllowanceEntryAccess entry;
  late SupabaseCommonAllowanceOverrideRepository repo;
  final calls = <http.Request>[];
  Map<String, dynamic>? response;
  Completer<void>? hold;
  bool denyWorkspace = false, timeoutSave = false;
  setUp(() async {
    calls.clear();
    response = null;
    hold = null;
    denyWorkspace = false;
    timeoutSave = false;
    client = SupabaseClient(
      'https://allowance-fixture.invalid',
      'public-fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        if (hold != null) { await hold!.future; }
        final name = r.url.path.split('/').last;
        if (name == 'individual_common_allowance_workspace' && denyWorkspace) {
          return http.Response(
            jsonEncode({'code': '42501', 'message': 'revoked'}),
            403,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }
        if (name == 'save_individual_common_allowance' && timeoutSave) {
          throw TimeoutException('Synthetic lost response');
        }
        Object? raw;
        if (name == 'individual_common_allowance_entry_company') {
          raw = {
            'protocol': 'sko-individual-common-entry-v1',
            'company_id': cid,
          };
        } else if (name == 'open_individual_common_allowance_access')
          { raw =
              response ??
              {
                'protocol': 'sko-individual-common-entry-v1',
                'ok': true,
                'company_id': cid,
                'grant': 'a' * 64,
                'expires_at': DateTime.now()
                    .add(const Duration(minutes: 15))
                    .toUtc()
                    .toIso8601String(),
              }; }
        else if (name == 'close_individual_common_allowance_access')
          { raw = null; }
        else if (name == 'individual_common_allowance_workspace')
          { raw = jsonDecode(
            File(
              'test/fixtures/common_allowance_override/workspace.json',
            ).readAsStringSync(),
          ); }
        else
          { throw StateError('Unexpected request'); }
        return http.Response(
          jsonEncode(raw),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.setInitialSession(
      jsonEncode(session('00000000-0000-0000-0000-000000000099')),
    );
    entry = CommonAllowanceEntryAccess(client, cid);
    repo = SupabaseCommonAllowanceOverrideRepository(
      client,
      entryAccess: entry,
    );
    await entry.prepare();
  });
  tearDown(() async {
    await entry.close();
    await Future<void>.delayed(Duration.zero);
    await client.dispose();
    entry.dispose();
  });
  test(
    'normal Auth session cannot query workspace without secondary server proof',
    () async {
      await expectLater(repo.load(cid, wid, '2021-06-01'), throwsStateError);
      expect(calls, isEmpty);
    },
  );
  test(
    'unlock sends password once then business RPC sends only opaque grant',
    () async {
      expect(await entry.unlock('synthetic-secondary'), true);
      final w = await repo.load(cid, wid, '2021-06-01');
      expect(w.workerId, wid);
      expect(calls, hasLength(2));
      final first = jsonDecode(calls.first.body),
          second = jsonDecode(calls.last.body);
      expect(first['p_password'], 'synthetic-secondary');
      expect(second['p_access'], 'a' * 64);
      expect(second.containsKey('p_password'), false);
      expect(calls.last.headers['authorization'], contains('Bearer '));
    },
  );
  test('wrong password returns false and no opaque proof is adopted', () async {
    response = {
      'protocol': 'sko-individual-common-entry-v1',
      'ok': false,
      'error': 'invalid_password',
    };
    expect(await entry.unlock('wrong'), false);
    expect(entry.isOpen, false);
    await expectLater(repo.load(cid, wid, '2021-06-01'), throwsStateError);
    expect(calls, hasLength(1));
  });
  test('malformed or other company grant remains closed', () async {
    response = {
      'protocol': 'sko-individual-common-entry-v1',
      'ok': true,
      'company_id': wid,
      'grant': 'a' * 64,
      'expires_at': DateTime.now()
          .add(const Duration(minutes: 15))
          .toIso8601String(),
    };
    await expectLater(entry.unlock('synthetic'), throwsStateError);
    expect(entry.isOpen, false);
  });
  test('late unlock after session switch is discarded', () async {
    hold = Completer();
    final attempt = entry.unlock('synthetic');
    final rejected = expectLater(attempt, throwsStateError);
    await Future<void>.delayed(Duration.zero);
    await client.auth.setInitialSession(
      jsonEncode(session('00000000-0000-0000-0000-000000000098')),
    );
    hold!.complete();
    await rejected;
    expect(entry.isOpen, false);
  });
  test(
    'entry closure notifies open repository and prevents all later network access',
    () async {
      await entry.unlock('synthetic');
      final changes = <String?>[];
      final sub = repo.sessionChanges.listen(changes.add);
      await Future<void>.delayed(Duration.zero);
      entry.invalidate();
      await Future<void>.delayed(Duration.zero);
      expect(changes.last, isNull);
      expect(repo.sessionIdentity, null);
      final n = calls.length;
      await expectLater(repo.load(cid, wid, '2021-06-01'), throwsStateError);
      expect(calls.length, n);
      await sub.cancel();
    },
  );
  test(
    'server denial closes the secondary grant and exposes no stale workspace',
    () async {
      await entry.unlock('synthetic');
      denyWorkspace = true;
      await expectLater(
        repo.load(cid, wid, '2021-06-01'),
        throwsA(isA<PostgrestException>()),
      );
      expect(entry.isOpen, false);
      expect(repo.sessionIdentity, null);
    },
  );
  test(
    'unknown HTTP save is attempted once without fallback or automatic retry',
    () async {
      await entry.unlock('synthetic');
      final w = await repo.load(cid, wid, '2021-06-01');
      final c = CommonAllowanceOverrideCommand(
        workspace: w,
        source: w.sources.last,
        mode: 'override',
        rateYen: 0,
        legacySlot: 1,
      );
      timeoutSave = true;
      await expectLater(repo.save(c), throwsA(anything));
      expect(
        calls.where(
          (r) => r.url.path.endsWith('/save_individual_common_allowance'),
        ),
        hasLength(1),
      );
      expect(calls.any((r) => r.url.path.contains('/auth/v1/user')), false);
    },
  );
  test(
    'nonmember entry resolves only minimal company context without a financial workspace read',
    () async {
      final professional = CommonAllowanceEntryAccess(client, null);
      await professional.prepare();
      expect(professional.companyId, cid);
      expect(calls, hasLength(1));
      expect(
        calls.single.url.path,
        endsWith('/individual_common_allowance_entry_company'),
      );
      expect(
        calls.any((r) => r.url.path.endsWith('/payroll_workspace')),
        false,
      );
      expect(await professional.unlock('synthetic'), true);
      await professional.close();
      professional.dispose();
    },
  );
  test(
    'late company context after A-B-A session events is discarded',
    () async {
      final professional = CommonAllowanceEntryAccess(client, null);
      hold = Completer();
      final attempt = professional.prepare();
      final rejected = expectLater(attempt, throwsStateError);
      await Future<void>.delayed(Duration.zero);
      await client.auth.setInitialSession(
        jsonEncode(session('00000000-0000-0000-0000-000000000098')),
      );
      await client.auth.setInitialSession(
        jsonEncode(session('00000000-0000-0000-0000-000000000099')),
      );
      hold!.complete();
      await rejected;
      expect(professional.isOpen, false);
      await professional.close();
      professional.dispose();
    },
  );
}

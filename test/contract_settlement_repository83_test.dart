import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'package:sk_works/features/payroll/contract_settlement_page.dart';

class _Entry extends CommonAllowanceEntryAccess {
  _Entry(SupabaseClient c) : super(c, 'company');
  bool open = true;
  @override
  bool get isOpen => open;
  @override
  String get access => 'fixture-proof';
}

class _Wire {
  _Wire() {
    client = SupabaseClient(
      'https://settlement83.fixture.invalid',
      'fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        if (r.url.path.contains('/auth/')) {
          return http.Response('{}', 200, request: r);
        }
        if (pending != null) return pending!.future;
        if (fail) {
          fail = false;
          return http.Response(
            '{}',
            500,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }
        return response(r);
      }),
    );
    entry = _Entry(client);
  }
  late final SupabaseClient client;
  late final _Entry entry;
  final calls = <http.Request>[];
  Completer<http.Response>? pending;
  bool fail = false, wrongWorker = false;
  Future<void> start([String actor = 'actor']) async {
    String part(Object o) =>
        base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token':
            '${part({'alg': 'HS256'})}.${part({'sub': actor, 'exp': 4102444800})}.fixture',
        'refresh_token': 'fixture',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': actor,
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
          'app_metadata': {},
          'user_metadata': {},
        },
      }),
    );
  }

  http.Response response(http.Request r) {
    final args = jsonDecode(r.body) as Map;
    return http.Response(
      jsonEncode({
        'version': 1,
        'entry_version': 83,
        'company_id': args['p_company_id'],
        'partner_id': args['p_partner_id'],
        'month': args['p_month'],
        'actor_id': client.auth.currentUser!.id,
        'worker_id': wrongWorker ? null : args['p_worker_id'],
        'rules': args['p_rules'] ?? [],
        'custom_options': [],
        'workers': [],
        'target_locked': false,
        'write_revision': args['p_rules'] == null ? 0 : 1,
        'can_edit': true,
      }),
      200,
      headers: {'content-type': 'application/json'},
      request: r,
    );
  }

  ContractSettlementRepository repo([String partner = 'partner']) =>
      ContractSettlementRepository(
        client,
        entry,
        'company',
        partner,
        null,
        selectableTargets: true,
      );
}

void main() {
  test(
    'combined initial workspace, fresh month reads and authoritative save receipt use pinned proof',
    () async {
      final w = _Wire();
      await w.start();
      final r = w.repo();
      await r.request(DateTime(2026, 12));
      expect(w.calls.length, 1);
      expect(
        w.calls.single.url.path.endsWith('contract_settlement_workspace83'),
        isTrue,
      );
      r.selectWorker('worker');
      await r.request(DateTime(2027, 1));
      await r.request(
        DateTime(2027, 1),
        rules: [
          {'name': '費用', 'reason': '契約', 'source': 'fixed', 'amount_yen': 1},
        ],
        revision: 0,
      );
      expect(w.calls.length, 3);
      expect(
        w.calls.last.url.path.endsWith('contract_settlement_save83'),
        isTrue,
      );
      expect(jsonDecode(w.calls.last.body)['p_worker_id'], 'worker');
      expect(jsonDecode(w.calls.last.body)['p_access'], 'fixture-proof');
      expect(
        w.calls.last.headers['Authorization'],
        'Bearer ${w.client.auth.currentSession!.accessToken}',
      );
      await w.client.dispose();
    },
  );
  test(
    'failed request is not cached and explicit retry issues one fresh request',
    () async {
      final w = _Wire();
      await w.start();
      final r = w.repo();
      w.fail = true;
      await expectLater(r.request(DateTime(2026, 12)), throwsA(anything));
      await r.request(DateTime(2026, 12));
      expect(w.calls.length, 2);
      await w.client.dispose();
    },
  );
  test(
    'selected target cannot silently become no-worker in save receipt',
    () async {
      final w = _Wire();
      await w.start();
      final r = w.repo();
      r.selectWorker('worker');
      w.wrongWorker = true;
      await expectLater(
        r.request(DateTime(2026, 12), rules: [], revision: 0),
        throwsStateError,
      );
      expect(w.calls.length, 1);
      await w.client.dispose();
    },
  );
  test(
    'login change rejects old response and blocks further old-scope reads',
    () async {
      final w = _Wire();
      await w.start();
      final r = w.repo();
      w.pending = Completer();
      final pending = r.request(DateTime(2026, 12));
      final rejection = expectLater(pending, throwsStateError);
      await Future<void>.delayed(Duration.zero);
      final request = w.calls.single;
      await w.start('other-actor');
      w.pending!.complete(w.response(request));
      await rejection;
      final n = w.calls.length;
      await expectLater(r.request(DateTime(2026, 12)), throwsStateError);
      expect(w.calls.length, n);
      await w.client.dispose();
    },
  );
  test(
    'revoked proof rejects an outstanding response and denies new partner reads',
    () async {
      final w = _Wire();
      await w.start();
      final r = w.repo();
      w.pending = Completer();
      final pending = r.request(DateTime(2026, 12));
      final rejection = expectLater(pending, throwsStateError);
      await Future<void>.delayed(Duration.zero);
      w.entry.open = false;
      w.pending!.complete(w.response(w.calls.single));
      await rejection;
      await expectLater(
        w.repo('other-partner').request(DateTime(2026, 12)),
        throwsStateError,
      );
      expect(w.calls.length, 1);
      await w.client.dispose();
    },
  );
}

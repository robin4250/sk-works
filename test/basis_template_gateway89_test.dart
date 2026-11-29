// MockHTTP SDK-boundary proof only; not a real GoTrue/server authorization test.
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_gateway88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_template_contract89.dart';
import 'common_allowance_entry_access_test.dart' as auth show session;
import 'basis_template_contract89_test.dart' as f;

void main() {
  late SupabaseClient client;
  late CommonAllowanceEntryAccess entry;
  late SupabaseBasisCompanyGateway88 gateway;
  const actor = '00000000-0000-0000-0000-000000000010';
  final calls = <Map<String, dynamic>>[];
  bool wrongAck = false, changedMoney = false;
  Map<String, dynamic> scope(Map<String, dynamic> value) =>
      value..['actor_id'] = actor;
  setUp(() async {
    calls.clear();
    wrongAck = false;
    changedMoney = false;
    client = SupabaseClient(
      'https://template89-fixture.invalid',
      'synthetic-publishable',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        final name = r.url.path.split('/').last;
        final decoded = r.body.isEmpty ? null : jsonDecode(r.body);
        final p = decoded is Map
            ? Map<String, dynamic>.from(decoded)
            : <String, dynamic>{};
        calls.add({
          'name': name,
          'params': p,
          'authorization':
              r.headers['Authorization'] ?? r.headers['authorization'],
        });
        Object? raw;
        if (name == 'open_individual_common_allowance_access') {
          raw = {
            'protocol': 'sko-individual-common-entry-v1',
            'ok': true,
            'company_id': f.cid89,
            'grant': 'a' * 64,
            'expires_at': DateTime.now()
                .add(const Duration(minutes: 15))
                .toUtc()
                .toIso8601String(),
          };
        } else if (name == 'close_individual_common_allowance_access') {
          raw = null;
        } else if (name == 'payroll_basis_template_workspace89') {
          raw = scope(f.clone89(f.workspace89()));
        } else if (name == 'save_payroll_basis_template89') {
          final w = scope(f.clone89(f.workspace89()));
          final policy = p['p_value'] as Map;
          w['policy'] = {
            'configured': true,
            'starts_on': '2026-10-01',
            'revision': 1,
            'enabled': wrongAck ? !policy['enabled'] : policy['enabled'],
            'catalog_ids': policy['catalog_ids'],
            'excluded_worker_ids': policy['excluded_worker_ids'],
          };
          w['source_token'] = '3' * 32;
          raw = {
            ...scope(f.identity89()),
            'month': '2026-10-01',
            'operation_id': p['p_operation_id'],
            'workspace': w,
            'existing_workers_changed': 0,
            'payroll_created': 0,
          };
        } else if (name == 'preview_payroll_basis_template89') {
          raw = scope(f.clone89(f.preview89()));
        } else if (name == 'apply_payroll_basis_template89') {
          raw = scope(f.clone89(f.apply89()))
            ..['operation_id'] = p['p_operation_id']
            ..['existing_amounts_changed'] = changedMoney ? 1 : 0;
        } else {
          throw StateError('Unexpected mock RPC');
        }
        return http.Response(
          jsonEncode(raw),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.setInitialSession(jsonEncode(auth.session(f.sid89)));
    entry = CommonAllowanceEntryAccess(client, f.cid89);
    await entry.prepare();
    expect(await entry.unlock('synthetic-secondary'), true);
    gateway = SupabaseBasisCompanyGateway88(client, entry);
  });
  tearDown(() async {
    await entry.close();
    await client.dispose();
  });
  test(
    'template save binds the original company proof, JWT, source CAS and operation UUID',
    () async {
      final w = await gateway.loadTemplate('2026-10-01');
      expect(gateway.currentForTemplate(w), true);
      await gateway.saveTemplate(
        w,
        enabled: true,
        catalogIds: [f.catalog89],
        excludedWorkerIds: [],
      );
      final request = calls.singleWhere(
        (v) => v['name'] == 'save_payroll_basis_template89',
      );
      final p = request['params'];
      expect(p['p_company_id'], f.cid89);
      expect(p['p_month'], '2026-10-01');
      expect(p['p_expected_source'], w.sourceToken);
      expect(p['p_access'], 'a' * 64);
      expect(
        request['authorization'],
        'Bearer ${client.auth.currentSession!.accessToken}',
      );
      expect(p.containsKey('p_password'), false);
      expect(
        p['p_operation_id'],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    },
  );
  test(
    'same user with a new session cannot save a workspace bound to the old SID',
    () async {
      final w = await gateway.loadTemplate('2026-10-01');
      final count = calls.length;
      await client.auth.setInitialSession(
        jsonEncode(auth.session('77777777-7777-4777-8777-777777777777')),
      );
      expect(gateway.currentForTemplate(w), false);
      await expectLater(
        gateway.saveTemplate(
          w,
          enabled: true,
          catalogIds: [f.catalog89],
          excludedWorkerIds: [],
        ),
        throwsStateError,
      );
      expect(calls.length, count);
    },
  );
  test(
    'forged unbound workspaces and a missing company proof send no template write',
    () async {
      final raw = scope(f.clone89(f.workspace89()));
      final forged = TemplateWorkspace89.fromJson(
        raw,
        companyId: f.cid89,
        actorId: actor,
        sessionId: f.sid89,
        month: '2026-10-01',
      );
      final count = calls.length;
      expect(gateway.currentForTemplate(forged), false);
      await expectLater(
        gateway.saveTemplate(
          forged,
          enabled: true,
          catalogIds: [f.catalog89],
          excludedWorkerIds: [],
        ),
        throwsStateError,
      );
      expect(calls.length, count);
      await entry.close();
      final closed = calls.length;
      await expectLater(gateway.loadTemplate('2026-10-01'), throwsStateError);
      expect(calls.length, closed);
    },
  );
  test('a save acknowledgement for a different policy is rejected', () async {
    final w = await gateway.loadTemplate('2026-10-01');
    wrongAck = true;
    await expectLater(
      gateway.saveTemplate(
        w,
        enabled: true,
        catalogIds: [f.catalog89],
        excludedWorkerIds: [],
      ),
      throwsFormatException,
    );
  });
  test(
    'apply uses the bound preview months/workers/source and rejects changed-money receipts',
    () async {
      final preview = await gateway.previewTemplate(
        ['2026-10-01', '2026-11-01'],
        [f.worker89],
      );
      await gateway.applyTemplate(preview);
      final request = calls.last['params'];
      expect(request['p_expected_source'], preview.sourceToken);
      expect(request['p_months'], preview.months);
      expect(request['p_worker_ids'], preview.workerIds);
      expect(request['p_access'], 'a' * 64);
      changedMoney = true;
      await expectLater(gateway.applyTemplate(preview), throwsFormatException);
    },
  );
}

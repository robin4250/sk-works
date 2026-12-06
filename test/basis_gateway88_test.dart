// SDK boundary tests with MockHTTP only. This is not real-GoTrue evidence.
import 'dart:async';
import 'dart:convert';
import 'basis_adoption_top_contract88_test.dart' as adoption_fixture;
import 'package:sk_works/features/payroll/basis_earnings88/basis_adoption_contract88.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_gateway88.dart';
import 'common_allowance_entry_access_test.dart' as auth_fixture show session;
import 'basis_company88_test.dart' as company_fixture show wire, receiptWire;
import 'basis_worker88_test.dart'
    as worker_fixture
    show workerWire88, cid88, wid88, itemWire88;

void main() {
  late SupabaseClient client;
  late CommonAllowanceEntryAccess entry;
  late SupabaseBasisCompanyGateway88 gateway;
  const sid = '33333333-3333-3333-3333-333333333333',
      aid = '00000000-0000-0000-0000-000000000010';
  final calls = <http.Request>[];
  Map<String, dynamic>? last;
  bool badActor = false, badPostFinancial = false, foreignPeople = false;
  Completer<void>? hold;
  Map<String, dynamic> adoptionWire() {
    final p = adoption_fixture.preview();
    p['company_id'] = worker_fixture.cid88;
    p['actor_id'] = aid;
    p['session_id'] = sid;
    for (final r in (p['reviews'] as List).single['rows'] as List) {
      r['origin']['company_id'] = worker_fixture.cid88;
    }
    return p;
  }

  setUp(() async {
    calls.clear();
    last = null;
    badActor = false;
    badPostFinancial = false;
    foreignPeople = false;
    hold = null;
    client = SupabaseClient(
      'https://basis-fixture.invalid',
      'synthetic-publishable',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        final name = r.url.path.split('/').last;
        final input = jsonDecode(r.body) as Map<String, dynamic>;
        Object? raw;
        if (name == 'open_individual_common_allowance_access') {
          raw = {
            'protocol': 'sko-individual-common-entry-v1',
            'ok': true,
            'company_id': worker_fixture.cid88,
            'grant': 'a' * 64,
            'expires_at': DateTime.now()
                .add(const Duration(minutes: 15))
                .toUtc()
                .toIso8601String(),
          };
        } else if (name == 'close_individual_common_allowance_access') {
          raw = null;
        } else if (name == 'payroll_basis_catalog_workspace88') {
          if (hold != null) await hold!.future;
          raw = company_fixture.wire()
            ..['actor_id'] = badActor
                ? '88888888-8888-8888-8888-888888888888'
                : aid
            ..['can_edit_company'] = true;
        } else if (name == 'save_payroll_basis_catalog88') {
          last = input;
          final w = company_fixture.wire()
            ..['actor_id'] = aid
            ..['can_edit_company'] = true;
          raw = company_fixture.receiptWire(w, input['p_operation_id']);
        } else if (name == 'payroll_basis_worker_workspace88') {
          raw = worker_fixture.workerWire88()
            ..['actor_id'] = aid
            ..['items'] = [
              worker_fixture.itemWire88(
                '55555555-5555-5555-5555-555555555555',
                'basic_pay',
              ),
              worker_fixture.itemWire88(
                '66666666-6666-6666-6666-666666666666',
                'separate_allowance',
              ),
            ];
        } else if (name == 'individual_payroll_settings_workspace') {
          raw = {
            'contract_version': 2,
            'company_id': foreignPeople
                ? '99999999-9999-9999-9999-999999999999'
                : worker_fixture.cid88,
            'permissions': {'view': true, 'edit': true, 'admin': true},
            'workers': [
              {'id': worker_fixture.wid88, 'name': 'Fixture employee'},
            ],
          };
        } else if (name == 'preview_payroll_basis_adoption88') {
          raw = adoptionWire();
        } else if (name == 'adopt_payroll_basis_items88') {
          final post = adoptionWire()
            ..['can_adopt'] = false
            ..['source_token'] = 'b' * 32
            ..['blocking_reasons'] = ['already_applied'];
          post['reviews'][0]['can_adopt'] = false;
          post['reviews'][0]['blocking_reasons'] = ['already_applied'];
          if (badPostFinancial) {
            post['reviews'][0]['financial_comparisons'][0]['after']['components']['health_insurance'] =
                99;
          }
          raw = {
            'contract_version': 1,
            'company_id': worker_fixture.cid88,
            'actor_id': aid,
            'session_id': sid,
            'operation_id': input['p_operation_id'],
            'months': ['2026-10-01'],
            'source_token': 'b' * 32,
            'applied': true,
            'classified_origins': 1,
            'catalog_created': 0,
            'classification_months': ['2026-10-01'],
            'recalculation': {
              for (final k in [
                'recalculated',
                'protected',
                'manual',
                'blocked',
                'future_not_generated',
              ])
                k: 0,
              'months': [],
              'generated_payroll_count': 0,
              'generated_attendance_count': 0,
            },
            'postcheck': post,
          };
        } else {
          throw StateError('Unexpected mock RPC: $name');
        }
        return http.Response(
          jsonEncode(raw),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.setInitialSession(jsonEncode(auth_fixture.session(sid)));
    entry = CommonAllowanceEntryAccess(client, worker_fixture.cid88);
    await entry.prepare();
    expect(await entry.unlock('synthetic-only-password'), true);
    gateway = SupabaseBasisCompanyGateway88(client, entry);
  });
  tearDown(() async {
    await entry.close();
    await client.dispose();
  });
  test(
    'normal company request binds secondary proof, actor, SID, month, CAS and operation UUID',
    () async {
      final v = await gateway.load('2026-10-01');
      expect(gateway.currentFor(v), true);
      await gateway.save(v, {
        'operation': 'catalog_upsert',
        'item': {'id': null, 'name': 'Skill', 'unit': 'day', 'active': true},
      });
      expect(last!['p_company_id'], worker_fixture.cid88);
      expect(last!['p_month'], '2026-10-01');
      expect(last!['p_expected_source'], v.sourceToken);
      expect(last!['p_access'], 'a' * 64);
      expect(last!.containsKey('p_password'), false);
      expect(
        last!['p_operation_id'],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    },
  );
  test('wrong actor response rejected without returning a workspace', () async {
    badActor = true;
    await expectLater(gateway.load('2026-10-01'), throwsFormatException);
  });
  test(
    'same UID new SID invalidates old saved workspace without sending a write',
    () async {
      final v = await gateway.load('2026-10-01');
      await client.auth.setInitialSession(
        jsonEncode(
          auth_fixture.session('77777777-7777-7777-7777-777777777777'),
        ),
      );
      expect(gateway.currentFor(v), false);
      final before = calls
          .where((r) => r.url.path.endsWith('save_payroll_basis_catalog88'))
          .length;
      await expectLater(
        gateway.save(v, {'operation': 'conversion_save'}),
        throwsStateError,
      );
      expect(
        calls
            .where((r) => r.url.path.endsWith('save_payroll_basis_catalog88'))
            .length,
        before,
      );
    },
  );
  test(
    'suspended proof denies write even if JWT identity remains unchanged',
    () async {
      final v = await gateway.load('2026-10-01');
      entry.suspendForBackground();
      expect(gateway.currentFor(v), false);
      await expectLater(
        gateway.save(v, {'operation': 'conversion_save'}),
        throwsStateError,
      );
    },
  );
  test(
    'late read after proof invalidation does not restore editable workspace',
    () async {
      hold = Completer<void>();
      final pending = gateway.load('2026-10-01');
      await Future<void>.delayed(Duration.zero);
      entry.invalidate();
      hold!.complete();
      await expectLater(pending, throwsStateError);
    },
  );
  test(
    'worker SDK load keeps exact scoped origin and every canonical item',
    () async {
      final v = await gateway.loadWorker(worker_fixture.wid88, '2026-10-01');
      expect(gateway.currentForWorker(v), true);
      expect(v.items.length, 2);
      expect(v.items.map((i) => i.group), ['basic_pay', 'separate_allowance']);
    },
  );
  test(
    'applied adoption accepts can_adopt false only with complete independent postcheck',
    () async {
      final preview = await gateway.previewAdoption(
        ['2026-10-01'],
        [
          BasisAdoptionOrigin88(
            workerId: adoption_fixture.wid,
            itemId: adoption_fixture.itemId,
            catalogId: adoption_fixture.cat,
          ),
        ],
      );
      expect(preview.canAdopt, true);
      await gateway.adopt(preview);
      expect(
        calls
            .where((r) => r.url.path.endsWith('adopt_payroll_basis_items88'))
            .length,
        1,
      );
    },
  );
  test(
    'applied header cannot hide a changed insurance component in the postcheck',
    () async {
      final preview = await gateway.previewAdoption(
        ['2026-10-01'],
        [
          BasisAdoptionOrigin88(
            workerId: adoption_fixture.wid,
            itemId: adoption_fixture.itemId,
            catalogId: adoption_fixture.cat,
          ),
        ],
      );
      badPostFinancial = true;
      await expectLater(gateway.adopt(preview), throwsFormatException);
      expect(
        calls
            .where((r) => r.url.path.endsWith('adopt_payroll_basis_items88'))
            .length,
        1,
      );
    },
  );
  test(
    'existing authorized employee list is reused with strict company and same proof binding',
    () async {
      final people = await gateway.loadPeople('2026-10-01');
      expect(people.people.length, 1);
      expect(gateway.currentForPeople(people), true);
      final request = calls.singleWhere(
        (r) => r.url.path.endsWith('individual_payroll_settings_workspace'),
      );
      expect(jsonDecode(request.body), isEmpty);
      foreignPeople = true;
      await expectLater(
        gateway.loadPeople('2026-10-01'),
        throwsFormatException,
      );
    },
  );
}

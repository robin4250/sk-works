import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_template_contract89.dart';

const cid89 = '11111111-1111-4111-8111-111111111111';
const uid89 = '22222222-2222-4222-8222-222222222222';
const sid89 = '33333333-3333-4333-8333-333333333333';
const catalog89 = '44444444-4444-4444-8444-444444444444';
const worker89 = '55555555-5555-4555-8555-555555555555';
const op89 = '66666666-6666-4666-8666-666666666666';
Map<String, dynamic> clone89(Map<String, dynamic> v) =>
    jsonDecode(jsonEncode(v)) as Map<String, dynamic>;
Map<String, dynamic> identity89() => {
  'contract_version': 1,
  'company_id': cid89,
  'actor_id': uid89,
  'session_id': sid89,
};
Map<String, dynamic> workspace89() => {
  ...identity89(),
  'company_name': '合成会社',
  'month': '2026-10-01',
  'source_token': '00000000000000000000000000000000',
  'can_edit': true,
  'policy': <String, dynamic>{
    'configured': false,
    'starts_on': null,
    'revision': 0,
    'enabled': false,
    'catalog_ids': <dynamic>[],
    'excluded_worker_ids': <dynamic>[],
  },
  'catalog': <dynamic>[
    <String, dynamic>{
      'id': catalog89,
      'name': '合成日額',
      'unit': 'day',
      'active': true,
    },
  ],
  'workers': <dynamic>[
    <String, dynamic>{
      'id': worker89,
      'name': '合成社員',
      'eligible': true,
      'exclusion_reason': null,
      'pay_type': null,
      'excluded_by_policy': false,
      'required_count': 0,
      'existing_count': 0,
      'missing_count': 0,
    },
  ],
};
TemplateWorkspace89 readWorkspace89(Map<String, dynamic> m) =>
    TemplateWorkspace89.fromJson(
      m,
      companyId: cid89,
      actorId: uid89,
      sessionId: sid89,
      month: '2026-10-01',
    );
Map<String, dynamic> preview89() => {
  ...identity89(),
  'company_name': '合成会社',
  'months': <dynamic>['2026-10-01', '2026-11-01'],
  'worker_ids': <dynamic>[worker89],
  'source_token': '11111111111111111111111111111111',
  'can_apply': true,
  'rows': <dynamic>[
    for (final m in ['2026-10-01', '2026-11-01'])
      <String, dynamic>{
        'month': m,
        'worker_id': worker89,
        'worker_name': '合成社員',
        'eligible': true,
        'exclusion_reason': null,
        'existing_count': 0,
        'missing_count': 1,
        'missing_items': <dynamic>[
          {'catalog_id': catalog89, 'name': '合成日額', 'unit': 'day'},
        ],
        'blocked_reasons': <dynamic>[],
      },
  ],
  'summary': <String, dynamic>{
    'eligible_workers': 1,
    'excluded_workers': 0,
    'missing_origins': 1,
    'missing_origin_months': 2,
    'protected_months': 0,
  },
  'blocking_reasons': <dynamic>[],
  'will_create_payroll': false,
  'will_change_existing_amounts': false,
  'writes_performed': false,
};
TemplatePreview89 readPreview89(Map<String, dynamic> m) =>
    TemplatePreview89.fromJson(
      m,
      companyId: cid89,
      actorId: uid89,
      sessionId: sid89,
      expectedMonths: ['2026-10-01', '2026-11-01'],
      expectedWorkerIds: [worker89],
    );
Map<String, dynamic> apply89() => {
  ...identity89(),
  'months': <dynamic>['2026-10-01', '2026-11-01'],
  'worker_ids': <dynamic>[worker89],
  'operation_id': op89,
  'applied': true,
  'source_token': '22222222222222222222222222222222',
  'created_origins': 1,
  'added_item_rows': 2,
  'conditions_updated': 2,
  'existing_amounts_changed': 0,
  'payroll_created': 0,
  'attendance_created': 0,
  'recalculated': 0,
  'protected_months': 0,
  'postcheck': <String, dynamic>{
    'unchanged': true,
    'checked_statement_count': 2,
  },
};

void main() {
  test(
    'unconfigured workspace keeps policy off and missing pay type unknown',
    () {
      final raw = clone89(workspace89()), original = jsonEncode(workspace89());
      final v = readWorkspace89(raw);
      expect(v.policy.configured, isFalse);
      expect(v.policy.enabled, isFalse);
      expect(v.policy.startsOn, isNull);
      expect(v.workers.single.payType, isNull);
      expect(v.workers.single.eligible, isTrue);
      expect(jsonEncode(raw), original);
      expect(() => v.catalog.clear(), throwsUnsupportedError);
    },
  );
  test(
    'workspace strict shape identity month nullable and policy defaults are bound',
    () {
      for (final edit in <void Function(Map)>[
        (m) => m['extra'] = 0,
        (m) => m['company_id'] = uid89,
        (m) => m['session_id'] = uid89,
        (m) => m['month'] = '2026-11-01',
        (m) => m['can_edit'] = null,
        (m) => (m['policy'] as Map)['enabled'] = true,
        (m) => (m['policy'] as Map)['revision'] = 1,
        (m) => ((m['workers'] as List).single as Map)['pay_type'] = 'unknown',
        (m) => ((m['workers'] as List).single as Map)['exclusion_reason'] =
            'retired',
        (m) => ((m['workers'] as List).single as Map)['eligible'] = false,
        (m) => ((m['workers'] as List).single as Map)['missing_count'] = null,
        (m) => (m['catalog'] as List).add(
          Map.of((m['catalog'] as List).single as Map),
        ),
      ]) {
        final m = clone89(workspace89());
        edit(m);
        expect(() => readWorkspace89(m), throwsFormatException);
      }
    },
  );
  test(
    'preview counts distinct origins across months and exposes readonly counters',
    () {
      final p = readPreview89(clone89(preview89()));
      expect(p.canApply, isTrue);
      expect(p.summary['missing_origins'], 1);
      expect(p.summary['missing_origin_months'], 2);
      expect(() => p.summary['missing_origins'] = 10, throwsUnsupportedError);
    },
  );
  test(
    'server refusal uncertainty or declared side effects cannot enable apply',
    () {
      for (final edit in <void Function(Map)>[
        (m) => m['can_apply'] = false,
        (m) => m['will_create_payroll'] = true,
        (m) => m['will_change_existing_amounts'] = true,
        (m) => m['writes_performed'] = true,
        (m) => m['blocking_reasons'] = ['template_source_conflict'],
        (m) => ((m['rows'] as List).first as Map)['blocked_reasons'] = [
          'protected_payroll',
        ],
      ]) {
        final m = clone89(preview89());
        edit(m);
        expect(readPreview89(m).canApply, isFalse);
      }
    },
  );
  test(
    'preview rejects mismatched row scope duplicate targets missing months and counters',
    () {
      for (final edit in <void Function(Map)>[
        (m) => m['can_apply'] = null,
        (m) => m['months'] = ['2026-10-01'],
        (m) => m['worker_ids'] = [uid89],
        (m) => ((m['rows'] as List).first as Map)['worker_id'] = uid89,
        (m) => (m['rows'] as List).removeLast(),
        (m) => (m['rows'] as List).add((m['rows'] as List).first),
        (m) => (m['summary'] as Map)['missing_origins'] = 2,
        (m) => (m['summary'] as Map)['eligible_workers'] = 2,
        (m) => ((m['rows'] as List).first as Map)['missing_count'] = 0,
      ]) {
        final m = clone89(preview89());
        edit(m);
        expect(() => readPreview89(m), throwsFormatException);
      }
    },
  );
  test(
    'policy save receipt cannot silently apply employees or generate payroll',
    () {
      final before = readWorkspace89(workspace89());
      Map<String, dynamic> receipt() => {
        ...identity89(),
        'month': '2026-10-01',
        'operation_id': op89,
        'workspace': workspace89(),
        'existing_workers_changed': 0,
        'payroll_created': 0,
      };
      expect(
        TemplateSaveReceipt89.fromJson(
          receipt(),
          before: before,
          operationId: op89,
        ).workspace.month,
        '2026-10-01',
      );
      for (final edit in <void Function(Map)>[
        (m) => m['existing_workers_changed'] = 1,
        (m) => m['payroll_created'] = 1,
        (m) => m['operation_id'] = uid89,
        (m) => (m['workspace'] as Map)['month'] = '2026-11-01',
      ]) {
        final m = clone89(receipt());
        edit(m);
        expect(
          () => TemplateSaveReceipt89.fromJson(
            m,
            before: before,
            operationId: op89,
          ),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'apply receipt requires unchanged originals and no amounts attendance payroll or recalculation',
    () {
      final before = readPreview89(preview89());
      final r = TemplateApplyReceipt89.fromJson(
        apply89(),
        before: before,
        operationId: op89,
      );
      expect(r.createdOrigins, 1);
      expect(r.addedItemRows, 2);
      expect(r.unchanged, isTrue);
      for (final edit in <void Function(Map)>[
        (m) => m['existing_amounts_changed'] = 1,
        (m) => m['payroll_created'] = 1,
        (m) => m['attendance_created'] = 1,
        (m) => m['recalculated'] = 1,
        (m) => (m['postcheck'] as Map)['unchanged'] = false,
        (m) => m['applied'] = false,
        (m) => m['session_id'] = uid89,
        (m) => m['operation_id'] = uid89,
        (m) => m['months'] = ['2026-10-01'],
        (m) => m['worker_ids'] = [uid89],
        (m) => m['created_origins'] = 2,
        (m) => m['added_item_rows'] = 0,
      ]) {
        final m = clone89(apply89());
        edit(m);
        expect(
          () => TemplateApplyReceipt89.fromJson(
            m,
            before: before,
            operationId: op89,
          ),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'same zero origin can continue into an already saved later January version',
    () {
      final before = readPreview89(preview89());
      final raw = clone89(apply89());
      // Two selected months plus a January version that already exists. The
      // server may fill that missing zero row without creating a new future version.
      raw['added_item_rows'] = 3;
      raw['conditions_updated'] = 3;
      final saved = TemplateApplyReceipt89.fromJson(
        raw,
        before: before,
        operationId: op89,
      );
      expect(saved.createdOrigins, 1);
      expect(saved.addedItemRows, 3);
      expect(saved.conditionsUpdated, 3);
      expect(saved.payrollCreated, 0);
      expect(saved.recalculated, 0);
      expect(saved.unchanged, isTrue);
      raw['existing_amounts_changed'] = 1;
      expect(
        () => TemplateApplyReceipt89.fromJson(
          raw,
          before: before,
          operationId: op89,
        ),
        throwsFormatException,
      );
    },
  );
}

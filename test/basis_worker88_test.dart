import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:sk_works/features/payroll/basis_earnings88/worker_basis_contract88.dart';
import 'package:sk_works/features/payroll/payroll_unit_item_editor.dart';

const cid88 = '11111111-1111-1111-1111-111111111111',
    aid88 = '22222222-2222-2222-2222-222222222222',
    sid88 = '33333333-3333-3333-3333-333333333333',
    wid88 = '44444444-4444-4444-4444-444444444444';
Map<String, dynamic> workerWire88() {
  final c =
      jsonDecode(File('test/fixtures/basis_company88.json').readAsStringSync())
          as Map<String, dynamic>;
  return {
    'contract_version': 1,
    'company_id': cid88,
    'company_name': 'Fixture company',
    'actor_id': aid88,
    'session_id': sid88,
    'month': '2026-10-01',
    'source_token': 'a' * 32,
    'worker_id': wid88,
    'worker_name': 'Fixture worker',
    'can_edit': true,
    'unit_version': 1,
    'items': [],
    'catalog_unassigned': [],
    'conversion_policy': c['conversion_policy'],
    'calculation_blocked': false,
    'missing_configuration': [],
  };
}

Map<String, dynamic> itemWire88(
  String id,
  String? group, {
  int rate = 1000,
}) => {
  'origin': {
    'company_id': cid88,
    'worker_id': wid88,
    'source': 'individual_unit',
    'item_id': id,
  },
  'name': 'Original $id',
  'section': group == null ? 'deduction' : 'earning',
  'unit': 'day',
  'rate_yen': rate,
  'quantity': 12,
  'manual_quantity': null,
  'amount_yen': rate * 12,
  'quantity_source': 'attendance_days',
  'group': group,
  'catalog_id': group == 'basic_pay'
      ? '99999999-9999-9999-9999-999999999999'
      : null,
  'catalog_name': group == 'basic_pay' ? 'Company catalog name' : null,
  'classification_starts_on': group == 'basic_pay' ? '2026-10-01' : null,
  'classification_revision': group == 'basic_pay' ? 1 : 0,
  'calculation_contract': group == 'basic_pay' ? 'explicit_basic_pay' : null,
  'legacy_flags': {
    'include_paid_leave': false,
    'include_in_overtime_base': false,
    'include_in_night_daily_base': false,
  },
  'effective_flags': {
    'include_paid_leave': group == 'basic_pay',
    'include_in_overtime_base': group == 'basic_pay',
    'include_in_night_daily_base': group == 'basic_pay',
  },
  'basis_projection': {
    'hourly_yen': null,
    'day_yen': null,
    'night_additional_yen': null,
    'known': false,
  },
  'missing_configuration': [],
};
BasisWorkerWorkspace88 workerParse88(Map<String, dynamic> m) =>
    BasisWorkerWorkspace88.fromJson(
      m,
      companyId: cid88,
      actorId: aid88,
      sessionId: sid88,
      workerId: wid88,
      month: '2026-10-01',
    );
void main() {
  test(
    'editing separate allowance retains hidden classified items and deductions exactly',
    () {
      final basic = itemWire88(
        '55555555-5555-5555-5555-555555555555',
        'basic_pay',
      );
      final other = itemWire88(
        '66666666-6666-6666-6666-666666666666',
        'separate_allowance',
        rate: 200,
      );
      final deduction = itemWire88(
        '77777777-7777-7777-7777-777777777777',
        null,
        rate: 50,
      );
      final w = workerParse88(
        workerWire88()..['items'] = [basic, other, deduction],
      );
      final old = w.items[1].draft;
      final payload = w.mergeGroup('separate_allowance', [
        PayrollUnitItemDraft(
          id: old.id,
          section: old.section,
          unit: old.unit,
          name: old.name,
          rate: '250',
          source: old.source,
          quantity: old.quantity,
        ),
      ]);
      expect(payload.length, 3);
      expect(payload[0], w.items[0].saveValue());
      expect(payload[2], w.items[2].saveValue());
      expect(payload[1]['rate_yen'], 250);
      expect(payload[0]['catalog_id'], basic['catalog_id']);
      expect(payload[0].containsKey('legacy_flags'), false);
      expect(w.items[0].legacyFlags.values.every((v) => !v), true);
      expect(w.items[0].effectiveFlags.values.every((v) => v), true);
    },
  );
  test(
    'omission, duplicated origin, another worker and unexpected keys fail closed',
    () {
      final a = itemWire88('55555555-5555-5555-5555-555555555555', 'basic_pay');
      final w = workerParse88(workerWire88()..['items'] = [a]);
      expect(() => w.mergeGroup('basic_pay', []), throwsArgumentError);
      expect(
        () => workerParse88(workerWire88()..['items'] = [a, a]),
        throwsFormatException,
      );
      final bad = jsonDecode(jsonEncode(a)) as Map<String, dynamic>;
      bad['origin']['worker_id'] = '88888888-8888-8888-8888-888888888888';
      expect(
        () => workerParse88(workerWire88()..['items'] = [bad]),
        throwsFormatException,
      );
      expect(
        () => workerParse88(workerWire88()..['bank_details'] = 'forbidden'),
        throwsFormatException,
      );
    },
  );
  test(
    'manual quantity is preserved separately from calculated readonly quantity',
    () {
      final item =
          itemWire88(
              '55555555-5555-5555-5555-555555555555',
              'separate_allowance',
            )
            ..['unit'] = 'hour'
            ..['quantity_source'] = 'manual_hours'
            ..['manual_quantity'] = 3.5
            ..['quantity'] = 7;
      final w = workerParse88(workerWire88()..['items'] = [item]);
      expect(w.items.single.draft.quantity, '3.5');
      expect(w.items.single.saveValue()['manual_quantity'], 3.5);
    },
  );
  testWidgets(
    'hidden basic-pay row is retained in the existing editor save while separate row changes',
    (t) async {
      List<PayrollUnitItemDraft>? saved;
      const basic = PayrollUnitItemDraft(
        id: 'basic',
        section: PayrollItemSection.earning,
        unit: PayrollItemUnit.day,
        name: 'Basic item',
        rate: '1000',
        source: 'attendance_days',
      );
      const other = PayrollUnitItemDraft(
        id: 'other',
        section: PayrollItemSection.earning,
        unit: PayrollItemUnit.day,
        name: 'Separate item',
        rate: '200',
        source: 'attendance_days',
      );
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PayrollUnitItemEditor(
              initialItems: const [basic, other],
              canEdit: true,
              section: PayrollItemSection.earning,
              unit: PayrollItemUnit.day,
              hiddenItemIds: const {'basic'},
              onRegister: (v) async => saved = v,
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('basic-rate')), findsNothing);
      await t.enterText(find.byKey(const ValueKey('other-rate')), '250');
      await t.ensureVisible(find.widgetWithText(FilledButton, '登録'));
      await t.tap(find.widgetWithText(FilledButton, '登録'));
      await t.pumpAndSettle();
      expect(saved!.length, 2);
      expect(saved!.singleWhere((i) => i.id == 'basic').rate, '1000');
      expect(
        saved!.singleWhere((i) => i.id == 'basic').source,
        'attendance_days',
      );
      expect(saved!.singleWhere((i) => i.id == 'other').rate, '250');
    },
  );
  test(
    'explicit hourly eligibility does not become a legacy day-only flag in saved payload',
    () {
      final m = itemWire88('55555555-5555-5555-5555-555555555555', 'basic_pay')
        ..['unit'] = 'hour'
        ..['quantity_source'] = 'manual_hours'
        ..['manual_quantity'] = 3
        ..['quantity'] = 3
        ..['amount_yen'] = 3000;
      final item = workerParse88(workerWire88()..['items'] = [m]).items.single;
      expect(item.effectiveFlags.values.every((v) => v), true);
      expect(item.draft.includePaidLeave, false);
      expect(item.draft.includeInOvertimeBase, false);
      expect(item.draft.includeInNightDailyBase, false);
      final payload = item.saveValue();
      expect(payload.containsKey('legacy_flags'), false);
      expect(payload.containsKey('effective_flags'), false);
      expect(payload.containsKey('include_paid_leave'), false);
    },
  );
}

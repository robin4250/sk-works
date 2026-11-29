import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_adoption_financial88.dart';

Map<String, dynamic> snapshot() => {
  'known': true,
  'totals': <String, dynamic>{
    for (final k in BasisFinancialSnapshot88.totalKeys) k: 100,
  },
  'components': <String, dynamic>{
    for (final k in BasisFinancialSnapshot88.componentKeys) k: 100,
  },
  'quantities': <String, dynamic>{
    for (final k in BasisFinancialSnapshot88.quantityKeys) k: 1,
  },
  'line_items': <dynamic>[
    {
      'source': 'individual_unit',
      'item_id': '11111111-1111-1111-1111-111111111111',
      'name': '日額支給',
      'section': 'earning',
      'unit': 'day',
      'rate_yen': 1000,
      'quantity': 25,
      'amount_yen': 25000,
    },
    {
      'source': 'monthly_adjustment',
      'item_id': null,
      'name': '道具代',
      'section': 'deduction',
      'unit': null,
      'rate_yen': null,
      'quantity': null,
      'amount_yen': 30000,
    },
  ],
  'blocked_reasons': <String>[],
};
Map<String, dynamic> proof() => {
  'worker_id': '22222222-2222-2222-2222-222222222222',
  'month': '2026-10-01',
  'before': snapshot(),
  'after': snapshot(),
  'preserved': true,
};
Map<String, dynamic> clone(Map<String, dynamic> m) =>
    Map<String, dynamic>.from(jsonDecode(jsonEncode(m)) as Map);

void main() {
  test('full proof matches without mutating server evidence', () {
    final p = proof(), original = jsonEncode(proof());
    final parsed = BasisAdoptionFinancial88.fromJson(p);
    expect(parsed.preserved, isTrue);
    expect(jsonEncode(p), original);
  });
  test('insurance offsetting changes cannot hide behind equal totals', () {
    final p = proof();
    final c = (p['after'] as Map)['components'] as Map;
    c['health_insurance'] = 99;
    c['pension_insurance'] = 101;
    expect(BasisAdoptionFinancial88.fromJson(p).preserved, isFalse);
  });
  test(
    'every component quantity and total participates in exact comparison',
    () {
      for (final group in ['components', 'quantities', 'totals']) {
        final p0 = proof();
        for (final k in ((p0['after'] as Map)[group] as Map).keys) {
          final p = clone(p0);
          ((p['after'] as Map)[group] as Map)[k] = 999;
          expect(
            BasisAdoptionFinancial88.fromJson(p).preserved,
            isFalse,
            reason: '$group.$k',
          );
        }
      }
    },
  );
  test('unknown null missing or blocked evidence cannot enable adoption', () {
    for (final edit in <void Function(Map)>[
      (p) => (p['after'] as Map)['known'] = false,
      (p) => p['preserved'] = false,
      (p) => ((p['after'] as Map)['components'] as Map)['income_tax'] = null,
      (p) =>
          ((p['after'] as Map)['quantities'] as Map)['paid_leave_days'] = null,
      (p) => (p['after'] as Map)['blocked_reasons'] = ['missing_hours'],
      (p) => (p['after'] as Map)['line_items'] = [],
    ]) {
      final p = proof();
      edit(p);
      expect(BasisAdoptionFinancial88.fromJson(p).preserved, isFalse);
    }
  });
  test('line origin rate quantity amount and multiplicity remain exact', () {
    for (final entry in {
      'item_id': '33333333-3333-3333-3333-333333333333',
      'rate_yen': 1001,
      'quantity': 24,
      'amount_yen': 24000,
      'name': '異なる支給元',
      'section': 'deduction',
    }.entries) {
      final p = proof();
      (((p['after'] as Map)['line_items'] as List).first as Map)[entry.key] =
          entry.value;
      expect(BasisAdoptionFinancial88.fromJson(p).preserved, isFalse);
    }
    final p = proof();
    final lines = (p['after'] as Map)['line_items'] as List;
    lines.add(Map.of(lines.first as Map));
    expect(BasisAdoptionFinancial88.fromJson(p).preserved, isFalse);
  });
  test(
    'presentation ordering and numeric JSON representation do not change values',
    () {
      final p = proof();
      final after = p['after'] as Map;
      after['line_items'] = (after['line_items'] as List).reversed.toList();
      (after['quantities'] as Map)['attendance_days'] = 1.0;
      expect(BasisAdoptionFinancial88.fromJson(p).preserved, isTrue);
    },
  );
  test(
    'strict contract rejects extra missing malformed and nonfinite fields',
    () {
      for (final edit in <void Function(Map)>[
        (p) => p['can_adopt'] = true,
        (p) => (p['before'] as Map)['extra'] = true,
        (p) =>
            ((p['before'] as Map)['components'] as Map).remove('child_support'),
        (p) => ((p['before'] as Map)['quantities'] as Map)['early_hours'] = -1,
        (p) => ((p['before'] as Map)['quantities'] as Map)['early_hours'] =
            double.nan,
        (p) => ((p['before'] as Map)['totals'] as Map)['net'] = 1.5,
        (p) => p['worker_id'] = 'other-worker',
        (p) => p['month'] = '2026-10-31',
        (p) => (p['after'] as Map)['known'] = 'true',
      ]) {
        final p = proof();
        edit(p);
        expect(
          () => BasisAdoptionFinancial88.fromJson(p),
          throwsFormatException,
        );
      }
    },
  );
}

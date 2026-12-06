import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_adoption_contract88.dart';
import 'basis_adoption_financial88_test.dart' as financial;

const cid = '44444444-4444-4444-4444-444444444444';
const actor = '55555555-5555-5555-5555-555555555555';
const sid = '66666666-6666-6666-6666-666666666666';
const wid = '22222222-2222-2222-2222-222222222222';
const itemId = '11111111-1111-1111-1111-111111111111';
const cat = '33333333-3333-3333-3333-333333333333';

Map<String, dynamic> preview() => <String, dynamic>{
  'contract_version': 1,
  'company_id': cid,
  'company_name': '検証会社',
  'actor_id': actor,
  'session_id': sid,
  'source_token': '0123456789abcdef0123456789abcdef',
  'months': <dynamic>['2026-10-01'],
  'can_edit': true,
  'can_adopt': true,
  'origins': <dynamic>[
    {
      'worker_id': wid,
      'source': 'individual_unit',
      'item_id': itemId,
      'catalog_id': cat,
    },
  ],
  'catalog_plan': <dynamic>[
    {
      'catalog_id': cat,
      'name': '日額支給',
      'unit': 'day',
      'create_on_adopt': false,
    },
  ],
  'reviews': <dynamic>[
    <String, dynamic>{
      'month': '2026-10-01',
      'can_adopt': true,
      'blocking_reasons': <dynamic>[],
      'financial_comparisons': <dynamic>[financial.proof()],
      'rows': <dynamic>[
        <String, dynamic>{
          'origin': {
            'company_id': cid,
            'worker_id': wid,
            'source': 'individual_unit',
            'item_id': itemId,
          },
          'worker_name': '検証社員',
          'item_name': '日額支給',
          'unit': 'day',
          'catalog_id': cat,
          'catalog_name': '日額支給',
          'before_group': 'separate_allowance',
          'after_group': 'basic_pay',
          'before_rate_yen': 1000,
          'after_rate_yen': 1000,
          'before_quantity': 25,
          'after_quantity': 25,
          'before_amount_yen': 25000,
          'after_amount_yen': 25000,
          'calculation_contract': 'explicit_basic_pay',
          'before_legacy_flags': {
            'include_paid_leave': true,
            'include_in_overtime_base': true,
            'include_in_night_daily_base': false,
          },
          'after_effective_flags': {
            'include_paid_leave': true,
            'include_in_overtime_base': true,
            'include_in_night_daily_base': true,
          },
          'legacy_raw_preserved': true,
        },
      ],
    },
  ],
  'writes_performed': false,
  'blocking_reasons': <dynamic>[],
};
BasisAdoptionPreview88 parse(Map<String, dynamic> p) =>
    BasisAdoptionPreview88.fromJson(
      p,
      companyId: cid,
      actorId: actor,
      sessionId: sid,
      expectedMonths: ['2026-10-01'],
      expectedOrigins: [
        BasisAdoptionOrigin88(workerId: wid, itemId: itemId, catalogId: cat),
      ],
    );
Map row(Map p) => ((p['reviews'] as List).single as Map)['rows'][0] as Map;
Map monthReview(Map p) => (p['reviews'] as List).single as Map;
Map money(Map p) =>
    (monthReview(p)['financial_comparisons'] as List).single as Map;

void main() {
  test(
    'complete monthly origin-bound full proof permits explicit adoption',
    () {
      expect(parse(preview()).canAdopt, isTrue);
    },
  );
  test('server false and unknown proof never become a client approval', () {
    for (final edit in <void Function(Map)>[
      (p) => p['can_adopt'] = false,
      (p) => p['can_edit'] = false,
      (p) => monthReview(p)['can_adopt'] = false,
      (p) => monthReview(p)['blocking_reasons'] = ['missing_conversion'],
      (p) => (money(p)['after'] as Map)['known'] = false,
      (p) =>
          ((money(p)['after'] as Map)['components']
                  as Map)['health_insurance'] =
              null,
      (p) => row(p)['after_quantity'] = null,
    ]) {
      final p = financial.clone(preview());
      edit(p);
      expect(parse(p).canAdopt, isFalse);
    }
  });
  test(
    'foreign company actor SID month and unexpected source are rejected',
    () {
      for (final edit in <void Function(Map)>[
        (p) => p['company_id'] = actor,
        (p) => p['actor_id'] = sid,
        (p) => p['session_id'] = actor,
        (p) => p['months'] = ['2026-11-01'],
        (p) => p['source_token'] = 'bad',
        (p) => (p['origins'] as List).single['source'] = 'company_common',
        (p) => (row(p)['origin'] as Map)['company_id'] = actor,
        (p) => p['writes_performed'] = true,
        (p) => p['can_adopt'] = null,
      ]) {
        final p = financial.clone(preview());
        edit(p);
        expect(() => parse(p), throwsFormatException);
      }
    },
  );
  test('origin IDs catalog and exact source line cannot be substituted', () {
    for (final edit in <void Function(Map)>[
      (p) => row(p)['catalog_id'] = sid,
      (p) => (row(p)['origin'] as Map)['item_id'] = sid,
      (p) => row(p)['after_quantity'] = 24,
      (p) => row(p)['legacy_raw_preserved'] = false,
      (p) =>
          (row(p)['after_effective_flags']
                  as Map)['include_in_night_daily_base'] =
              false,
      (p) => ((money(p)['after'] as Map)['line_items'] as List).removeAt(0),
      (p) =>
          (((money(p)['after'] as Map)['line_items'] as List).first
                  as Map)['quantity'] =
              24,
    ]) {
      final p = financial.clone(preview());
      edit(p);
      expect(parse(p).canAdopt, isFalse);
    }
  });
  test(
    'equal totals cannot hide insurance offsets or missing monthly evidence',
    () {
      final p = financial.clone(preview());
      final c = (money(p)['after'] as Map)['components'] as Map;
      c['health_insurance'] = 99;
      c['pension_insurance'] = 101;
      expect(parse(p).canAdopt, isFalse);
      final empty = financial.clone(preview());
      empty['reviews'] = [];
      expect(parse(empty).canAdopt, isFalse);
    },
  );
  test(
    'explicit hour and month are eligible for all three bases while missing one target blocks adoption',
    () {
      for (final unit in ['hour', 'month']) {
        final p = preview();
        row(p)['unit'] = unit;
        row(p)['before_legacy_flags'] = {
          'include_paid_leave': false,
          'include_in_overtime_base': false,
          'include_in_night_daily_base': false,
        };
        final proof =
            (p['reviews'] as List).single['financial_comparisons'][0] as Map;
        for (final phase in ['before', 'after']) {
          proof[phase]['line_items'][0]['unit'] = unit;
        }
        expect(parse(p).canAdopt, true);
        row(p)['after_effective_flags']['include_paid_leave'] = false;
        expect(parse(p).canAdopt, false);
      }
    },
  );
}

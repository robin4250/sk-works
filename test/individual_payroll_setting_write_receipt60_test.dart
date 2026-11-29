import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/individual_payroll_settings_repository.dart';

void main() {
  const values = <String, dynamic>{
    'day_daily': 12000,
    'custom_earnings': [{'id': 'named', 'amount': 1000.25}],
  };
  Map<String, dynamic> receipt() => {
    'contract_version': 2, 'company_id': 'company', 'worker_id': 'worker', 'actor_id': 'actor',
    'setting': {
      'company_id': 'company', 'worker_id': 'worker',
      'updated_at': '2026-11-21T10:00:00Z', ...values,
    },
  };
  bool matches(Object? raw) => individualPayrollSettingWriteReceiptMatches(
    raw, companyId: 'company', workerId: 'worker', actorId: 'actor', values: values,
  );
  test('exact committed values preserve fractional legacy amount', () {
    expect(matches(receipt()), isTrue);
  });
  test('other company, worker and actor never clear the unsaved form', () {
    for (final key in ['company_id', 'worker_id']) {
      final raw = receipt();
      raw['setting'] = {...raw['setting'] as Map, key: 'other'};
      expect(matches(raw), isFalse, reason: key);
    }
  });
  test('wrong envelope and incomplete receipt fail closed', () {
    for (final raw in [null, {}, {...receipt(), 'contract_version': 1},
      {...receipt(), 'company_id': 'other'}, {...receipt(), 'worker_id': 'other'}, {...receipt(), 'actor_id': 'other'}]) {
      expect(matches(raw), isFalse);
    }
  });
  test('a response that saved a different nested amount is rejected', () {
    final raw = receipt();
    raw['setting'] = {...raw['setting'] as Map,
      'custom_earnings': [{'id': 'named', 'amount': 1000}]};
    expect(matches(raw), isFalse);
  });
  test('missing or malformed committed timestamp is rejected', () {
    for (final stamp in [null, '', 'not-a-date']) {
      final raw = receipt();
      raw['setting'] = {...raw['setting'] as Map, 'updated_at': stamp};
      expect(matches(raw), isFalse);
    }
  });
}

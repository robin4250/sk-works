import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/partner_allowance_repository78.dart';

void main() {
  const worker = '11111111-1111-4111-8111-111111111111';
  const partner = '22222222-2222-4222-8222-222222222222';
  Map<String, dynamic> receipt() => {
    'contract_version': 1,
    'status': 'configured',
    'actor_id': 'actor',
    'company_id': 'issuer',
    'trade_company_id': 'trade',
    'worker_id': worker,
    'worker_name': '対象者',
    'partner_company_id': partner,
    'can_view': true,
    'can_edit': true,
    'can_refresh': false,
    'effective_daily_yen': 4500,
    'policy': {
      'version': 1,
      'same_rate_all_categories': true,
      'overtime_enabled': false,
      'early_enabled': false,
      'additional_allowances_enabled': false,
    },
  };
  PartnerAllowanceContext78 parse(Object? value) =>
      PartnerAllowanceContext78.fromReceipt(
        value,
        actorId: 'actor',
        companyId: 'issuer',
        tradeCompanyId: 'trade',
      );
  test(
    'mapped source and editable settings do not grant refresh permission',
    () {
      final c = parse(receipt());
      expect(c.workerId, worker);
      expect(c.dailyYen, 4500);
      expect(c.canEdit, true);
      expect(c.canRefresh, false);
    },
  );
  for (final key in [
    'company_id',
    'trade_company_id',
    'actor_id',
    'worker_id',
    'partner_company_id',
    'can_view',
    'effective_daily_yen',
  ]) {
    test('reject different or malformed $key', () {
      final value = receipt()..[key] = 'invalid';
      expect(() => parse(value), throwsStateError);
    });
  }
  test(
    'unknown calculation policy cannot silently change the payment conditions',
    () {
      final value = receipt();
      (value['policy'] as Map)['overtime_enabled'] = true;
      expect(() => parse(value), throwsStateError);
    },
  );
  test('unconfigured company exposes no recipient', () {
    final value = receipt()..['status'] = 'not_configured';
    final c = parse(value);
    expect(c.configured, false);
    expect(c.workerName, isNull);
    expect(c.workerId, isNull);
    expect(c.canEdit, false);
  });
}

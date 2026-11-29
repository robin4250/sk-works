import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('admin site invoice settings support exactly one billing method', () {
    final page = File(
      'lib/features/sites/admin_site_financial_page.dart',
    ).readAsStringSync();
    final repo = File(
      'lib/features/sites/admin_site_financial_repository.dart',
    ).readAsStringSync();
    final migration = File(
      'supabase/migrations/20261003134047_add_site_invoice_billing_methods.sql',
    ).readAsStringSync();

    expect(page, source_match.literal('1日単価'));
    expect(page, source_match.literal('月単価'));
    expect(page, source_match.literal('平米単価'));
    expect(page, source_match.literal('平米数'));
    expect(page, source_match.literal('請負金額'));
    expect(page, source_match.literal('平米単価と平米数は両方入力してください'));
    expect(page, source_match.literal('請求方式は1日単価・月単価・平米・請負のどれか1つにしてください'));
    expect(page, source_match.literal('夜勤'));
    expect(page, source_match.literal('夜勤残業'));
    expect(page, source_match.literal('休日出勤'));
    expect(page, source_match.literal('休日夜勤'));
    expect(page, source_match.literal('請求書用 手当'));

    expect(repo, source_match.code('billingSquareMeterUnitPriceYen'));
    expect(repo, source_match.code('billingSquareMeterQuantity'));
    expect(repo, source_match.code('billingContractAmountYen'));
    expect(repo, source_match.code("return '1日単価';"));
    expect(repo, source_match.code("return '月単価';"));
    expect(repo, source_match.code("return '平米';"));
    expect(repo, source_match.code("return '請負';"));
    expect(repo, source_match.code("return '未設定';"));
    expect(repo, source_match.code('nightHourRateYen'));
    expect(repo, source_match.code('billingMonthlyRateYen'));
    expect(repo, source_match.code('billingAllowance1Name'));

    expect(migration, source_match.code('billing_square_meter_unit_price_yen integer not null default 0'));
    expect(migration, source_match.code('billing_square_meter_quantity numeric(12,3) not null default 0'));
    expect(migration, source_match.code('billing_contract_amount_yen integer not null default 0'));
    expect(migration, source_match.code('site_financial_settings_billing_square_pair_check'));
    expect(migration, source_match.code('site_financial_settings_single_billing_method_check'));
  });
}

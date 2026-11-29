import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;
import 'package:sk_works/domain/rate_formula_settings.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('hourly overtime uses hourly rate without a second daily divisor', () {
    const hourly = RateFormulaSettings(hourlyBase: true);
    expect(hourly.overtime(1500), 1875);
    expect(hourly.early(1500), 1875);
    expect(hourly.overtimeFormula(1500), '1500 × 1.25');
    expect(hourly.dailyBase(1500), 12000);
    const shorterDay = RateFormulaSettings(hourlyBase: true, hoursPerDay: 6);
    expect(shorterDay.overtime(1500), 1875);
    expect(shorterDay.dailyBase(1500), 9000);
    const edited = RateFormulaSettings(hourlyBase: true, overtimeMultiplier: 1.5);
    expect(edited.overtime(1500), 2250);
    expect(const RateFormulaSettings().overtime(10000), 1563);
  });
  test('hourly and daily bases share the same multiplier system', () {
    const daily = RateFormulaSettings();
    const hourly = RateFormulaSettings(hourlyBase: true);

    expect(daily.overtime(16000), 2500);
    expect(hourly.overtime(2000), 2500);
    expect(daily.early(16000), 2500);
    expect(hourly.early(2000), 2500);
    expect(daily.night(16000), 24000);
    expect(hourly.night(2000), 24000);
    expect(daily.holiday(16000), 21600);
    expect(hourly.holiday(2000), 21600);
    expect(daily.holidayNight(16000), 25600);
    expect(hourly.holidayNight(2000), 25600);
  });

  test('formula metadata persists base mode hourly amount and editable factors', () {
    const formula = RateFormulaSettings(hourlyBase: true);
    final map = formula.toMap(hourlyRateYen: 2000);

    expect(map['base_mode'], 'hourly');
    expect(map['hourly_rate_yen'], 2000);
    expect(map['hours_per_day'], 8);
    expect(map['overtime_multiplier'], 1.25);
    expect(map['night_multiplier'], 1.5);
    expect(map['holiday_multiplier'], 1.35);
    expect(map['holiday_night_multiplier'], 1.6);
  });

  test('individual payroll uses formula editor and stores derived rates', () {
    final page =
        read('lib/features/payroll/individual_payroll_settings_page.dart');
    final widget = read('lib/widgets/rate_formula_editor_card.dart');

    expect(page, source_match.code('RateFormulaEditorCard'));
    expect(page, source_match.code("..['rate_formula']"));
    expect(page, source_match.code("..['rate_overrides']"));
    expect(page, source_match.code("..['hourly_rate_yen']"));
    expect(widget, source_match.code("label: Text(SkoLanguageController.tr('日給'))"));
    expect(widget, source_match.code("label: Text(SkoLanguageController.tr('時給'))"));
    expect(widget, source_match.code('計算式を変更'));
    expect(widget, source_match.code('直接入力'));
  });

  test('invoice and payment settings persist the shared formula contract', () {
    final invoiceSql = read(
      'supabase/migrations/'
      '20261006173142_common_rate_formula_invoice_hourly.sql',
    );
    final paymentSql = read(
      'supabase/migrations/'
      '20261006171219_payment_certificate_formula_allowance_welfare_tax.sql',
    );

    expect(invoiceSql, source_match.code('resolve_rate_formula'));
    expect(invoiceSql, source_match.code("'base_mode'"));
    expect(invoiceSql, source_match.code("'hourly_rate_yen'"));
    expect(invoiceSql, source_match.code('rate_formula_label'));
    expect(paymentSql, source_match.code('rate_formula'));
    expect(paymentSql, source_match.code('allowances'));
    expect(paymentSql, source_match.code('welfare_rate'));
    expect(paymentSql, source_match.code('tax_rate'));
  });
}

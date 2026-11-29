import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io'; import 'package:flutter_test/flutter_test.dart';
void main(){test('site management shows billing only and preserves legacy payroll values',(){
final s=File('lib/features/sites/admin_site_financial_page.dart').readAsStringSync();
expect(s,isNot(source_match.literal('給与計算用'))); expect(s,source_match.literal('請求書用'));
expect(s,source_match.code('workerDailyRateYen: record.workerDailyRateYen'));
expect(s,source_match.code('workerFormulas: record.workerFormulas'));
expect(s,source_match.code('workerRateOverrides: record.workerRateOverrides'));});}
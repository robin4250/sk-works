import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Formatting may split translated widget arguments across lines.
Matcher containsUi(String expected) => predicate<String>(
  (source) => source.replaceAll(RegExp(r'\s+'), '').contains(
    expected.replaceAll(RegExp(r'\s+'), ''),
  ),
  'contains translated UI contract: $expected',
);

void main() {
  test('company rate settings stay behind admin RPCs', () {
    final sql = File(
      'supabase/migrations/20260922020000_add_company_rate_settings_management.sql',
    ).readAsStringSync();

    expect(sql, source_match.code('company_rate_settings_state'));
    expect(sql, source_match.code('save_company_rate_settings'));
    expect(sql, source_match.code("role::text in ('owner','admin')"));
    expect(sql, source_match.code('revoke execute'));
    expect(sql, source_match.code('grant execute'));
  });

  test('settings page exposes editable company rates for admins', () {
    final settings =
        File('lib/features/settings/settings_page.dart').readAsStringSync();
    final page = File(
      'lib/features/settings/company_rate_settings_page.dart',
    ).readAsStringSync();

    expect(settings, source_match.code('消費税・福利厚生費・旧単価'));
    expect(settings, source_match.code('関連設定'));
    expect(settings, source_match.code('builder: (_) => CompanyRateSettingsPage(companyId: _companyId)'));
    expect(settings, source_match.code('if (_canManageCompany)'));
    expect(page, source_match.code('福利厚生費率'));
    expect(page, source_match.code('残業単価'));
    expect(page, source_match.code('早出単価'));
    expect(page, source_match.code('夜勤単価'));
    expect(page, source_match.code('休日出勤単価'));
    expect(page, source_match.code('共通手当は給料一覧の「社内共通手当」'));
    expect(page, source_match.code('repository.saveDefaults('));
    expect(page, isNot(source_match.code('_allowance1Unit')));
    expect(page, isNot(source_match.code('repository.save(')));
  });
}

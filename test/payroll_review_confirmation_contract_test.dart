import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('payroll review confirmation follows statement revision', () {
    final foundation = read(
      'supabase/migrations/20261004110609_add_payroll_review_confirmation.sql',
    );
    final confirmation = read(
      'supabase/migrations/20261004111520_confirm_payroll_review_month.sql',
    );

    expect(foundation, source_match.code('payroll_statement_reviews'));
    expect(foundation, source_match.code('checked_revision=ps.revision'));
    expect(foundation, source_match.code('confirmed_revision=ps.revision'));
    expect(foundation, source_match.code('review_confirmed'));
    expect(confirmation, source_match.code('r.checked_revision=ps.revision'));
    expect(
      confirmation,
      source_match.code('全従業員の給与明細を確認してから確定してください'),
    );
  });

  test('manager visibility is configured per worker by administrators', () {
    final sql = read(
      'supabase/migrations/20261004110609_add_payroll_review_confirmation.sql',
    );
    expect(sql, source_match.code('payroll_manager_worker_visibility'));
    expect(sql, source_match.code('visible_to_manager'));
    expect(sql, source_match.code("role_text='manager'"));
    expect(sql, source_match.code("role_text not in ('owner','admin')"));
    expect(sql, source_match.code('set_payroll_manager_worker_visibility'));
  });

  test('payroll list persists checks and final month confirmation', () {
    final repository =
        read('lib/features/payroll/payroll_review_repository.dart');
    final page = read('lib/features/payroll/payroll_review_page.dart');

    expect(repository, source_match.literal('payroll_review_workspace'));
    expect(repository, source_match.literal('set_payroll_review_check'));
    expect(repository, source_match.literal('confirm_payroll_review_month'));
    expect(repository, source_match.literal('set_payroll_manager_worker_visibility'));
    expect(page, source_match.literal('給料一覧'));
    expect(page, source_match.literal('サブ管理者に見せない従業員'));
    expect(page, source_match.code('value: !worker.visibleToManager'));
    expect(page, source_match.code('visible: !hidden'));
    expect(page, source_match.literal('確認済み'));
    expect(page, source_match.literal('未確認'));
    expect(page, source_match.literal('確認を登録'));
    expect(page, source_match.code('PayrollStatementPreviewPage'));
  });
}

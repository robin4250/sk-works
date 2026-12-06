import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('attendance creates payroll invoice and subcontractor payment drafts even at zero', () {
    final sql = read(
      'supabase/migrations/20261004104733_allow_zero_draft_generation_and_payment_certificates.sql',
    );

    expect(sql, source_match.code('refresh_automatic_payroll'));
    expect(sql, source_match.code('refresh_automatic_invoice'));
    expect(sql, source_match.code('refresh_automatic_payment_certificate'));
    expect(sql, source_match.code('payment_certificates'));
    expect(sql, source_match.code('partner_payment_settings'));
    expect(sql, source_match.code("coalesce((settings->>(category||'_daily'))::numeric,0)"));
    expect(sql, source_match.literal('設定未入力'));
    expect(sql, source_match.code('calculation_blocked,calculation_fingerprint'));
  });

  test('invoice draft is also generated when customer is unset', () {
    final sql = read(
      'supabase/migrations/20261004111111_generate_invoice_without_customer_setting.sql',
    );

    expect(sql, source_match.code('ensure_unassigned_invoice_customer'));
    expect(sql, source_match.code('取引先未設定（自動下書き）'));
    expect(sql, source_match.code("'customer_missing',v_system_customer"));
    expect(sql, source_match.code('取引先が未入力です'));

    final refresh = read(
      'supabase/migrations/20261004111410_refresh_generation_attention_on_site_customer.sql',
    );
    expect(refresh, source_match.code('after update of customer_id on public.sites'));
    expect(refresh, source_match.code('refresh_generation_setting_issues_trigger'));
  });

  test('generation setting notifications are deduplicated and auto-resolved', () {
    final sql = read(
      'supabase/migrations/20261004105043_dedupe_generation_setting_notifications.sql',
    );

    expect(sql, source_match.code('generation_setting_issues'));
    expect(sql, source_match.code('unique(company_id, issue_key)'));
    expect(sql, source_match.code('upsert_generation_setting_issue'));
    expect(sql, source_match.code('existing_resolved is not null'));
    expect(sql, source_match.code('resolved_at=now()'));
    expect(sql, source_match.code('current_generation_setting_attention'));
    expect(sql, source_match.code('個別給与設定が未入力です'));
    expect(sql, source_match.code('請求方式が未入力です'));
    expect(sql, source_match.code('支払証明書設定が未入力です'));
  });

  test('home attention includes generation setting issue count', () {
    final repository =
        read('lib/features/home/home_attention_repository.dart');

    expect(repository, source_match.code('generationIssueCount'));
    expect(repository, source_match.code('generationIssueMessages'));
    final center = read(
      'lib/features/notifications/attention_center_repository.dart',
    );
    expect(repository, source_match.code('AttentionCenterRepository'));
    expect(repository, source_match.code('await _repository.load(companyId: companyId, currentCompany: currentCompany)'));
    expect(repository, source_match.code('unresolvedCountOverride: pending.length'));
    expect(repository, source_match.code("includeRequiredDocuments || item.source != 'required_document'"));
    expect(center, source_match.code('current_generation_setting_attention'));
    expect(center, source_match.code('mapGenerationAttention'));
    expect(
      repository,
      source_match.code('missingCount + paidLeaveApprovalCount + generationIssueCount'),
    );
  });
}

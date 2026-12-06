import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('attendance creates zero-value payroll and invoice drafts when settings are missing', () {
    final migration = read(
      'supabase/migrations/20261004104733_allow_zero_draft_generation_and_payment_certificates.sql',
    );

    expect(migration, source_match.code('refresh_automatic_payroll'));
    expect(migration, source_match.code('coalesce((settings->>(category||\'_daily\'))::numeric,0)'));
    expect(migration, source_match.code('automatic_calculation,calculation_blocked'));
    expect(migration, source_match.code('refresh_automatic_invoice'));
    expect(migration, source_match.literal('設定未入力'));
    expect(migration, source_match.code('payment_certificates'));
    expect(migration, source_match.code('attendance_refresh_payment_certificate_trigger'));
  });

  test('generation setting attention is deduplicated and auto-resolved', () {
    final migration = read(
      'supabase/migrations/20261004105043_dedupe_generation_setting_notifications.sql',
    );

    expect(migration, source_match.code('generation_setting_issues'));
    expect(migration, source_match.code('unique(company_id, issue_key)'));
    expect(migration, source_match.code('upsert_generation_setting_issue'));
    expect(migration, source_match.code('existing_resolved is not null'));
    expect(migration, source_match.code('resolved_at=now()'));
    expect(migration, source_match.code('current_generation_setting_attention'));
  });

  test('home attention count includes generation setting issues', () {
    final repository = read(
      'lib/features/home/home_attention_repository.dart',
    );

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

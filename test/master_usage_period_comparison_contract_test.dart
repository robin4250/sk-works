import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Master dashboard compares 7, 30 and 90 day usage snapshots', () {
    final repository = File(
      'lib/features/settings/master_operations_dashboard_repository.dart',
    ).readAsStringSync();
    final page = File(
      'lib/features/settings/master_operations_dashboard_page.dart',
    ).readAsStringSync();

    expect(repository, source_match.literal('usageComparison'));
    expect(repository, source_match.code("params: {'p_days': 7}"));
    expect(repository, source_match.code("params: {'p_days': 30}"));
    expect(repository, source_match.code("params: {'p_days': 90}"));

    expect(page, source_match.literal('期間比較（7日・30日・90日）'));
    expect(page, source_match.literal('events_total'));
    expect(page, source_match.literal('companies_active'));
    expect(page, source_match.literal('users_active'));
  });
}

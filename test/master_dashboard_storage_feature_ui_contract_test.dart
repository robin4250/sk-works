import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Master dashboard shows aggregate storage distribution and feature states', () {
    final repository = File(
      'lib/features/settings/master_operations_dashboard_repository.dart',
    ).readAsStringSync();
    final page = File(
      'lib/features/settings/master_operations_dashboard_page.dart',
    ).readAsStringSync();

    expect(repository, source_match.literal('get_master_storage_company_summary'));
    expect(repository, source_match.literal('get_master_feature_usage_status'));
    expect(repository, source_match.code("'p_days': usageDays"));
    expect(repository, source_match.literal('storageCompany'));
    expect(repository, source_match.literal('featureUsage'));

    expect(page, source_match.literal('会社ストレージ分布'));
    expect(page, source_match.literal('平均使用量 MB'));
    expect(page, source_match.literal('最大使用量 MB'));
    expect(page, source_match.literal('機能利用状態'));
    expect(page, source_match.literal('有効・未使用'));
    expect(page, source_match.literal('有効・使用あり'));
    expect(page, source_match.literal('制御対象機能'));

    for (final forbidden in <String>[
      'company_id',
      'company_name',
      'object_name',
      'file_path',
      'user_id',
    ]) {
      expect(page, isNot(contains(forbidden)));
    }
  });
}


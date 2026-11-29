import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Master storage snapshot is aggregate-only and Master-gated', () {
    final sql = File(
      'supabase/migrations/20260930101000_add_master_storage_snapshot.sql',
    ).readAsStringSync();
    final repository = File(
      'lib/features/settings/master_operations_dashboard_repository.dart',
    ).readAsStringSync();
    final page = File(
      'lib/features/settings/master_operations_dashboard_page.dart',
    ).readAsStringSync();

    for (final key in <String>[
      'objects_total',
      'bytes_total',
      'buckets_with_objects',
      'images_total',
      'pdfs_total',
    ]) {
      expect(sql, contains(key));
    }

    expect(sql, source_match.code('public.is_current_user_master_admin()'));
    expect(sql, source_match.code('from public, anon'));
    expect(sql, source_match.code('No object names, paths, file contents'));
    expect(repository, source_match.literal('get_master_storage_snapshot'));
    expect(repository, source_match.literal('storage'));
    expect(page, source_match.literal('ストレージ'));
    expect(page, source_match.literal('使用量 MB'));
    expect(page, source_match.literal('使用中バケット'));
  });

  test('Master storage snapshot does not return identifying storage fields', () {
    final sql = File(
      'supabase/migrations/20260930101000_add_master_storage_snapshot.sql',
    ).readAsStringSync();

    expect(sql, isNot(source_match.literal('object_name')));
    expect(sql, isNot(source_match.literal('bucket_id')));
    expect(sql, isNot(source_match.literal('company_id')));
    expect(sql, isNot(source_match.literal('user_id')));
  });
}

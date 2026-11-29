import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

String read(String path) => File(path).readAsStringSync();

void main() {
  test('site detail and edit expose the same registered fields', () {
    final page = read('lib/features/sites/site_detail_page.dart');

    for (final label in [
      '現場名',
      '取引先',
      '状態',
      '現場正式名称',
      '担当者',
      '現場責任者',
      '責任者電話番号',
      '現場住所',
      '最寄りの駅',
      '開始日',
      '終了日',
      '備考',
    ]) {
      expect(page, source_match.code(label));
    }

    expect(page, source_match.code("'customer_id': _customerId!"));
    expect(page, source_match.code("'manager_worker_id': _managerWorkerId ?? ''"));
    expect(page, source_match.code("'starts_at': _startDate.text.trim()"));
    expect(page, source_match.code("'ends_at': _endDate.text.trim()"));
    expect(page, isNot(source_match.code("controller: _creator")));
  });

  test('site customer edit uses registered trade companies', () {
    final repository = read('lib/features/sites/site_cloud_repository.dart');
    final page = read('lib/features/sites/site_detail_page.dart');

    expect(repository, source_match.code("loadCustomerTradeCompanies"));
    expect(repository, source_match.code("'trade_company_site_options61'"));
    expect(repository, source_match.code("role != 'customer' && role != 'both'"));
    expect(page, source_match.code('DropdownButtonFormField<String>('));
    expect(page, source_match.code("_tr('取引先', 'Client')"));
    expect(
      page,
      source_match.code('連携会社登録にある取引会社から選択してください'),
    );
  });

  test('site change approval accepts all unified persisted fields', () {
    final migration = read(
      'supabase/migrations/'
      '20261006133909_site_fields_and_trade_company_delete_integrity.sql',
    );

    for (final key in [
      "'name'",
      "'customer_id'",
      "'status'",
      "'formal_name'",
      "'manager_worker_id'",
      "'representative_name'",
      "'representative_phone'",
      "'address'",
      "'nearest_station'",
      "'starts_at'",
      "'ends_at'",
      "'notes'",
    ]) {
      expect(migration, source_match.code(key));
    }

    expect(
      migration,
      source_match.code("tc.trade_role in ('customer','both')"),
    );
    expect(migration, source_match.code('customer_id=case when values_to_set?'));
    expect(
      migration,
      source_match.code('manager_worker_id=case when values_to_set?'),
    );
  });

  test('trade company deletion blocks referenced business data', () {
    final repository =
        read('lib/features/companies/trade_company_repository.dart');
    final page = read('lib/features/companies/trade_company_page.dart');
    final migration = read(
      'supabase/migrations/'
      '20261006133909_site_fields_and_trade_company_delete_integrity.sql',
    );

    expect(repository, source_match.code("'delete_trade_company_checked'"));
    expect(repository, source_match.code("raw['deleted'] == true"));
    expect(page, source_match.code('final stillExists = _items.any'));
    expect(migration, source_match.code('この取引会社は現場で使用されているため削除できません'));
    expect(migration, source_match.code('この取引会社は請求書で使用されているため削除できません'));
    expect(migration, source_match.code('この協力会社は支払証明書で使用されているため削除できません'));
    expect(migration, source_match.code('この協力会社は従業員情報で使用されているため削除できません'));
    expect(migration, source_match.code('SKO連携中のため削除できません'));
  });
}

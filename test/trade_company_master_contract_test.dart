import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trade and subcontractor pages share one company master', () {
    final page = File(
      'lib/features/companies/trade_company_page.dart',
    ).readAsStringSync();
    final repo = File(
      'lib/features/companies/trade_company_repository.dart',
    ).readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(page, contains('TradeCompanyPageMode.customer'));
    expect(repo, contains('TradeCompanyPageMode { customer, subcontractor }'));
    expect(page, contains('SKO連携なしでも登録できます'));
    expect(repo, contains("rpc('trade_company_contact_workspace')"));
    expect(repo, contains("rpc('sync_trade_company_directory')"));
    expect(app, contains("key: 'trade_companies'"));
    expect(app, isNot(contains("key: 'subcontractors'")));
    expect(app, contains("case 'subcontractors':"));
    expect(app, contains("SkoLanguageController.tr('連携会社登録')"));
    expect(app, contains("case 'company_deliveries':"));
    expect(page, contains('onOpenDeliveries'));
    // The shared company master follows the explicit card, including viewers.
    expect(
      app,
      contains("if (_identity.can('can_view_card_trade_companies'))"),
    );
    final route = app.substring(
      app.indexOf("case 'trade_companies':"),
      app.indexOf("case 'trade_documents':"),
    );
    expect(route, contains("!_identity.can('can_view_card_trade_companies')"));
    expect(route, contains('_identity.companyId == null'));
    expect(
      route,
      contains('companyId: legacyOwnerCard ? null : _identity.companyId'),
    );
    expect(route, isNot(contains('if (_identity.isManagement)')));
  });

  test('company contract supports all requested calculation methods', () {
    final page = File(
      'lib/features/companies/trade_company_page.dart',
    ).readAsStringSync();
    final repo = File(
      'lib/features/companies/trade_company_repository.dart',
    ).readAsStringSync();

    for (final value in ['1日単価', '月単価', '平米単価', '平米数', '請負']) {
      expect(page, contains(value));
    }
    expect(repo, contains('dailyRateYen'));
    expect(repo, contains('monthlyRateYen'));
    expect(repo, contains('squareMeterUnitPriceYen'));
    expect(repo, contains('squareMeterQuantity'));
    expect(repo, contains('contractAmountYen'));
  });

  test(
    'company linking uses reciprocal approval and calculation source requires confirmation',
    () {
      final page = File(
        'lib/features/companies/trade_company_page.dart',
      ).readAsStringSync();
      final repo = File(
        'lib/features/companies/trade_company_repository.dart',
      ).readAsStringSync();

      final links = File(
        'lib/features/companies/company_link_page.dart',
      ).readAsStringSync();
      expect(page, contains('CompanyLinkPage'));
      expect(page, isNot(contains('確認して統合')));
      expect(links, contains('連携申請を送信しますか？'));
      expect(links, contains('連携を承認しますか？'));
      expect(page, contains('barrierDismissible: false'));
      expect(page, contains('管理現場の設定を使う'));
      expect(page, contains('取引会社の契約を使う'));
      expect(page, contains('協力会社の契約を使う'));
      expect(repo, contains("'request_trade_company_link'"));
      expect(repo, contains("'respond_trade_company_link'"));
      expect(repo, contains("'select_site_calculation_source'"));
    },
  );

  test('production trade company migrations are mirrored in repository', () {
    for (final path in [
      'supabase/migrations/20261004132001_add_trade_company_master_and_contract_sources.sql',
      'supabase/migrations/20261004132037_restrict_trade_company_master_to_rpc.sql',
      'supabase/migrations/20261004132201_add_trade_company_calculation_conflicts.sql',
      'supabase/migrations/20261004134247_sync_trade_company_directory_sources.sql',
      'supabase/migrations/20261004140858_apply_trade_company_calculation_source.sql',
      'supabase/migrations/20261004141035_refresh_outputs_after_trade_contract_change.sql',
      'supabase/migrations/20261004190642_fix_trade_company_subadmin_rpc_access.sql',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });
}

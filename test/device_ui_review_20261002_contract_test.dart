import 'package:flutter/material.dart';
import 'package:sk_works/features/home/home_card_metrics.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('device review home header and attention behavior are restored', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final home =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();

    expect(app, contains('_identity.companyName'));
    expect(app, contains('_identity.displayName'));
    expect(app, contains('now.year'));
    expect(app, contains("'背景・ヘッダー・フッター設定'"));

    expect(home, contains('AnimationController'));
    expect(home, contains('repeat(reverse: true)'));
    expect(home, contains("begin: 0.45"));
    expect(home, contains("'要対応'"));
  });

  test('three-column cards stay compact and four-column cards stay square', () {
    for (final width in [288.0, 358.0, 1280.0]) {
      final three = HomeCardMetrics(availableWidth: width, columns: 3, textScaler: TextScaler.noScaling);
      expect(three.height, lessThanOrEqualTo(three.tileWidth * 1.25));
      for (final scale in [1.0, 1.6]) {
        final four = HomeCardMetrics(availableWidth: width, columns: 4, textScaler: TextScaler.linear(scale));
        expect(four.height, four.tileWidth);
      }
    }
  });

  test('daily report uses the same home shortcut grid as management items', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final home =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();

    expect(app, contains("key: 'daily_report'"));
    expect(app, contains('HomeShortcut('));
    expect(home, contains('for (final shortcut in shortcuts)'));
    expect(home, isNot(contains("'日報の入力・サイン・印刷を確認'")));
  });

  test('all visible menu items can become home buttons and reorder by long press', () {
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(app, contains('this.homeEligible = true'));
    expect(app, contains('ReorderableListView.builder'));
    expect(app, contains('buildDefaultDragHandles: true'));
    expect(app, contains('onReorderItem: _reorderHomeAction'));
    expect(app, contains('長押しして上下へドラッグ'));
    expect(app, contains("SkoLanguageController.tr('背景・ヘッダー・フッター設定')"));
  });

  test('all route headers and root footer react to vertical scroll', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final chrome =
        File('lib/widgets/sko_scroll_chrome.dart').readAsStringSync();

    expect(app, contains('SkoGlobalScrollChrome'));
    expect(app, contains('valueListenable: _homeChromeVisible'));
    expect(app, isNot(contains('_chromeListener')));
    expect(app, isNot(contains('if (!chromeVisible) return const SizedBox.shrink()')));
    expect(app, contains('return SkoStableScrollChrome('));
    expect(app, contains('visible: chromeVisible'));
    expect(app, contains('child: NavigationBar('));

    expect(chrome, contains('NotificationListener<ScrollNotification>'));
    expect(chrome, contains('class SkoStableScrollChrome'));
    expect(chrome, contains('ExcludeSemantics('));
    expect(chrome, contains('IgnorePointer('));
    expect(chrome, contains('opacity: visible ? 1 : 0'));
    // Scroll thresholds and inertial updates are verified through actual
    // notifications in sko_scroll_chrome_direction_test and widget drags.
  });
  test('attendance linkage survives optional vehicle route lookup failures', () {
    final repository = File(
      'lib/features/attendance/attendance_verification_repository.dart',
    ).readAsStringSync();
    final grant = File(
      'supabase/migrations/'
      '20261002091236_fix_vehicle_route_rls_helper_execute.sql',
    ).readAsStringSync();

    expect(repository, contains("Map<String, dynamic>? selection"));
    expect(grant, contains('private.can_manage_vehicle_routes(uuid,text)'));
    expect(grant, contains('supabase_storage_admin'));
  });

  test('management map covers sites customers partners and workers in Google Maps', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final page = File('lib/features/sites/site_map_page.dart').readAsStringSync();
    final repository =
        File('lib/features/sites/site_map_repository.dart').readAsStringSync();
    final migration = File(
      'supabase/migrations/'
      '20261002091418_extend_site_map_management_directory.sql',
    ).readAsStringSync();

    expect(app, contains("case 'site_map':"));
    expect(app, contains("_nestedActionKeys.contains('site_map')"));
    expect(app, isNot(contains("key: 'site_map'")));
    expect(File('lib/features/sites/admin_site_financial_page.dart').readAsStringSync(), contains("label: '現場マップ'"));
    expect(page, contains("'www.google.com'"));
    expect(page, contains("'/maps/search/'"));
    expect(page, contains("'取引会社'"));
    expect(page, contains("'協力会社'"));
    expect(page, contains("'最新の打刻位置'"));
    expect(repository, contains("final legacyCustomers = rows('customers')"));
    expect(repository, contains("final legacyPartners = rows('partners')"));
    expect(repository, contains("TradePurposeSelectors61("));
    expect(repository, contains("read('trade_company_map_contacts61')"));
    expect(repository, contains("customers: customers"));
    expect(repository, contains("partners: partners"));
    expect(migration, contains("'customers',v_customers"));
    expect(migration, contains("'partners',v_partners"));
  });
}

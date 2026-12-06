import 'support/source_contract_matchers.dart' as source_match;
import 'package:flutter/material.dart';
import 'package:sk_works/features/home/home_card_metrics.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('device review home header and attention behavior are restored', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final home = File(
      'lib/features/home/friendly_home_content.dart',
    ).readAsStringSync();

    expect(app, source_match.code('_identity.companyName'));
    expect(app, source_match.code('_identity.displayName'));
    expect(app, source_match.code('now.year'));
    expect(app, source_match.code("'背景・ヘッダー・フッター設定'"));

    expect(home, source_match.code('HomeInformationCard('));
    expect(home, source_match.code('widget.attention.unresolvedCount'));
    expect(home, source_match.code('Icons.notifications_active_outlined'));
    expect(home, source_match.code("'要対応'"));
  });

  test('three-column cards stay compact and four-column cards stay square', () {
    for (final width in [288.0, 358.0, 1280.0]) {
      final three = HomeCardMetrics(
        availableWidth: width,
        columns: 3,
        textScaler: TextScaler.noScaling,
      );
      expect(three.height, lessThanOrEqualTo(three.tileWidth * 1.25));
      for (final scale in [1.0, 1.6]) {
        final four = HomeCardMetrics(
          availableWidth: width,
          columns: 4,
          textScaler: TextScaler.linear(scale),
        );
        expect(four.height, four.tileWidth);
      }
    }
  });

  test('daily report uses the same home shortcut grid as management items', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final home = File(
      'lib/features/home/friendly_home_content.dart',
    ).readAsStringSync();

    expect(app, source_match.code("key: 'daily_report'"));
    expect(app, source_match.code('HomeShortcut('));
    expect(home, source_match.code('for (final shortcut in shortcuts)'));
    expect(home, isNot(source_match.code("'日報の入力・サイン・印刷を確認'")));
  });

  test(
    'all visible menu items can become home buttons and reorder by long press',
    () {
      final app = File('lib/app_v2.dart').readAsStringSync();

      expect(app, source_match.code('this.homeEligible = true'));
      expect(app, source_match.code('ReorderableListView.builder'));
      expect(app, source_match.code('buildDefaultDragHandles: true'));
      expect(app, source_match.code('onReorderItem: _reorderHomeAction'));
      expect(app, source_match.code('長押しして上下へドラッグ'));
      expect(
        app,
        source_match.code("SkoLanguageController.tr('背景・ヘッダー・フッター設定')"),
      );
    },
  );

  test('all route headers and root footer react to vertical scroll', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final chrome = File(
      'lib/widgets/sko_scroll_chrome.dart',
    ).readAsStringSync();

    expect(app, source_match.code('SkoGlobalScrollChrome'));
    expect(app, source_match.code('valueListenable: _homeChromeVisible'));
    expect(app, isNot(source_match.code('_chromeListener')));
    expect(
      app,
      isNot(
        source_match.code('if (!chromeVisible) return const SizedBox.shrink()'),
      ),
    );
    expect(app, source_match.code('return SkoStableScrollChrome('));
    expect(app, source_match.code('visible: chromeVisible'));
    expect(app, source_match.code('child: NavigationBar('));

    expect(
      chrome,
      source_match.code('NotificationListener<ScrollNotification>'),
    );
    expect(chrome, source_match.code('class SkoStableScrollChrome'));
    expect(chrome, source_match.code('ExcludeSemantics('));
    expect(chrome, source_match.code('IgnorePointer('));
    expect(chrome, source_match.code('opacity: visible ? 1 : 0'));
    // Scroll thresholds and inertial updates are verified through actual
    // notifications in sko_scroll_chrome_direction_test and widget drags.
  });
  test(
    'attendance linkage survives optional vehicle route lookup failures',
    () {
      final repository = File(
        'lib/features/attendance/attendance_verification_repository.dart',
      ).readAsStringSync();
      final grant = File(
        'supabase/migrations/'
        '20261002091236_fix_vehicle_route_rls_helper_execute.sql',
      ).readAsStringSync();

      expect(repository, source_match.code("Map<String, dynamic>? selection"));
      expect(
        grant,
        source_match.code('private.can_manage_vehicle_routes(uuid,text)'),
      );
      expect(grant, source_match.code('supabase_storage_admin'));
    },
  );

  test(
    'management map covers sites customers partners and workers in Google Maps',
    () {
      final app = File('lib/app_v2.dart').readAsStringSync();
      final page = File(
        'lib/features/sites/site_map_page.dart',
      ).readAsStringSync();
      final repository = File(
        'lib/features/sites/site_map_repository.dart',
      ).readAsStringSync();
      final migration = File(
        'supabase/migrations/'
        '20261002091418_extend_site_map_management_directory.sql',
      ).readAsStringSync();

      expect(app, source_match.code("case 'site_map':"));
      expect(app, source_match.code("_nestedActionKeys.contains('site_map')"));
      expect(app, isNot(source_match.code("key: 'site_map'")));
      expect(
        File(
          'lib/features/sites/admin_site_financial_page.dart',
        ).readAsStringSync(),
        source_match.code("label: '現場マップ'"),
      );
      expect(page, source_match.code("'www.google.com'"));
      expect(page, source_match.code("'/maps/search/'"));
      expect(page, source_match.code("'取引会社'"));
      expect(page, source_match.code("'協力会社'"));
      expect(page, source_match.code("'最新の打刻位置'"));
      expect(
        repository,
        source_match.code("final legacyCustomers = rows('customers')"),
      );
      expect(
        repository,
        source_match.code("final legacyPartners = rows('partners')"),
      );
      expect(repository, source_match.code("TradePurposeSelectors61("));
      expect(
        repository,
        source_match.code("read('trade_company_map_contacts61')"),
      );
      expect(repository, source_match.code("customers: customers"));
      expect(repository, source_match.code("partners: partners"));
      expect(migration, source_match.code("'customers',v_customers"));
      expect(migration, source_match.code("'partners',v_partners"));
    },
  );
}

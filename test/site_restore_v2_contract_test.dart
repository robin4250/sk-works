import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('site restore uses production v2 approval and photo contracts', () {
    final repository = File(
      'lib/features/sites/site_cloud_repository.dart',
    ).readAsStringSync();
    final model = File('lib/features/sites/site_page.dart').readAsStringSync();
    final detail = File(
      'lib/features/sites/site_detail_page.dart',
    ).readAsStringSync();
    final cloud = File(
      'lib/features/sites/site_cloud_page.dart',
    ).readAsStringSync();
    final siteMap = File(
      'lib/features/sites/site_map_page.dart',
    ).readAsStringSync();
    final siteMapRepo = File(
      'lib/features/sites/site_map_repository.dart',
    ).readAsStringSync();
    final siteMapSql = File(
      'supabase/migrations/20261001220418_add_site_map_workspace.sql',
    ).readAsStringSync();

    expect(repository, source_match.code("rpc('site_directory_rows_v2')"));
    expect(repository, source_match.code("rpc('site_directory_metadata')"));
    expect(repository, source_match.code("site_information_request"));
    expect(repository, source_match.code("site_photo_request"));
    expect(repository, source_match.code('loadSiteShareTargets'));
    expect(repository, source_match.code('sendSiteShare'));
    expect(repository, source_match.code("from('site_entrance_photos')"));
    expect(repository, source_match.code("from('site-entrance-photos')"));
    expect(model, source_match.code('nearestStation'));
    expect(model, source_match.code('representativeName'));
    expect(model, source_match.code('representativePhone'));
    expect(model, source_match.code('creatorName'));
    expect(model, source_match.code('createdAt'));
    expect(model, source_match.code('updatedAt'));
    expect(detail, source_match.code("'下請け会社・取引会社に共有'"));
    expect(detail, source_match.code("'編集／登録'"));
    expect(detail, source_match.code("'現場住所'"));
    expect(detail, source_match.code("'最寄りの駅'"));
    expect(detail, source_match.code("'現場責任者'"));
    expect(detail, source_match.code("'責任者電話番号'"));
    expect(detail, source_match.code("'登録者の社員情報'"));
    expect(detail, source_match.code("'登録日:"));
    expect(detail, source_match.code("'最終更新日:"));
    expect(detail, source_match.code("Uri.https('www.google.com'"));
    expect(detail, source_match.code("'/maps/search/'"));
    expect(detail, source_match.code("scheme: 'tel'"));
    expect(detail, source_match.code("'確定して申請'"));
    expect(detail, source_match.code("for (var slot = 1; slot <= 3; slot++)"));
    expect(detail, source_match.code("'カメラで撮影'"));
    expect(detail, source_match.code("'写真ライブラリから選択'"));
    expect(detail, source_match.code('ImageSource.gallery'));
    expect(detail, source_match.code('InteractiveViewer'));
    expect(detail, source_match.code("tooltip: _tr('写真を変更', 'Change Photo')"));
    expect(
      detail,
      source_match.code(
        "SkoLanguageController.isEnglish ? 'Site Photo \$slot' : SkoLanguageController.trParams('現場写真{value0}', {'value0': slot})",
      ),
    );
    expect(detail, source_match.code("'formal_name'"));
    expect(detail, source_match.code("'nearest_station'"));
    expect(detail, source_match.code("'representative_name'"));
    expect(detail, source_match.code("'representative_phone'"));
    expect(cloud, source_match.code("'現場名・取引先・担当者・住所・最寄駅で検索'"));
    expect(cloud, source_match.code('SiteDetailPage('));
    expect(cloud, source_match.code("key: const ValueKey('site_map')"));
    expect(cloud, source_match.code("key: const ValueKey('site_register')"));
    expect(cloud, source_match.code('SiteMapPage()'));
    expect(siteMap, source_match.code("'全従業員の自宅'"));
    expect(siteMap, source_match.code("'自宅（本人）'"));
    expect(siteMap, source_match.code("'現場マップ'"));
    expect(siteMap, source_match.code("'最新の打刻位置'"));
    expect(siteMapRepo, source_match.code("rpc('site_map_workspace')"));
    expect(
      siteMapSql,
      source_match.code("v_role in ('owner','admin','manager')"),
    );
    expect(siteMapSql, source_match.code('a.worker_id=v_worker'));
  });
}

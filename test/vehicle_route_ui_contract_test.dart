import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('vehicle and route UI matches restored registration specification', () {
    final page = File(
      'lib/features/operations/vehicle_route_page.dart',
    ).readAsStringSync();
    final vehicleEditor = File(
      'lib/features/operations/vehicle_editor_page.dart',
    ).readAsStringSync();
    final routeEditor = File(
      'lib/features/operations/route_editor_page.dart',
    ).readAsStringSync();
    final repository = File(
      'lib/features/operations/vehicle_route_repository.dart',
    ).readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(page, source_match.literal('車両を登録'));
    expect(page, source_match.literal('ルートを登録'));
    expect(page, source_match.literal('休止する'));
    expect(vehicleEditor, source_match.literal('表示名'));
    expect(vehicleEditor, source_match.literal('車両番号'));
    expect(vehicleEditor, source_match.literal('走行距離'));
    expect(vehicleEditor, source_match.literal('保管場所（駐車場の住所）'));
    expect(vehicleEditor, source_match.literal('車検証'));
    expect(vehicleEditor, source_match.literal('自賠責保険'));
    expect(vehicleEditor, source_match.literal('任意保険証書'));
    expect(routeEditor, source_match.literal('ルート名'));
    expect(routeEditor, source_match.literal('登録済み地点から選択'));
    expect(routeEditor, source_match.code("'現場："));
    expect(routeEditor, source_match.code("'取引会社："));
    expect(routeEditor, source_match.code("'下請け会社："));
    expect(routeEditor, source_match.code("'駐車場："));
    expect(routeEditor, source_match.literal('住所'));
    expect(routeEditor, source_match.literal('地点を追加'));
    expect(routeEditor, source_match.literal('備考'));
    expect(routeEditor, isNot(source_match.literal('運転者')));
    expect(routeEditor, isNot(source_match.literal('運行日（YYYY-MM-DD）')));

    expect(repository, source_match.code("from('sites')"));
    expect(repository, source_match.code("rpc('site_map_workspace')"));
    expect(repository, source_match.code("'customers': rows('customers')"));
    expect(repository, source_match.code("'partners': rows('partners')"));
    expect(repository, source_match.literal('storage_address'));
    expect(
      File(
        'tool/staged_member_vehicle_writer60.sql.review-only',
      ).readAsStringSync(),
      contains('source_kind'),
    );
    expect(repository, source_match.code("_writer.save('route'"));
    expect(repository, source_match.code('setVehicleActive'));
    expect(repository, source_match.code('setRouteActive'));
    expect(
      repository,
      source_match.code("_writer.save('route', id, {'is_active': active})"),
    );
    expect(
      File(
        'tool/staged_member_vehicle_writer60.sql.review-only',
      ).readAsStringSync(),
      contains('delete from public.route_stops'),
    );
    expect(app, source_match.code("key: 'vehicle_routes'"));
    expect(
      app,
      source_match.code(
        "page = VehicleRoutePage(companyId: _identity.companyId, legacyOwner: legacyOwnerCard)",
      ),
    );
  });
}

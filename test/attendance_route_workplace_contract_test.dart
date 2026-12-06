import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('attendance workplace is mutually exclusive site or route', () {
    final home = File(
      'lib/features/home/friendly_home_content.dart',
    ).readAsStringSync();
    final methodVehicle = File(
      'lib/features/attendance/attendance_selection_page.dart',
    ).readAsStringSync();
    final workplace = File(
      'lib/features/attendance/work_destination_selection_page.dart',
    ).readAsStringSync();
    final attendanceRepo = File(
      'lib/features/attendance/attendance_verification_repository.dart',
    ).readAsStringSync();
    final vehicleRepo = File(
      'lib/features/operations/vehicle_route_repository.dart',
    ).readAsStringSync();
    final selectionPage = File(
      'lib/features/operations/vehicle_route_selection_page.dart',
    ).readAsStringSync();

    expect(
      workplace,
      source_match.code("child: Text(SkoLanguageController.tr('未登録'))"),
    );
    expect(
      home,
      source_match.code("status.siteName?.trim().isNotEmpty == true"),
    );
    expect(home, source_match.code("'選択中の現場："));
    expect(home, source_match.code("'選択中のルート："));
    expect(attendanceRepo, source_match.code("'route_assignment_id': null"));
    expect(vehicleRepo, source_match.code("'site_id': null"));
    expect(vehicleRepo, source_match.code('saveTodayVehicleSelection'));
    expect(vehicleRepo, source_match.code('saveTodayRouteSelection'));
    expect(
      selectionPage,
      source_match.code('enum VehicleRouteSelectionMode { vehicle, route }'),
    );
    expect(
      selectionPage,
      source_match.code('VehicleRouteSelectionMode.vehicle'),
    );
    expect(selectionPage, source_match.literal('車両を使わない'));
    expect(selectionPage, source_match.literal('ルートを使わない'));
    expect(
      attendanceRepo,
      source_match.literal('save_my_route_attendance_selection'),
    );
    expect(workplace, source_match.code('固定の1つの現場'));
    expect(workplace, source_match.code('複数の現場を回るルート'));
    expect(methodVehicle, source_match.literal('出勤方法と車両を選択'));
    expect(methodVehicle, source_match.literal('車両（任意）'));
    expect(vehicleRepo, source_match.code('saveTodayVehicleSelection'));
    expect(vehicleRepo, source_match.code('saveTodayRouteSelection'));
  });

  test('route gps auto attendance uses registered route stop coordinates', () {
    final routeEditor = File(
      'lib/features/operations/route_editor_page.dart',
    ).readAsStringSync();
    final routeRepo = File(
      'lib/features/operations/vehicle_route_repository.dart',
    ).readAsStringSync();
    final writer = File(
      'supabase/migrations/20261002125010_enable_route_gps_auto_attendance.sql',
    ).readAsStringSync();
    final migration = File(
      'supabase/migrations/'
      '20261002125010_enable_route_gps_auto_attendance.sql',
    ).readAsStringSync();

    expect(routeEditor, source_match.literal('GPS基準位置 登録済み'));
    expect(routeEditor, source_match.literal('現在地を登録'));
    expect(routeRepo, source_match.code('stops: stops'));
    expect(writer, contains("rs.latitude"));
    expect(writer, contains("rs.longitude"));
    expect(migration, source_match.literal('route_location_missing'));
    expect(migration, source_match.code('from public.route_stops rs'));
    expect(migration, source_match.code('order by ('));
    expect(migration, source_match.literal('GPS自動出勤：'));
  });
}

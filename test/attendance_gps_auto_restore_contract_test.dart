import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('top attendance selection saves and returns to home', () {
    final page = File(
      'lib/features/attendance/attendance_selection_page.dart',
    ).readAsStringSync();
    final workplace = File(
      'lib/features/attendance/work_destination_selection_page.dart',
    ).readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(page, source_match.literal('出勤方法と車両を選択'));
    expect(page, source_match.code("labelText: SkoLanguageController.tr('出勤方法')"));
    expect(page, source_match.code("labelText: SkoLanguageController.tr('車両（任意）')"));
    expect(page, source_match.literal('確定して保存'));
    expect(page, source_match.code("mode: _mode"));
    expect(workplace, source_match.literal('現場の選択'));
    expect(workplace, source_match.code("labelText: SkoLanguageController.tr('固定の1現場')"));
    expect(workplace, source_match.code("labelText: SkoLanguageController.tr('複数現場のルート')"));
    expect(app, source_match.code("case 'attendance_method_vehicle':"));
    expect(app, source_match.code("case 'workplace_select':"));
    expect(app, source_match.code('AttendanceSelectionPage()'));
    expect(app, source_match.code('WorkDestinationSelectionPage()'));
  });

  test('clock-in page follows requested field order and keeps recent confirmations', () {
    final page = File(
      'lib/features/attendance/attendance_verification_page.dart',
    ).readAsStringSync();

    // The site field is a reusable widget; check its position in the form,
    // rather than the label in the widget's declaration above the page.
    final formCode = source_match.normalizedCode(page);
    final modeField = formCode.indexOf(source_match.normalizedCode(
        "labelText: SkoLanguageController.tr('出勤方法')"));
    final siteField = formCode.indexOf('AttendanceDestinationSiteField(', modeField);
    final vehicleField = formCode.indexOf(source_match.normalizedCode("label: '車両'"));
    final routeField = formCode.indexOf(source_match.normalizedCode("label: 'ルート'"));
    final memoField = formCode.indexOf(source_match.normalizedCode(
        "labelText: SkoLanguageController.tr('メモ')"));
    expect(modeField, greaterThanOrEqualTo(0));
    expect(siteField, greaterThan(modeField));
    expect(siteField, lessThan(vehicleField));
    expect(vehicleField, lessThan(routeField));
    expect(routeField, lessThan(memoField));
    expect(page, source_match.literal('出勤を確定'));
    expect(page, source_match.literal('最近の確認'));
  });

  test('GPS auto attendance stores weekdays time and background location contract', () {
    final dialog = File(
      'lib/features/attendance/gps_auto_schedule_dialog.dart',
    ).readAsStringSync();
    final service = File(
      'lib/features/attendance/gps_auto_attendance_service.dart',
    ).readAsStringSync();
    final repo = File(
      'lib/features/attendance/attendance_verification_repository.dart',
    ).readAsStringSync();
    final ios = File('tool/prepare_ios.sh').readAsStringSync();

    expect(dialog, source_match.literal('GPS自動出勤の曜日と取得時間'));
    expect(dialog, source_match.literal('GPS取得時間'));
    expect(dialog, source_match.code('LocationPermission.always'));
    expect(service, source_match.code('AppleSettings('));
    expect(service, source_match.code('allowBackgroundLocationUpdates: true'));
    expect(service, source_match.code('Geolocator.getPositionStream'));
    expect(repo, source_match.literal('attempt_gps_auto_attendance'));
    expect(repo, source_match.literal('save_my_attendance_selection'));
    expect(ios, source_match.code('NSLocationAlwaysAndWhenInUseUsageDescription'));
    expect(ios, source_match.code('background_modes.append("location")'));
  });

  test('location photo never keeps GPS auto background schedule enabled', () {
    final confirmPage = File(
      'lib/features/attendance/attendance_verification_page.dart',
    ).readAsStringSync();
    final selectionPage = File(
      'lib/features/attendance/attendance_selection_page.dart',
    ).readAsStringSync();
    final sql = File(
      'supabase/migrations/'
      '20261002004813_separate_gps_auto_from_location_photo.sql',
    ).readAsStringSync();

    expect(confirmPage, source_match.code('位置情報＋写真（確定時のみ）'));
    expect(selectionPage, source_match.code('位置情報＋写真（確定時のみ）'));
    expect(confirmPage, source_match.code('GpsAutoAttendanceService.instance.refresh()'));
    expect(sql, source_match.code("if v_mode='gps_auto' then"));
    expect(sql, source_match.code('set enabled=false'));
  });

  test('location photo evidence links to and displays beside daily report', () {
    final repo = File(
      'lib/features/daily_reports/daily_report_repository.dart',
    ).readAsStringSync();
    final page = File(
      'lib/features/daily_reports/daily_report_page.dart',
    ).readAsStringSync();

    expect(repo, source_match.literal('link_daily_report_attendance_evidence'));
    expect(repo, source_match.code('loadAttendanceEvidence'));
    expect(page, source_match.literal('勤怠・現場記録'));
    expect(page, source_match.literal('勤怠・現場記録一覧'));
    expect(page, source_match.code('InteractiveViewer'));
  });

  test('Japan timezone is explicit for daily selection and evidence linking', () {
    final sql = File(
      'supabase/migrations/'
      '20261002004444_fix_attendance_selection_japan_timezone.sql',
    ).readAsStringSync();
    expect(sql, source_match.code("at time zone 'Asia/Tokyo'"));
    expect(sql, source_match.code("v_today:=(now() at time zone v_timezone)::date"));
  });
}

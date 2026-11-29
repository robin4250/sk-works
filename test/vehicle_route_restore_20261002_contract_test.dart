import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('vehicle registration matches restored specification', () {
    final page = File(
      'lib/features/operations/vehicle_editor_page.dart',
    ).readAsStringSync();
    final repository = File(
      'lib/features/operations/vehicle_route_repository.dart',
    ).readAsStringSync();

    expect(page, source_match.literal('表示名'));
    expect(page, source_match.literal('車両番号'));
    expect(page, source_match.literal('走行距離'));
    expect(page, source_match.literal('車検証'));
    expect(page, source_match.literal('自賠責保険'));
    expect(page, source_match.literal('任意保険証書'));
    expect(page, source_match.code('ImageSource.camera'));
    expect(page, source_match.literal('pdf'));
    expect(page, source_match.code('書類は車両登録後に追加しても大丈夫です'));
    expect(page, source_match.code('未登録書類は後から追加できます'));
    expect(repository, source_match.literal('vehicle-documents'));
    expect(repository, source_match.literal('odometer_km'));
    expect(
      repository,
      source_match.literal('notify_missing_vehicle_documents'),
    );
  });

  test('route editor supports unlimited site or address stops', () {
    final page = File(
      'lib/features/operations/route_editor_page.dart',
    ).readAsStringSync();
    final repository = File(
      'lib/features/operations/vehicle_route_repository.dart',
    ).readAsStringSync();

    expect(page, source_match.literal('ルート名'));
    expect(page, source_match.literal('登録済み地点から選択'));
    expect(page, source_match.code("'現場："));
    expect(page, source_match.code("'取引会社："));
    expect(page, source_match.code("'下請け会社："));
    expect(page, source_match.code("'駐車場："));
    expect(page, source_match.literal('住所'));
    expect(page, source_match.literal('地点を追加'));
    expect(page, source_match.literal('備考'));
    expect(repository, source_match.code("_writer.save('route'"));
    expect(repository, source_match.literal('stop_order'));
    expect(
      File(
        'tool/staged_member_vehicle_writer60.sql.review-only',
      ).readAsStringSync(),
      contains('source_kind'),
    );
    expect(repository, source_match.literal('storage_address'));
    expect(page, isNot(source_match.literal('運行日（YYYY-MM-DD）')));
    expect(page, isNot(source_match.literal('運転者')));
  });

  test('home daily report separates optional vehicle from workplace route', () {
    final home = File(
      'lib/features/home/friendly_home_content.dart',
    ).readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();
    final selection = File(
      'lib/features/operations/vehicle_route_selection_page.dart',
    ).readAsStringSync();

    expect(home, source_match.literal('現場の選択（1現場／複数現場）'));
    expect(home, source_match.literal('出勤方法と車両を選択'));
    expect(home, source_match.code('選択中の車両：'));
    expect(home, source_match.code('選択中のルート：'));
    expect(home, source_match.code("moduleEnabled('vehicle_routes')"));
    expect(
      selection,
      source_match.code('enum VehicleRouteSelectionMode { vehicle, route }'),
    );
    expect(selection, source_match.code('VehicleRouteSelectionMode.vehicle'));
    expect(selection, source_match.literal('車両を使わない'));
    expect(selection, source_match.literal('ルートを使わない'));
    expect(app, source_match.code("case 'workplace_select':"));
    expect(app, source_match.code("case 'attendance_method_vehicle':"));
  });

  test('attendance and daily report carry vehicle route and odometer', () {
    final attendance = File(
      'lib/features/attendance/attendance_verification_repository.dart',
    ).readAsStringSync();
    final reportRepo = File(
      'lib/features/daily_reports/daily_report_repository.dart',
    ).readAsStringSync();
    final reportPage = File(
      'lib/features/daily_reports/daily_report_page.dart',
    ).readAsStringSync();
    final pdf = File(
      'lib/features/daily_reports/daily_report_pdf_service.dart',
    ).readAsStringSync();
    final ocr = File(
      'lib/features/operations/odometer_text_recognition_engine.dart',
    ).readAsStringSync();

    expect(attendance, source_match.literal('vehicle_id'));
    expect(attendance, source_match.literal('route_assignment_id'));
    expect(reportRepo, source_match.literal('save_daily_report_vehicle_usage'));
    expect(reportPage, source_match.literal('メーターを撮影して読取'));
    expect(reportPage, source_match.literal('再撮影'));
    expect(reportPage, source_match.literal('この数値を登録'));
    expect(
      pdf,
      source_match.code(
        "SkoLanguageController.tr('車両') + ' ' + worker.vehicleName!",
      ),
    );
    expect(
      pdf,
      source_match.code(
        "SkoLanguageController.tr('ルート') + ' ' + worker.routeName!",
      ),
    );
    expect(
      pdf,
      source_match.code(
        "SkoLanguageController.tr('走行') + ' ' + _number(worker.odometerKm!) + 'km'",
      ),
    );
    expect(ocr, source_match.code('TextRecognizer'));
    expect(ocr, source_match.code('TextRecognitionScript.latin'));
  });

  test('vehicle route management is restricted to management roles', () {
    final sql = File(
      'supabase/migrations/'
      '20261001232917_restrict_vehicle_route_management_to_management_roles.sql',
    ).readAsStringSync();
    expect(
      sql,
      source_match.code("cm.role::text in ('owner','admin','manager')"),
    );
  });
}

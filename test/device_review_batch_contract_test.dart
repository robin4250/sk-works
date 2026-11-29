import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';

void main() {
  test('device review fixes stay wired for TestFlight candidate', () {
    final employeePreview = File(
      'lib/features/people/employee_personnel_print_page.dart',
    ).readAsStringSync();
    final attendance = File(
      'lib/features/attendance/worker_attendance_sheet_page.dart',
    ).readAsStringSync();
    final attendancePdf = File(
      'lib/features/attendance/attendance_pdf_service.dart',
    ).readAsStringSync();
    final chat = File(
      'lib/features/chat/chat_cloud_page.dart',
    ).readAsStringSync();
    final map = File(
      'lib/features/sites/site_map_page.dart',
    ).readAsStringSync();
    final prepareIos = File('tool/prepare_ios.sh').readAsStringSync();
    final sitesPage = File(
      'lib/features/sites/site_cloud_page.dart',
    ).readAsStringSync();
    final app = File(
      'lib/app_v2.dart',
    ).readAsStringSync();
    final attendanceRepository = File(
      'lib/features/attendance/worker_attendance_sheet_repository.dart',
    ).readAsStringSync();
    final report = File(
      'lib/features/daily_reports/daily_report_page.dart',
    ).readAsStringSync();
    final reportPdf = File(
      'lib/features/daily_reports/daily_report_pdf_service.dart',
    ).readAsStringSync();
    final reportRepository = File(
      'lib/features/daily_reports/daily_report_repository.dart',
    ).readAsStringSync();
    final companyData = File(
      'lib/features/people/company_submitted_documents_page.dart',
    ).readAsStringSync();
    final profile = File(
      'lib/features/profile/profile_page.dart',
    ).readAsStringSync();
    final profileRepository = File(
      'lib/features/profile/profile_repository.dart',
    ).readAsStringSync();
    final home = File(
      'lib/features/home/friendly_home_content.dart',
    ).readAsStringSync();

    expect(employeePreview, source_match.code('InteractiveViewer'));
    expect(employeePreview, source_match.code('maxScale: 5'));

    expect(
      WorkerAttendanceDay(date: DateTime(2026, 10, 26),
        allowanceUnits: const {'自由記入手当': '時間'})
          .allowanceDisplayText('自由記入手当'),
      '自由記入手当1時間',
    );
    expect(attendance, source_match.code('if (data.overtimeHours > 0)'));
    expect(attendancePdf, source_match.code('_hoursCell'));
    expect(attendancePdf, source_match.code('_summaryText'));
    expect(attendanceRepository, source_match.code("rpc('my_attendance_allowance_units')"));

    expect(chat, source_match.code('reverse: true'));
    expect(chat, source_match.code('_chatTabButton'));
    expect(chat, source_match.code('backgroundColor: Colors.transparent'));
    expect(chat, source_match.code('surfaceTintColor: Colors.transparent'));
    expect(chat, isNot(source_match.code('SingleChildScrollView(\n        scrollDirection: Axis.horizontal')));

    expect(map, source_match.code("MethodChannel('sko.multi_pin_map')"));
    expect(map, source_match.code('allowEmployeeHomes'));
    expect(map, source_match.code("Only other employees' homes are restricted by allowEmployeeHomes"));
    expect(map, source_match.code("if (_layers.contains(_MapLayer.home) && data.home != null)"));
    expect(map, source_match.code("if (data.home != null) ...["));
    expect(map, source_match.code('選択地点を複数ピンで地図表示'));
    expect(sitesPage, source_match.code('const GeneralSiteMapPage()'));
    expect(sitesPage, source_match.code("SkoLanguageController.tr('現場データ')"));
    expect(sitesPage, source_match.code("SkoLanguageController.tr('現場登録')"));
    expect(sitesPage, source_match.code("SkoLanguageController.tr('現場マップ')"));
    expect(sitesPage, source_match.code("controlKey: 'site_map'"));
    expect(sitesPage, source_match.code("controlKey: 'site_register'"));
    expect(RegExp(r'child: SiteCompactAction\(').allMatches(sitesPage), hasLength(2));
    expect(sitesPage, source_match.code('floatingActionButton: Padding('));
    expect(sitesPage, source_match.code('padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)'));
    expect(sitesPage, source_match.code('FloatingActionButtonLocation.centerFloat'));
    expect(sitesPage, source_match.code('width: MediaQuery.sizeOf(context).width - 32'));
    expect(sitesPage, source_match.code('Expanded('));
    expect(map, source_match.code("title: Text(SkoLanguageController.tr(widget.title))"));
    expect(app, source_match.code('const AdminSiteMapPage()'));
    expect(prepareIos, source_match.code('import MapKit'));
    expect(prepareIos, source_match.code('MKMarkerAnnotationView'));
    expect(prepareIos, source_match.code('showAnnotations'));
    expect(prepareIos, source_match.code('let fallbackLat = number(raw["latitude"])'));
    expect(prepareIos, source_match.code('if !address.isEmpty'));
    expect(prepareIos, source_match.code('geocodeAddressString(address)'));
    expect(prepareIos, source_match.code('registrar(forPlugin: "SkoMultiPinMap")'));
    expect(prepareIos, source_match.code('connectedScenes'));
    expect(prepareIos, source_match.code('isKeyWindow'));
    expect(prepareIos, isNot(source_match.code('if let controller = window?.rootViewController')));
    expect(map, source_match.code('on MissingPluginException'));

    expect(reportPdf, source_match.literal('報告者サイン'));
    expect(reportPdf, source_match.literal('責任者サイン'));
    expect(reportPdf, source_match.code("if (totalNight > 0) MapEntry(SkoLanguageController.tr('夜間')"));
    expect(reportPdf, source_match.code('allowanceCounts[label] ='));
    expect(reportPdf, source_match.code('MapEntry(entry.key, entry.value.toString())'));
    expect(report, source_match.literal('現場／ルート'));
    expect(report, source_match.code('initialRouteAssignmentId'));
    expect(reportRepository, source_match.code("rpc(\n      'daily_report_clocked_in_destinations'"));
    expect(reportRepository, source_match.literal('save_daily_report_destination_draft'));
    expect(reportRepository, source_match.literal('save_daily_report_signature'));
    expect(reportRepository, source_match.code('route_assignment_id'));

    expect(companyData, source_match.code("title: Text(SkoLanguageController.tr('会社データ'))"));
    expect(companyData, source_match.literal('法人番号（任意・13桁、個人事業主は空欄）'));
    expect(companyData, source_match.literal('会社FAX番号'));
    expect(companyData, source_match.literal('銀行名'));
    expect(companyData, source_match.literal('支店名'));
    expect(companyData, source_match.literal('口座番号'));
    expect(companyData, source_match.literal('口座名義'));
    expect(companyData, source_match.literal('カメラで撮影'));
    expect(companyData, source_match.literal('写真ライブラリから選択'));

    expect(profile, source_match.literal('個人SKO ID'));
    expect(profileRepository, source_match.literal('change_personal_sko_id'));
    expect(home, source_match.literal('本日の出勤'));
    expect(home, source_match.code('LongPressDraggable<String>'));
    expect(home, source_match.code('DragTarget<String>'));
    expect(home, source_match.code('onReorderAction'));
    final todayIndex = home.indexOf("'本日の出勤'");
    expect(
      home.substring(todayIndex, todayIndex + 280),
      source_match.code('titleMedium'),
    );
  });
}


import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('attendance list opens worker selector and supports batch printing', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final list = File(
      'lib/features/attendance/attendance_worker_list_page.dart',
    ).readAsStringSync();
    final sheet = File(
      'lib/features/attendance/worker_attendance_sheet_page.dart',
    ).readAsStringSync();
    final pdf =
        File('lib/features/attendance/attendance_pdf_service.dart')
            .readAsStringSync();

    expect(app, source_match.code("key: 'attendance_list'"));
    final protectedRoutes = File('lib/features/attendance/attendance_protected_routes.dart').readAsStringSync();
    expect(app, source_match.code('builder: (_) => attendanceWorkerListDestination('));
    expect(protectedRoutes, source_match.code('SecondaryProtectedPage('));
    expect(protectedRoutes, source_match.code('child: AttendanceWorkerListPage('));
    expect(app, isNot(source_match.code('builder: (_) => AttendanceWorkerListPage(')));
    expect(app, source_match.code("? () => _openHomeAction('attendance_management')"));
    expect(list, source_match.code('RelatedActionFooter('));
    expect(list, source_match.literal('出勤表一覧'));
    expect(list, source_match.literal('全社員の出勤表をまとめて印刷'));
    expect(list, source_match.code('WorkerAttendanceSheetPage('));
    expect(list, source_match.code('workerId: worker.id'));
    expect(list, source_match.code('AttendancePdfService.printWorkers'));
    expect(sheet, source_match.code('this.workerId'));
    expect(sheet, source_match.code('this.initialMonth'));
    expect(pdf, source_match.code('printWorkers('));
    expect(pdf, source_match.code('出勤表一覧.pdf'));
  });

  test('qualification registration is split into own and employee flows', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final own = File(
      'lib/features/qualifications/own_qualification_registration_page.dart',
    ).readAsStringSync();
    final employee = File(
      'lib/features/qualifications/qualification_cloud_page.dart',
    ).readAsStringSync();
    final repository = File(
      'lib/features/qualifications/qualification_cloud_repository.dart',
    ).readAsStringSync();
    final migration = File(
      'supabase/migrations/20261003120833_allow_self_qualification_registration.sql',
    ).readAsStringSync();

    expect(app, source_match.code("key: 'qualification_register'"));
    expect(app, source_match.code("SkoLanguageController.tr('資格登録')"));
    expect(app, source_match.code("case 'employee_qualifications':"));
    expect(app, source_match.code("key: 'employee_resources'"));
    expect(File('lib/features/home/employee_resources_page.dart').readAsStringSync(), source_match.code("('employee_qualifications', '従業員資格'"));
    expect(own, source_match.literal('ログイン中の本人の資格だけを表示します'));
    expect(own, source_match.code('loadOwnQualificationWorkspace'));
    expect(own, source_match.code('insertOwnQualification'));
    expect(employee, source_match.literal('従業員資格'));
    expect(employee, source_match.literal('従業員名で検索'));
    expect(employee, source_match.literal('資格種類・証明書番号で検索'));
    expect(repository, source_match.code("value.role == 'manager'"));
    expect(migration, source_match.code('worker can register own qualification'));
    expect(migration, source_match.code('w.user_id = (select auth.uid())'));
  });

  test('signature feature data remains while its home shortcut is retired', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final repository = File(
      'lib/features/settings/company_module_settings_repository.dart',
    ).readAsStringSync();
    final settings = File(
      'lib/features/settings/company_module_settings_page.dart',
    ).readAsStringSync();

    expect(repository, source_match.literal('signatures'));
    expect(
      settings.replaceAll(RegExp(r'\s+'), ' '),
      source_match.code("'signatures' => SkoLanguageController.tr('サイン一覧')"),
    );
    expect(app, isNot(source_match.code("key: 'signatures'")));
    expect(app, source_match.code("if (key == 'signatures') return;"));
    expect(app, source_match.code("SkoLanguageController.tr('管理者・サブ管理者')"));
  });
}

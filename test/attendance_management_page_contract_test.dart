import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'attendance management page supports individual and bulk direct operations',
    () {
      final page = File(
        'lib/features/attendance/attendance_management_page.dart',
      ).readAsStringSync();
      expect(page, source_match.code("text: SkoLanguageController.tr('個別')"));
      expect(page, source_match.code("text: SkoLanguageController.tr('一括')"));
      expect(page, source_match.literal('登録・編集を直接反映'));
      expect(page, source_match.literal('一括登録・編集を直接反映'));
      expect(page, source_match.literal('選択範囲を一括削除'));
      expect(page, source_match.literal('日報・作業内容'));
      expect(page, source_match.code("ButtonSegment(value: 'paid_leave'"));
      expect(page, source_match.code("ButtonSegment(value: 'off'"));
    },
  );

  test(
    'attendance management follows explicit card edit and protected force RPC',
    () {
      final app = File('lib/app_v2.dart').readAsStringSync();
      final repo = File(
        'lib/features/attendance/attendance_management_repository.dart',
      ).readAsStringSync();
      expect(app, isNot(source_match.code("key: 'attendance_management'")));
      expect(app, source_match.code("case 'attendance_management':"));
      expect(app, source_match.code("onOpenManagement:"));
      expect(
        app.replaceAll(RegExp(r'\s+'), ' '),
        source_match.code(
          "_moduleEnabled('attendance') && _identity.can('can_view_card_attendance_list') && _identity.can('can_manage_attendance')",
        ),
      );
      final protectedRoutes = File(
        'lib/features/attendance/attendance_protected_routes.dart',
      ).readAsStringSync();
      expect(
        app,
        source_match.code(
          "page = attendanceManagementDestination(companyId: _identity.companyId)",
        ),
      );
      expect(protectedRoutes, source_match.code('SecondaryProtectedPage('));
      expect(
        protectedRoutes,
        source_match.code('child: AttendanceManagementPage('),
      );
      expect(
        app,
        isNot(source_match.code('page = const AttendanceManagementPage()')),
      );
      expect(repo, source_match.code("rpc('force_manage_attendance'"));
      expect(
        repo,
        source_match.code("const {'owner', 'admin', 'manager', 'viewer'}"),
      );
    },
  );

  test(
    'force management migration keeps attendance leave and reports consistent',
    () {
      final sql = File(
        'supabase/migrations/20261004093435_add_force_attendance_management.sql',
      ).readAsStringSync();
      expect(sql, source_match.code("p_action not in ('upsert','delete')"));
      expect(
        sql,
        source_match.code("v_mode not in ('work','paid_leave','off')"),
      );
      expect(sql, source_match.code('attendance_entries'));
      expect(sql, source_match.code('attendance_verifications'));
      expect(sql, source_match.code('paid_leave_requests'));
      expect(sql, source_match.code('daily_reports'));
      expect(sql, source_match.code('daily_report_workers'));
      expect(
        sql,
        source_match.code("v_role not in ('owner','admin','manager')"),
      );
    },
  );
}

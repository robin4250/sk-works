import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_page.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'support/source_contract_matchers.dart' as source_match;

void main() {
  test(
    'attendance sheet shows paid leave in week and month without daily report',
    () {
      final page = File(
        'lib/features/attendance/worker_attendance_sheet_page.dart',
      ).readAsStringSync();
      final repository = File(
        'lib/features/attendance/worker_attendance_sheet_repository.dart',
      ).readAsStringSync();

      expect(page, source_match.code("'有給申請'"));
      expect(page, source_match.code('paidLeaveOrdinal'));
      expect(page, source_match.code('paidLeaveRemaining'));
      expect(
        page,
        source_match.code("paidLeave ? SkoLanguageController.tr('有給')"),
      );
      expect(
        page,
        source_match.code(
          'onTap: onDateTap == null || day?.paidLeave == true ? null : () => onDateTap!(date)',
        ),
      );

      expect(
        page,
        source_match.code(
          'data.days[DateTime(date.year, date.month, date.day)]?.paidLeave == true ? () {} : () => onDateTap(date)',
        ),
      );
      expect(repository, source_match.code(".from('paid_leave_requests')"));
      expect(repository, source_match.code(".eq('status', 'approved')"));
      expect(repository, source_match.code('paid_leave_worker_summary'));
    },
  );
  testWidgets(
    'paid-leave week card cannot open a daily report; work card can',
    (tester) async {
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
      final leaveDate = DateTime(2026, 10, 1);
      final workDate = DateTime(2026, 10, 2);
      final tapped = <DateTime>[];
      final data = WorkerAttendanceMonth(
        year: 2026,
        month: 10,
        days: {
          leaveDate: WorkerAttendanceDay(
            date: leaveDate,
            paidLeave: true,
            paidLeaveOrdinal: 1,
            paidLeaveRemaining: 4,
          ),
          workDate: WorkerAttendanceDay(
            date: workDate,
            siteName: 'Normal work',
            manDays: 1,
          ),
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AttendanceWeekList(
              month: DateTime(2026, 10),
              week: [leaveDate, workDate],
              data: data,
              onDateTap: tapped.add,
            ),
          ),
        ),
      );
      await tester.pump();
      final leaveInk = find
          .ancestor(of: find.text('有給 1日目'), matching: find.byType(InkWell))
          .first;
      expect(tester.widget<InkWell>(leaveInk).onTap, isNull);
      await tester.tap(find.text('有給 1日目'));
      expect(tapped, isEmpty);
      final workInk = find
          .ancestor(
            of: find.text('Normal work'),
            matching: find.byType(InkWell),
          )
          .first;
      expect(tester.widget<InkWell>(workInk).onTap, isNotNull);
      await tester.tap(find.text('Normal work'));
      expect(tapped, [workDate]);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

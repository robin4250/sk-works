import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/attendance_shift_append_page.dart';
import 'attendance_shift_append_ui58_test.dart'
    show FakeShiftRepository, wid, sid;

void main() {
  testWidgets(
    'valid private prefill is editable but does not submit on opening',
    (t) async {
      final repo = FakeShiftRepository();
      await t.pumpWidget(
        MaterialApp(
          home: AttendanceShiftAppendPage(
            repository: repo,
            workerId: wid,
            date: DateTime(2026, 10, 15),
            initialValues: {
              'site_id': sid,
              'work_category': 'night',
              'man_days': 1,
              'overtime_hours': 1.5,
              'early_hours': 0,
              'night_hours': 0,
              'allowance_names': <String>[],
              'notes': 'Synthetic source evidence',
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('1.5'), findsOneWidget);
      expect(repo.writes, 0);
    },
  );
  testWidgets(
    'invalid prefill fails closed instead of submitting default work',
    (t) async {
      final repo = FakeShiftRepository();
      await t.pumpWidget(
        MaterialApp(
          home: AttendanceShiftAppendPage(
            repository: repo,
            workerId: wid,
            date: DateTime(2026, 10, 15),
            initialValues: {
              'site_id': 'foreign-site',
              'work_category': 'night',
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('勤務を追加できません'), findsOneWidget);
      expect(repo.writes, 0);
      expect(find.text('内容確認・署名して申請'), findsNothing);
    },
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/attendance_shift_occurrence.dart';

const cid = '10000000-0000-4000-8000-000000000001',
    wid = '20000000-0000-4000-8000-000000000001',
    dayId = '30000000-0000-4000-8000-000000000001',
    nightId = '30000000-0000-4000-8000-000000000002',
    dayReport = '40000000-0000-4000-8000-000000000001',
    nightReport = '40000000-0000-4000-8000-000000000002';
AttendanceShiftOccurrence row({
  String id = dayId,
  String category = 'day',
  String? report = dayReport,
  double days = 1,
  double nightHours = 0,
  String date = '2026-10-31',
}) => AttendanceShiftOccurrence.fromRow(
  {
    'id': id,
    'company_id': cid,
    'worker_id': wid,
    'work_date': date,
    'work_category': category,
    'source_report_id': report,
    'base_man_days': days,
    'overtime_hours': 0,
    'early_hours': 0,
    'night_hours': nightHours,
  },
  companyId: cid,
  workerId: wid,
);
void main() {
  test('same date day/night preserve both IDs and separate calendar days from units', () {
    final day = row(),
        night = row(id: nightId, category: 'night', report: nightReport);
    final p = AttendanceShiftProjection([night, day]);
    expect(p.entries.map((x) => x.entryId), [dayId, nightId]);
    expect(p.calendarDays, 1);
    expect(p.shiftCount, 2);
    expect(p.manDays, 2);
    expect(day.category, AttendanceWorkCategory.day);
    expect(p.byWorkDate.values.single.length, 2);
  });
  test(
    'night work category does not fabricate night hours or overwrite half-day',
    () {
      final p = AttendanceShiftProjection([
        row(days: .5),
        row(id: nightId, category: 'night', report: nightReport),
      ]);
      expect(p.manDays, 1.5);
      expect(p.nightHours, 0);
    },
  );
  test('overnight month-end checkout stays with start-date occurrence', () {
    final n = row(id: nightId, category: 'night', report: nightReport)
        .withVerifiedReportClocks(
          companyId: cid,
          workerId: wid,
          reportId: nightReport,
          workDate: DateTime(2026, 10, 31),
          clockIn: DateTime.parse('2026-10-31T20:00:00+09:00'),
          clockOut: DateTime.parse('2026-11-01T05:00:00+09:00'),
        );
    expect(n.workDate, DateTime(2026, 10, 31));
    expect(n.clockOut!.difference(n.clockIn!).inHours, 9);
    expect(AttendanceShiftProjection([row(), n]).calendarDays, 1);
  });
  test(
    'day clock-out cannot be attached to night report or wrong actor scope',
    () {
      final n = row(id: nightId, category: 'night', report: nightReport);
      expect(
        () => n.withVerifiedReportClocks(
          companyId: cid,
          workerId: wid,
          reportId: dayReport,
          workDate: DateTime(2026, 10, 31),
          clockIn: DateTime(2026, 10, 31, 8),
          clockOut: DateTime(2026, 10, 31, 17),
        ),
        throwsFormatException,
      );
    },
  );
  test('duplicate entry cannot inflate payroll projection', () {
    expect(
      () => AttendanceShiftProjection([row(), row()]),
      throwsFormatException,
    );
  });
  test('report charge rows keep their IDs but count one occurrence', () {
    final p = AttendanceShiftProjection([
      row(days: .5),
      row(id: nightId, report: dayReport, days: .5),
    ]);
    expect(p.entries.length, 2);
    expect(p.shiftCount, 1);
    expect(p.manDays, 1);
  });
  test('unlinked approved entries remain independent and receive no fabricated clocks', () {
    final p = AttendanceShiftProjection([
      row(report: null),
      row(id: nightId, category: 'holiday_night', report: null),
    ]);
    expect(p.shiftCount, 2);
    expect(p.entries.last.clockIn, isNull);
    expect(p.entries.last.category.label(english: false), '休日夜勤');
    expect(p.entries.last.category.label(english: true), 'Holiday night shift');
  });
  test('invalid category and invalid calendar date are rejected rather than guessed', () {
    expect(() => row(category: 'unknown'), throwsFormatException);
    expect(() => row(date: '2026-02-31'), throwsFormatException);
  });
}

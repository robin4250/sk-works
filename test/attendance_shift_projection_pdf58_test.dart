import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';
import 'package:sk_works/features/attendance/attendance_pdf_service.dart';

const monthText = '2026-10-31';
List<Map<String, dynamic>> get attendanceRows => [
  {
    'id': 'day-entry',
    'work_date': monthText,
    'source_report_id': 'day-report',
    'base_man_days': 1,
    'work_category': 'day',
    'overtime_hours': 2,
    'early_hours': 1,
    'night_hours': 0,
    'allowance_amount': 0,
    'allowance_names': ['Steel'],
    'sites': {'name': 'Day site'},
  },
  {
    'id': 'night-entry',
    'work_date': monthText,
    'source_report_id': 'night-report',
    'base_man_days': 1,
    'work_category': 'night',
    'overtime_hours': .5,
    'early_hours': 0,
    'night_hours': 0,
    'allowance_amount': 0,
    'allowance_names': ['Night allowance'],
    'sites': {'name': 'Night site'},
  },
];
List<Map<String, dynamic>> get punches => [
  {
    'id': 'day-in',
    'event_type': 'clock_in',
    'daily_report_id': 'day-report',
    'work_date': monthText,
    'confirmed_at': '2026-10-31T08:00:00+09:00',
  },
  {
    'id': 'night-out',
    'event_type': 'clock_out',
    'source_clock_in_id': 'night-in',
    'daily_report_id': 'night-report',
    'work_date': monthText,
    'confirmed_at': '2026-11-01T05:00:00+09:00',
  },
  {
    'id': 'night-in',
    'event_type': 'clock_in',
    'daily_report_id': 'night-report',
    'work_date': monthText,
    'confirmed_at': '2026-10-31T20:00:00+09:00',
  },
  {
    'id': 'day-out',
    'event_type': 'clock_out',
    'source_clock_in_id': 'day-in',
    'daily_report_id': 'day-report',
    'work_date': monthText,
    'confirmed_at': '2026-10-31T17:00:00+09:00',
  },
];
WorkerAttendanceMonth project({List<Map<String, dynamic>>? evidence}) =>
    WorkerAttendanceSheetRepository.projectMonth(
      DateTime(2026, 10),
      attendanceRows: attendanceRows,
      registered: const {},
      verificationRows: evidence ?? punches,
      allApprovedLeaveRows: const [],
      grantedDays: 0,
      rawUnits: const {},
    );
void main() {
  test(
    'screen/export rows preserve independent day/night and matching source clock pairs',
    () {
      final data = project(), day = data.days[DateTime(2026, 10, 31)]!;
      expect(day.shifts.length, 2);
      expect(day.shiftCount, 2);
      expect(day.shifts[0].entryId, 'day-entry');
      expect(day.shifts[1].entryId, 'night-entry');
      expect(
        day.shifts[0].clockOut!.difference(day.shifts[0].clockIn!).inHours,
        9,
      );
      expect(
        day.shifts[1].clockOut!.difference(day.shifts[1].clockIn!).inHours,
        9,
      );
      expect(data.workedDays, 1);
      expect(data.manDays, 2);
      expect(data.overtimeHours, 2.5);
      expect(data.earlyHours, 1);
      expect(data.nightHours, 0);
      final rows = expandedAttendanceDays(data.days.values);
      expect(rows.length, 2);
      expect(rows.map((r) => r.shiftLabel), ['日勤', '夜勤']);
      expect(rows.map((r) => r.siteName), ['Day site', 'Night site']);
      expect(rows[0].clockOut, isNot(rows[1].clockOut));
    },
  );
  test('wrong source clock-out never closes a different shift', () {
    final invalid = punches.map((r) => {...r}).toList();
    invalid[1]['source_clock_in_id'] = 'day-in';
    final night = project(evidence: invalid).days.values.single.shifts.last;
    expect(night.clockIn, isNotNull);
    expect(night.clockOut, isNull);
  });
  test('historical approved rows without verifications keep blank clocks', () {
    final day = project(evidence: []).days.values.single;
    expect(
      day.shifts.every((r) => r.clockIn == null && r.clockOut == null),
      true,
    );
    expect(expandedAttendanceDays([day]).length, 2);
  });
  test('PDF text uses separate shift labels and destinations', () {
    final text = AttendancePdfService.buildTextSnapshot(
      DateTime(2026, 10),
      project(),
    );
    expect(text, contains('日勤'));
    expect(text, contains('夜勤'));
    expect(text, contains('Day site'));
    expect(text, contains('Night site'));
  });
  test(
    'generate actual synthetic same-day shift PDF with embedded Japanese font',
    () async {
      final regular = pw.Font.ttf(
        ByteData.sublistView(
          File('assets/fonts/web-ui/NotoSansJP-Regular.ttf').readAsBytesSync(),
        ),
      );
      final bold = pw.Font.ttf(
        ByteData.sublistView(
          File(
            'assets/fonts/company-seal/NotoSansJP-Bold.ttf',
          ).readAsBytesSync(),
        ),
      );
      final bytes = await AttendancePdfService.buildPdf(
        DateTime(2026, 10),
        project(),
        workerName: 'Synthetic QA 58',
        regularFont: regular,
        boldFont: bold,
      );
      expect(bytes.length, greaterThan(1000));
      final out = Directory('../output/pdf')..createSync(recursive: true);
      File('${out.path}/same-day-shift58-ja.pdf').writeAsBytesSync(bytes);
    },
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/attendance_overview_display101.dart';
import 'package:sk_works/features/attendance/company_attendance_overview.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';
void main() {
  test('site grouping is stable and unknown sites come last', () {
    final date = DateTime(2026, 11, 15);
    AttendanceOverviewDisplay101 entry(String id, String? site) => attendanceOverviewDisplay101(AttendanceOverviewEntry(
      person: AttendanceOverviewPerson(id: id, name: id, companyLabel: '自社'),
      day: WorkerAttendanceDay(date: date, siteName: site, manDays: 1),
    )).single;
    final items = [entry('b1', 'B現場'), entry('unknown', null), entry('a1', 'A現場'), entry('b2', 'B現場'), entry('a2', 'A現場')];
    expect(attendanceOverviewBySite102(items).map((e) => e.person.id), ['a1', 'a2', 'b1', 'b2', 'unknown']);
    expect(items.first.person.id, 'b1');
  });
}

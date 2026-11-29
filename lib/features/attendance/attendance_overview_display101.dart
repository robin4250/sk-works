import 'attendance_shift_occurrence.dart';
import 'company_attendance_overview.dart';
import 'worker_attendance_sheet_repository.dart';

/// Display-only grouping. Never writes or changes the payroll projection.
class AttendanceOverviewDisplay101 extends AttendanceOverviewEntry {
  AttendanceOverviewDisplay101({
    required AttendanceOverviewEntry original,
    required super.day,
    required this.category,
    required this.keySuffix,
    this.sharedAllowances = const {},
    this.sharedAllowanceAmount = false,
  }) : super(person: original.person);

  final AttendanceWorkCategory? category;
  final String keySuffix;
  final Set<String> sharedAllowances;
  final bool sharedAllowanceAmount;
  Set<String> get allowances => {
    ...day.allowanceNames,
    ...day.companyAllowanceSelections.map((a) => a.nameSnapshot),
    for (final shift in day.shifts) ...shift.allowanceNames,
  }.map((v) => v.trim()).where((v) => v.isNotEmpty).toSet();
  bool get hasAllowance =>
      allowances.isNotEmpty ||
      day.hasAllowance ||
      day.shifts.any((s) => s.allowanceYen > 0);
  bool get boxed =>
      hasAllowance || sharedAllowanceAmount || sharedAllowances.isNotEmpty;
  bool get extraHours => day.overtimeHours > 0 || day.earlyHours > 0;
  bool get underline => !boxed && extraHours;
  bool get bold => boxed && extraHours;
  bool get night => category?.isNight == true;
  String get siteLabel {
    final names = day.shifts
        .map((s) => s.siteName?.trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toSet();
    return names.isEmpty ? day.destinationLabel.trim() : names.join('／');
  }

  String workLabel({required bool english}) {
    if (category == AttendanceWorkCategory.day) {
      return english ? 'Regular attendance' : '通常出勤';
    }
    if (category != null) {
      return category!.label(english: english);
    }
    if (day.paidLeave) return english ? 'Paid leave' : '有給休暇';
    if (day.shiftLabel?.trim().isNotEmpty == true) {
      return day.shiftLabel!.trim();
    }
    return english ? 'Regular attendance' : '通常出勤';
  }
}

List<AttendanceOverviewDisplay101> attendanceOverviewDisplay101(
  AttendanceOverviewEntry original,
) {
  final day = original.day;
  final groups = <AttendanceWorkCategory, List<WorkerAttendanceShift>>{};
  for (final shift in day.shifts) {
    groups.putIfAbsent(shift.category, () => []).add(shift);
  }
  if (groups.length <= 1) {
    return [
      AttendanceOverviewDisplay101(
        original: original,
        day: day,
        category: groups.isEmpty ? null : groups.keys.single,
        keySuffix: '',
      ),
    ];
  }
  // Day-level labels not attributed to a shift must remain explicitly shared.
  final shiftNames = {
    for (final s in day.shifts) ...s.allowanceNames,
  }.map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();
  final shared =
      {
          ...day.allowanceNames,
          ...day.companyAllowanceSelections.map((a) => a.nameSnapshot),
        }.map((s) => s.trim()).where((s) => s.isNotEmpty).toSet()
        ..removeAll(shiftNames);
  final sharedAmount =
      day.allowanceYen >
      day.shifts.fold<int>(0, (sum, s) => sum + s.allowanceYen);
  final categories = groups.keys.toList()
    ..sort((a, b) => a.index.compareTo(b.index));
  return [
    for (final category in categories)
      (() {
        final shifts = groups[category]!;
        final sites = shifts
            .map((s) => s.siteName?.trim() ?? '')
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
        final starts =
            shifts.map((s) => s.clockIn).whereType<DateTime>().toList()..sort();
        final ends =
            shifts.map((s) => s.clockOut).whereType<DateTime>().toList()
              ..sort();
        return AttendanceOverviewDisplay101(
          original: original,
          category: category,
          keySuffix: '-${category.databaseValue}',
          sharedAllowances: shared,
          sharedAllowanceAmount: sharedAmount,
          day: WorkerAttendanceDay(
            date: day.date,
            shifts: List.unmodifiable(shifts),
            siteName: sites.isEmpty ? null : sites.join('／'),
            clockIn: starts.isEmpty ? null : starts.first,
            clockOut: ends.isEmpty ? null : ends.last,
            manDays: shifts.fold<double>(0, (sum, s) => sum + s.manDays),
            overtimeHours: shifts.fold<double>(
              0,
              (sum, s) => sum + s.overtimeHours,
            ),
            earlyHours: shifts.fold<double>(0, (sum, s) => sum + s.earlyHours),
            nightHours: shifts.fold<double>(0, (sum, s) => sum + s.nightHours),
            allowanceYen: shifts.fold<int>(0, (sum, s) => sum + s.allowanceYen),
            allowanceNames: [for (final s in shifts) ...s.allowanceNames],
            allowanceUnits: day.allowanceUnits,
            hasHolidayWork:
                category == AttendanceWorkCategory.holiday ||
                category == AttendanceWorkCategory.holidayNight,
          ),
        );
      })(),
  ];
}

/// Keep existing person order within each site; unknown sites come last.
List<AttendanceOverviewDisplay101> attendanceOverviewBySite102(
  Iterable<AttendanceOverviewDisplay101> entries,
) {
  final groups = <String, List<AttendanceOverviewDisplay101>>{};
  for (final entry in entries) {
    groups.putIfAbsent(entry.siteLabel.trim(), () => []).add(entry);
  }
  final sites = groups.keys.toList()
    ..sort((a, b) {
      if (a.isEmpty) return b.isEmpty ? 0 : 1;
      if (b.isEmpty) return -1;
      return a.compareTo(b);
    });
  return [for (final site in sites) ...groups[site]!];
}

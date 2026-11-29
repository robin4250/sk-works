/// Read/projection candidate only. Does not create, sign, approve or replace work.
enum AttendanceWorkCategory {
  day,
  night,
  holiday,
  holidayNight;

  String get databaseValue => this == holidayNight ? 'holiday_night' : name;
  bool get isNight => this == night || this == holidayNight;
  static AttendanceWorkCategory parse(Object? value) => switch (value) {
    'day' => day,
    'night' => night,
    'holiday' => holiday,
    'holiday_night' => holidayNight,
    _ => throw const FormatException('Unknown attendance work category.'),
  };
  String label({required bool english}) => switch (this) {
    day => english ? 'Day shift' : '日勤',
    night => english ? 'Night shift' : '夜勤',
    holiday => english ? 'Holiday shift' : '休日勤務',
    holidayNight => english ? 'Holiday night shift' : '休日夜勤',
  };
}

bool _uuid(Object? value) =>
    value is String &&
    RegExp(
      r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
    ).hasMatch(value);
DateTime _day(Object? value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw const FormatException('Invalid attendance work date.');
  }
  final date = DateTime.tryParse(value);
  if (date == null ||
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}' !=
          value) {
    throw const FormatException('Invalid attendance work date.');
  }
  return date;
}

double _quantity(Object? value) {
  if (value is! num || !value.isFinite || value < 0) {
    throw const FormatException('Invalid attendance quantity.');
  }
  return value.toDouble();
}

class AttendanceShiftOccurrence {
  const AttendanceShiftOccurrence._({
    required this.entryId,
    required this.companyId,
    required this.workerId,
    required this.workDate,
    required this.category,
    required this.manDays,
    required this.overtimeHours,
    required this.earlyHours,
    required this.nightHours,
    this.sourceReportId,
    this.siteId,
    this.siteName,
    this.clockIn,
    this.clockOut,
  });
  factory AttendanceShiftOccurrence.fromRow(
    Map<String, dynamic> row, {
    required String companyId,
    required String workerId,
  }) {
    if (!_uuid(row['id']) ||
        !_uuid(companyId) ||
        !_uuid(workerId) ||
        row['company_id'] != companyId ||
        row['worker_id'] != workerId ||
        (row['source_report_id'] != null && !_uuid(row['source_report_id'])) ||
        (row['site_id'] != null && !_uuid(row['site_id']))) {
      throw const FormatException('Attendance identity or scope differs.');
    }
    return AttendanceShiftOccurrence._(
      entryId: row['id'] as String,
      companyId: companyId,
      workerId: workerId,
      workDate: _day(row['work_date']),
      category: AttendanceWorkCategory.parse(row['work_category']),
      manDays: _quantity(row['base_man_days']),
      overtimeHours: _quantity(row['overtime_hours']),
      earlyHours: _quantity(row['early_hours']),
      nightHours: _quantity(row['night_hours']),
      sourceReportId: row['source_report_id'] as String?,
      siteId: row['site_id'] as String?,
      siteName: row['site_name'] as String?,
    );
  }
  final String entryId, companyId, workerId;
  final String? sourceReportId, siteId, siteName;
  final DateTime workDate;
  final AttendanceWorkCategory category;
  final double manDays, overtimeHours, earlyHours, nightHours;
  final DateTime? clockIn, clockOut;

  /// One report may contain multiple charge rows. Preserve every entry ID while
  /// counting that source occurrence once. Unlinked approved work keeps its ID.
  String get occurrenceKey =>
      sourceReportId == null ? 'entry:$entryId' : 'report:$sourceReportId';
  bool get hasWork =>
      manDays > 0 ||
      overtimeHours > 0 ||
      earlyHours > 0 ||
      nightHours > 0 ||
      clockIn != null ||
      clockOut != null;
  AttendanceShiftOccurrence withVerifiedReportClocks({
    required String companyId,
    required String workerId,
    required String reportId,
    required DateTime workDate,
    required DateTime clockIn,
    required DateTime clockOut,
  }) {
    if (sourceReportId == null ||
        reportId != sourceReportId ||
        companyId != this.companyId ||
        workerId != this.workerId ||
        workDate != this.workDate ||
        clockOut.isBefore(clockIn)) {
      throw const FormatException(
        'Clock evidence belongs to a different shift.',
      );
    }
    return AttendanceShiftOccurrence._(
      entryId: entryId,
      companyId: companyId,
      workerId: workerId,
      workDate: workDate,
      category: category,
      manDays: manDays,
      overtimeHours: overtimeHours,
      earlyHours: earlyHours,
      nightHours: nightHours,
      sourceReportId: sourceReportId,
      siteId: siteId,
      siteName: siteName,
      clockIn: clockIn,
      clockOut: clockOut,
    );
  }
}

class AttendanceShiftProjection {
  AttendanceShiftProjection(Iterable<AttendanceShiftOccurrence> input) {
    final rows = input.toList();
    final ids = <String>{};
    for (final row in rows) {
      if (!ids.add(row.entryId)) {
        throw const FormatException('Duplicate attendance identity.');
      }
      if (rows.first.companyId != row.companyId ||
          rows.first.workerId != row.workerId) {
        throw const FormatException('Mixed attendance scopes.');
      }
    }
    rows.sort((a, b) {
      final date = a.workDate.compareTo(b.workDate);
      if (date != 0) return date;
      final category = a.category.index.compareTo(b.category.index);
      return category != 0 ? category : a.entryId.compareTo(b.entryId);
    });
    entries = List.unmodifiable(rows);
  }
  late final List<AttendanceShiftOccurrence> entries;
  int get calendarDays =>
      entries.where((r) => r.hasWork).map((r) => r.workDate).toSet().length;
  int get shiftCount => entries
      .where((r) => r.hasWork)
      .map((r) => r.occurrenceKey)
      .toSet()
      .length;
  double get manDays => entries.fold(0, (sum, r) => sum + r.manDays);
  double get overtimeHours =>
      entries.fold(0, (sum, r) => sum + r.overtimeHours);
  double get earlyHours => entries.fold(0, (sum, r) => sum + r.earlyHours);
  double get nightHours => entries.fold(0, (sum, r) => sum + r.nightHours);
  Map<DateTime, List<AttendanceShiftOccurrence>> get byWorkDate {
    final grouped = <DateTime, List<AttendanceShiftOccurrence>>{};
    for (final row in entries) {
      grouped.putIfAbsent(row.workDate, () => []).add(row);
    }
    return Map.unmodifiable({
      for (final entry in grouped.entries)
        entry.key: List<AttendanceShiftOccurrence>.unmodifiable(entry.value),
    });
  }
}

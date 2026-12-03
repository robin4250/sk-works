import '../daily_reports/daily_report_company_allowance_selection.dart';

class SimpleAttendanceExisting134 {
  const SimpleAttendanceExisting134({
    required this.workerId,
    required this.reason,
    this.siteId,
    this.manDays,
    this.overtimeHours,
    this.earlyHours,
    this.nightHours,
    this.allowanceNames = const [],
  });
  final String workerId, reason;
  final String? siteId;
  final double? manDays, overtimeHours, earlyHours, nightHours;
  final List<String> allowanceNames;
}

class SimpleAttendanceSnapshot134 {
  const SimpleAttendanceSnapshot134({
    required this.companyId,
    required this.actorId,
    required this.date,
    required this.authorizationIdentity,
    required this.existing,
    required this.candidateSites,
    required this.protectedSites,
  });
  final String companyId, actorId;
  final DateTime date;

  /// Opaque SDK session identity, never serialized or persisted.
  final Object authorizationIdentity;
  final Map<String, SimpleAttendanceExisting134> existing;
  final Set<String> candidateSites, protectedSites;
}

class SimpleAttendanceDraft134 {
  const SimpleAttendanceDraft134({
    required this.workerId,
    this.overtimeHours = 0,
    this.earlyHours = 0,
    this.allowances,
  });
  final String workerId;
  final double overtimeHours, earlyHours;
  final DailyReportCompanyAllowanceSelections? allowances;
  SimpleAttendanceDraft134 copyWith({
    double? overtimeHours,
    double? earlyHours,
    DailyReportCompanyAllowanceSelections? allowances,
  }) => SimpleAttendanceDraft134(
    workerId: workerId,
    overtimeHours: overtimeHours ?? this.overtimeHours,
    earlyHours: earlyHours ?? this.earlyHours,
    allowances: allowances ?? this.allowances,
  );
  List<String> get allowanceNames =>
      allowances?.items.map((e) => e.nameSnapshot).toSet().toList() ?? const [];
  Map<String, dynamic> toItem({
    required DateTime date,
    required String siteId,
  }) {
    if (workerId.isEmpty ||
        siteId.isEmpty ||
        [overtimeHours, earlyHours].any(
          (v) =>
              !v.isFinite ||
              v < 0 ||
              v > 24 ||
              (v * 100 - (v * 100).round()).abs() > 0.0000001,
        )) {
      throw const FormatException('勤務内容を確認してください。');
    }
    return {
      'worker_id': workerId,
      'date':
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      'mode': 'work',
      'site_id': siteId,
      'man_days': 1,
      'overtime_hours': overtimeHours,
      'early_hours': earlyHours,
      'night_hours': 0,
      'allowance_names': allowanceNames,
      if (allowances != null)
        'company_allowance_selections': allowances!.toJson(),
      'notes': '',
      'work_description': '',
      'clock_in': null,
      'clock_out': null,
      'expected_absent': true,
    };
  }
}

import 'dart:convert';

import '../settings/company_work_category_policy.dart';

/// Exact attendance evidence target, never just an employee/date grouping.
class DailyReportSourceTarget139 {
  const DailyReportSourceTarget139({
    required this.companyId,
    required this.workerId,
    required this.sourceClockInId,
    required this.workDate,
    this.siteId,
    this.routeAssignmentId,
    this.shiftOccurrence,
  });
  final String companyId, workerId, sourceClockInId;
  final DateTime workDate;
  final String? siteId, routeAssignmentId;
  final int? shiftOccurrence;
  String get identityKey => jsonEncode([
    companyId,
    workerId,
    siteId,
    routeAssignmentId,
    sourceClockInId,
  ]);
}

enum DailyReportCategoryBasis139 {
  savedClockIn,
  companyPolicy,
  comparisonRequired,
  unknown,
}

/// Display suggestion only. No payroll/signature/write operation is performed.
class DailyReportShiftClassification139 {
  const DailyReportShiftClassification139({
    required this.target,
    required this.startDateJst,
    required this.candidateCategory,
    required this.basis,
    this.sourceShiftOccurrence,
    this.sourceCategory,
    this.policyCandidateCategory,
  });
  final DailyReportSourceTarget139 target;

  /// Calendar date components in Japan; not an instant and never split at midnight.
  final DateTime startDateJst;
  final String? candidateCategory;

  /// Raw capture value may be a DB default; not proof of employee confirmation.
  final String? sourceCategory;
  final String? policyCandidateCategory;
  final DailyReportCategoryBasis139 basis;

  /// Saved occurrence metadata only; source ID remains the grouping authority.
  final int? sourceShiftOccurrence;
  bool get isSunday => startDateJst.weekday == DateTime.sunday;
  bool get requiresConfirmation =>
      candidateCategory != null ||
      sourceCategory != null ||
      policyCandidateCategory != null;
}

DateTime? _clockIn139(Map<String, dynamic> row) {
  final raw = row['confirmed_at'];
  if (raw is! String || !RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(raw)) {
    return null;
  }
  return DateTime.tryParse(raw)?.toUtc();
}

DateTime _japanDate139(DateTime instant) {
  final jst = instant.toUtc().add(const Duration(hours: 9));
  return DateTime.utc(jst.year, jst.month, jst.day);
}

DailyReportShiftClassification139? classifyDailyReportSource139({
  required DailyReportSourceTarget139 target,
  required Map<String, dynamic> source,
  CompanyWorkCategoryPolicy? policy,
}) {
  final clockIn = _clockIn139(source);
  if (target.companyId.isEmpty ||
      target.workerId.isEmpty ||
      target.sourceClockInId.isEmpty ||
      clockIn == null ||
      source['id'] != target.sourceClockInId ||
      source['company_id'] != target.companyId ||
      source['worker_id'] != target.workerId ||
      source['site_id'] != target.siteId ||
      source['route_assignment_id'] != target.routeAssignmentId ||
      source['event_type'] != 'clock_in' ||
      source['work_date'] !=
          CompanyWorkCategoryPolicy.dateKey(target.workDate)) {
    return null;
  }
  final startDate = _japanDate139(clockIn);
  final saved = source['work_category'];
  const categories = {'day', 'night', 'holiday', 'holiday_night'};
  final recognized = saved is String && categories.contains(saved);
  final policyCandidate = policy?.propose(
    clockInAt: clockIn,
    workDate: startDate,
  );
  final conflict =
      recognized && policyCandidate != null && policyCandidate != saved;
  // Neither a DB default nor a policy suggestion is proof of employee consent.
  // Conflicting suggestions remain separate; the caller must ask the employee.
  final candidate = recognized
      ? (conflict ? null : saved)
      : saved == null
      ? policyCandidate
      : null;
  return DailyReportShiftClassification139(
    target: target,
    sourceShiftOccurrence:
        source['shift_occurrence'] is int &&
            (source['shift_occurrence'] as int) > 0
        ? source['shift_occurrence'] as int
        : null,
    startDateJst: startDate,
    sourceCategory: recognized ? saved : null,
    policyCandidateCategory: policyCandidate,
    candidateCategory: candidate,
    basis: conflict
        ? DailyReportCategoryBasis139.comparisonRequired
        : recognized
        ? DailyReportCategoryBasis139.savedClockIn
        : saved == null && policyCandidate != null
        ? DailyReportCategoryBasis139.companyPolicy
        : DailyReportCategoryBasis139.unknown,
  );
}

/// Same-day visits remain separate targets, including two starts at one site.
/// No new pay category called "same-day attendance" is created.
List<DailyReportSourceTarget139> sameDayClockInTargets139({
  required Iterable<Map<String, dynamic>> sources,
  required String companyId,
  required String workerId,
  required DateTime startDateJst,
}) {
  final date = CompanyWorkCategoryPolicy.dateKey(startDateJst);
  final targets = <String, DailyReportSourceTarget139>{};
  final times = <String, DateTime>{};
  final conflicts = <String>{};
  for (final row in sources) {
    final clockIn = _clockIn139(row), id = row['id'];
    final workDate = row['work_date'];
    if (clockIn == null ||
        id is! String ||
        id.isEmpty ||
        row['event_type'] != 'clock_in' ||
        row['company_id'] != companyId ||
        row['worker_id'] != workerId ||
        workDate is! String ||
        !CompanyWorkCategoryPolicy.validDateKey(workDate) ||
        CompanyWorkCategoryPolicy.dateKey(_japanDate139(clockIn)) != date ||
        (row['site_id'] != null && row['site_id'] is! String) ||
        (row['route_assignment_id'] != null &&
            row['route_assignment_id'] is! String)) {
      continue;
    }
    final target = DailyReportSourceTarget139(
      companyId: companyId,
      workerId: workerId,
      sourceClockInId: id,
      workDate: DateTime.parse(workDate),
      siteId: row['site_id'] as String?,
      routeAssignmentId: row['route_assignment_id'] as String?,
      shiftOccurrence:
          row['shift_occurrence'] is int && (row['shift_occurrence'] as int) > 0
          ? row['shift_occurrence'] as int
          : null,
    );
    if (targets.containsKey(id) &&
        (targets[id]!.identityKey != target.identityKey ||
            targets[id]!.shiftOccurrence != target.shiftOccurrence ||
            times[id] != clockIn ||
            CompanyWorkCategoryPolicy.dateKey(targets[id]!.workDate) !=
                workDate)) {
      conflicts.add(id);
    }
    targets[id] = target;
    times[id] = clockIn;
  }
  final result = targets.values
      .where((target) => !conflicts.contains(target.sourceClockInId))
      .toList();
  result.sort((a, b) {
    final order = times[a.sourceClockInId]!.compareTo(
      times[b.sourceClockInId]!,
    );
    return order != 0 ? order : a.sourceClockInId.compareTo(b.sourceClockInId);
  });
  return List.unmodifiable(result);
}

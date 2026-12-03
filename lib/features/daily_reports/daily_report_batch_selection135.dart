import 'shared_daily_report_repository.dart';

class BatchPlanError135 implements Exception {
  const BatchPlanError135(this.code);
  final String code;
}

class BatchSigningPlan135 {
  const BatchSigningPlan135(this.targets, this.readonlyProofs);
  final List<String> targets, readonlyProofs;
  List<String> get requestIds => [...targets, ...readonlyProofs];
}

Object? _basisValue135(SharedDailyReportContext context, String key) =>
    (context.workBasis?['report'] as Map?)?[key];

bool sameBatchProof135(
  SharedDailyReportContext before,
  SharedDailyReportContext after,
) =>
    before.enabled &&
    after.enabled &&
    before.batchAttendanceAuthorized133 &&
    after.batchAttendanceAuthorized133 &&
    before.actorId == after.actorId &&
    before.companyId == after.companyId &&
    before.reportId == after.reportId &&
    before.workDate == after.workDate &&
    before.workerId != null &&
    before.workerId == after.workerId &&
    before.sourceClockInId != null &&
    before.sourceClockInId == after.sourceClockInId &&
    before.supervisorSaved &&
    after.supervisorSaved &&
    before.expectedUpdatedAt != null &&
    before.expectedUpdatedAt == after.expectedUpdatedAt &&
    before.signatureScopeFingerprint != null &&
    before.signatureScopeFingerprint == after.signatureScopeFingerprint &&
    _basisValue135(before, 'site_id') == _basisValue135(after, 'site_id') &&
    _basisValue135(before, 'route_assignment_id') ==
        _basisValue135(after, 'route_assignment_id');

/// The server remains authoritative. A signed day can prove actual attendance
/// within the visibly selected period, but is never a signature/write target.
BatchSigningPlan135 batchSigningPlan135({
  required Map<String, SharedDailyReportContext> contexts,
  required Iterable<String> targetIds,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final ids = targetIds.toList();
  if (ids.isEmpty || ids.toSet().length != ids.length) {
    throw const BatchPlanError135('empty');
  }
  final first = contexts[ids.first];
  if (first == null) throw const BatchPlanError135('changed');
  bool sameScope(SharedDailyReportContext c) =>
      c.enabled &&
      c.batchAttendanceAuthorized133 &&
      c.actorId == first.actorId &&
      c.companyId == first.companyId &&
      c.reportId != null &&
      !c.workDate.isBefore(firstDate) &&
      !c.workDate.isAfter(lastDate) &&
      _basisValue135(c, 'site_id') == _basisValue135(first, 'site_id') &&
      _basisValue135(c, 'route_assignment_id') ==
          _basisValue135(first, 'route_assignment_id');
  for (final id in ids) {
    final c = contexts[id];
    if (c == null ||
        c.reportId != id ||
        !sameScope(c) ||
        !c.canCollectSupervisor ||
        c.supervisorSaved) {
      throw const BatchPlanError135('changed');
    }
  }
  final proofs = <String>[];
  if (!ids.any(
    (id) =>
        contexts[id]!.canManageAttendance ||
        contexts[id]!.sourceClockInId != null,
  )) {
    final candidates =
        contexts.entries
            .where(
              (e) =>
                  !ids.contains(e.key) &&
                  e.value.reportId == e.key &&
                  sameScope(e.value) &&
                  e.value.supervisorSaved &&
                  e.value.sourceClockInId != null &&
                  e.value.workerId != null,
            )
            .toList()
          ..sort((a, b) => a.value.workDate.compareTo(b.value.workDate));
    if (candidates.isEmpty) throw const BatchPlanError135('attendance');
    proofs.add(candidates.first.key);
  }
  if (ids.length + proofs.length > 100) throw const BatchPlanError135('limit');
  return BatchSigningPlan135(List.unmodifiable(ids), List.unmodifiable(proofs));
}

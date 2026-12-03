import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/daily_reports/daily_report_batch_selection135.dart';
import 'package:sk_works/features/daily_reports/shared_daily_report_repository.dart';

SharedDailyReportContext c(
  String id, {
  bool signed = false,
  bool attended = false,
  int day = 2,
  String company = 'company',
  String site = 'site',
  String actor = 'actor',
  String route = 'route',
  int revision = 1,
}) => SharedDailyReportContext(
  actorId: actor,
  companyId: company,
  workDate: DateTime(2026, 12, day),
  state: 'reporter_saved_waiting_supervisor',
  enabled: true,
  canManageAttendance: false,
  reporterSaved: true,
  supervisorSaved: signed,
  sourceAttached: attended,
  workerId: attended ? 'worker' : null,
  sourceClockInId: attended ? 'clock-$id' : null,
  reportId: id,
  expectedUpdatedAt: DateTime(2026, 12, day, revision),
  signatureScopeFingerprint: 'scope-$id',
  supervisorReady: true,
  batchAttendanceAuthorized133: true,
  workBasis: {
    'report': {'site_id': site, 'route_assignment_id': route},
  },
);
BatchSigningPlan135 plan(
  Map<String, SharedDailyReportContext> contexts,
  List<String> targets,
) => batchSigningPlan135(
  contexts: contexts,
  targetIds: targets,
  firstDate: DateTime(2026, 12, 1),
  lastDate: DateTime(2026, 12, 31),
);
void main() {
  test('signed attendance day is proof only when resuming absent day', () {
    final p = plan(
      {
        'day1': c('day1', signed: true, attended: true, day: 1),
        'day2': c('day2'),
      },
      ['day2'],
    );
    expect(p.targets, ['day2']);
    expect(p.readonlyProofs, ['day1']);
    expect(p.requestIds, ['day2', 'day1']);
  });
  test('initial attended target requires no signed proof', () {
    final p = plan(
      {'day1': c('day1', attended: true), 'day2': c('day2')},
      ['day1', 'day2'],
    );
    expect(p.readonlyProofs, isEmpty);
  });
  test('signed report never becomes writable target', () {
    expect(
      () => plan({'day1': c('day1', signed: true, attended: true)}, ['day1']),
      throwsA(isA<BatchPlanError135>()),
    );
  });
  for (final kind in ['company', 'site', 'route', 'actor', 'date']) {
    test('proof with changed $kind cannot authorize absent target', () {
      final proof = c(
        'proof',
        signed: true,
        attended: true,
        company: kind == 'company' ? 'other' : 'company',
        site: kind == 'site' ? 'other' : 'site',
        route: kind == 'route' ? 'other' : 'route',
        actor: kind == 'actor' ? 'other' : 'actor',
        day: kind == 'date' ? 0 : 1,
      );
      expect(
        () => plan({'proof': proof, 'target': c('target')}, ['target']),
        throwsA(isA<BatchPlanError135>()),
      );
    });
  }
  test('100 limit includes readonly proof and prevents oversized request', () {
    final values = {
      for (var i = 0; i < 100; i++) 'target$i': c('target$i'),
      'proof': c('proof', signed: true, attended: true),
    };
    expect(
      () => plan(values, List.generate(100, (i) => 'target$i')),
      throwsA(isA<BatchPlanError135>()),
    );
    expect(
      plan(values, List.generate(99, (i) => 'target$i')).requestIds.length,
      100,
    );
  });
  test('proof version and scope must remain unchanged across capture', () {
    final before = c('p', signed: true, attended: true);
    expect(
      sameBatchProof135(before, c('p', signed: true, attended: true)),
      isTrue,
    );
    for (final after in [
      c('p', signed: true, attended: true, revision: 2),
      c('p', signed: true, attended: true, site: 'other'),
      c('p', signed: true, attended: true, route: 'other'),
      c('p', signed: true, attended: true, actor: 'other'),
      c('p', signed: false, attended: true),
      c('p', signed: true, attended: false),
    ]) {
      expect(sameBatchProof135(before, after), isFalse);
    }
  });
}

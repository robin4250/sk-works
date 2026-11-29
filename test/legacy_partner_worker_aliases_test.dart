import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';

PartnerAttendanceWorker w(String id, {bool shared = false}) =>
    PartnerAttendanceWorker(
      id: id,
      name: 'Synthetic',
      companyId: 'parent',
      partnerId: 'partner',
      partnerName: 'Partner',
      actorSession: 'synthetic',
      shared: shared,
    );
void main() {
  test(
    'only matching parent projection is hidden when shared target present',
    () {
      final result = collapseLegacyPartnerWorkers(
        [w('source'), w('other'), w('target', shared: true)],
        [
          {'source_worker_id': 'source', 'target_worker_id': 'target'},
        ],
      );
      expect(result.map((w) => w.id), ['other', 'target']);
    },
  );
  test('missing shared replacement never hides parent facts', () {
    expect(
      collapseLegacyPartnerWorkers(
        [w('source')],
        [
          {'source_worker_id': 'source', 'target_worker_id': 'target'},
        ],
      ).single.id,
      'source',
    );
  });
  test('empty aliases and shared rows preserve existing visibility', () {
    expect(
      collapseLegacyPartnerWorkers([
        w('source'),
        w('target', shared: true),
      ], []).length,
      2,
    );
  });
  test('malformed aliases fail before hiding any worker', () {
    expect(
      () => collapseLegacyPartnerWorkers(
        [w('source')],
        [
          {'source_worker_id': 'source'},
        ],
      ),
      throwsStateError,
    );
  });
}

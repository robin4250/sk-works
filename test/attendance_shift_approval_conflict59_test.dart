import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/attendance_correction_approval_repository.dart';

void main() {
  test(
    'stale signed work/payroll is never displayed as successfully applied',
    () {
      final error = attendanceApprovalConflictFrom(
        const PostgrestException(
          message: 'shift_snapshot_changed_before_approval',
          code: '40001',
        ),
      )!;
      expect(error.kind, AttendanceApprovalConflictKind.sourceChanged);
      expect(error.message(english: false), contains('反映していません'));
      expect(error.message(english: true), contains('has not been applied'));
      expect(error.message(english: true), isNot(contains('40001')));
    },
  );
  test('already decided requests advise status reload, never resubmission', () {
    final error = attendanceApprovalConflictFrom(
      const PostgrestException(
        message: 'shift_request_already_decided',
        code: '40001',
      ),
    )!;
    expect(error.kind, AttendanceApprovalConflictKind.alreadyDecided);
    expect(error.message(english: false), contains('再読み込み'));
    expect(error.message(english: false), isNot(contains('再申請')));
    expect(error.message(english: true), contains('Reload'));
    expect(error.message(english: true), isNot(contains('submit')));
  });
  test('unrelated SQL failures are not misclassified as safe conflict', () {
    expect(
      attendanceApprovalConflictFrom(
        const PostgrestException(
          message: 'sensitive SQL details',
          code: '40001',
        ),
      ),
      null,
    );
    expect(
      attendanceApprovalConflictFrom(
        StateError('shift_request_already_decided'),
      ),
      null,
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/attendance_home_projection.dart';
import 'package:sk_works/features/attendance/attendance_shift_context.dart';

void main() {
  const missingCategory = PostgrestException(
    message: 'column attendance_verifications.work_category does not exist',
    code: '42703',
  );

  test('old schema keeps saved work date and source-linked checkout', () async {
    final calls = <String>[];
    final now = DateTime(2026, 11, 22, 12);
    final saved = <Map<String, dynamic>>[
      {
        'id': 'start',
        'worker_id': 'worker',
        'event_type': 'clock_in',
        'confirmed_at': DateTime(2026, 11, 22, 8).toIso8601String(),
        'work_date': '2026-11-22',
      },
      {
        'id': 'end',
        'worker_id': 'worker',
        'event_type': 'clock_out',
        'confirmed_at': DateTime(2026, 11, 22, 11).toIso8601String(),
        'work_date': '2026-11-22',
        'source_clock_in_id': 'start',
      },
    ];
    final result = await readAttendanceHomeProjection(
      checkCurrent: () async {},
      read: (projection) async {
        calls.add(projection);
        if (calls.length == 1) throw missingCategory;
        return saved;
      },
    );
    expect(calls, [attendanceHomeProjection, attendanceHomeDayProjection]);
    expect(calls.last, contains('work_date, source_clock_in_id'));
    expect(calls.last, isNot(contains('work_category')));
    expect(identical(result, saved), isTrue);
    expect(openAttendanceShifts(result, workerId: 'worker', now: now), isEmpty);
  });

  test(
    'supported night data is read once and retained without conversion',
    () async {
      var requests = 0;
      final saved = <Map<String, dynamic>>[
        {'work_category': 'night', 'work_date': '2026-11-21'},
      ];
      final result = await readAttendanceHomeProjection(
        checkCurrent: () async {},
        read: (projection) async {
          requests++;
          expect(projection, attendanceHomeProjection);
          return saved;
        },
      );
      expect(requests, 1);
      expect(identical(result, saved), isTrue);
      expect(result.single['work_category'], 'night');
    },
  );

  for (final error in [
    const PostgrestException(message: 'permission denied', code: '42501'),
    const PostgrestException(message: 'offline', code: '503'),
    const PostgrestException(
      message: 'column attendance_verifications.worker_id does not exist',
      code: '42703',
    ),
    const PostgrestException(
      message: 'column daily_reports.work_category does not exist',
      code: '42703',
    ),
    const PostgrestException(
      message: 'column work_category does not exist',
      code: '42703',
    ),
  ]) {
    test(
      'unrelated error is preserved without a second request: ${error.message}',
      () async {
        var requests = 0;
        await expectLater(
          readAttendanceHomeProjection(
            checkCurrent: () async {},
            read: (_) async {
              requests++;
              throw error;
            },
          ),
          throwsA(same(error)),
        );
        expect(requests, 1);
      },
    );
  }

  test('actor or session change stops the compatibility request', () async {
    var current = true, requests = 0;
    await expectLater(
      readAttendanceHomeProjection(
        checkCurrent: () async {
          if (!current) throw StateError('session changed');
        },
        read: (_) async {
          requests++;
          current = false;
          throw missingCategory;
        },
      ),
      throwsStateError,
    );
    expect(requests, 1);
  });

  test('a failed legacy request is never retried again', () async {
    var requests = 0;
    await expectLater(
      readAttendanceHomeProjection(
        checkCurrent: () async {},
        read: (_) async {
          requests++;
          throw missingCategory;
        },
      ),
      throwsA(same(missingCategory)),
    );
    expect(requests, 2);
  });
}

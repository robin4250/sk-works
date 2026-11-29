import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/attendance_selection_loader.dart';

void main() {
  const transition = PostgrestException(message: 'account_access_transition', code: '42501');
  test('reads run sequentially and only the rejected read retries', () async {
    final calls = <int>[];
    var attempts = 0;
    final values = await loadAttendanceSelectionValues(
      isCurrent: () => true,
      pause: (_) async {},
      reads: [
        () async { calls.add(1); return 'sites'; },
        () async { calls.add(2); if (attempts++ == 0) throw transition; return 'selection'; },
        () async { calls.add(3); return 'routes'; },
      ],
    );
    expect(calls, [1, 2, 2, 3]);
    expect(values, ['sites', 'selection', 'routes']);
  });
  test('persistent transition stops after three attempts', () async {
    var calls = 0;
    await expectLater(loadAttendanceSelectionValues(
      isCurrent: () => true, pause: (_) async {},
      reads: [() async { calls++; throw transition; }],
    ), throwsA(same(transition)));
    expect(calls, 3);
  });
  test('real access denial is never retried', () async {
    var calls = 0;
    const denial = PostgrestException(message: 'account_access_restricted', code: '42501');
    await expectLater(loadAttendanceSelectionValues(
      isCurrent: () => true, pause: (_) async {},
      reads: [() async { calls++; throw denial; }],
    ), throwsA(same(denial)));
    expect(calls, 1);
  });
  test('account switch during backoff prevents another request', () async {
    var current = true;
    var calls = 0;
    await expectLater(loadAttendanceSelectionValues(
      isCurrent: () => current,
      pause: (_) async { current = false; },
      reads: [() async { calls++; throw transition; }],
    ), throwsStateError);
    expect(calls, 1);
  });
}

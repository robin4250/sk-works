import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/prepared_past_attendance.dart';

void main() {
  Map<String, dynamic> row({String category = 'day'}) => {
    'worker_id': '10000000-0000-4000-8000-000000000001',
    'site_id': '20000000-0000-4000-8000-000000000001',
    'source_message_id': '30000000-0000-4000-8000-000000000001',
    'completion_source_message_id': '30000000-0000-4000-8000-000000000002',
    'worker_name': '試験太郎',
    'source_worker_label': '試験',
    'site_name': '検証現場',
    'work_date': '2026-11-20',
    'work_category': category,
    'man_days': 1,
    'overtime_hours': 0,
    'early_hours': 0,
    'night_hours': 0,
    'allowance_names': <String>[],
    'review_flags': <String>[],
    'evidence': {
      'roster': '11月20日${category == 'night' ? '夜勤' : ''}\n検証現場 試験',
      'completion': '検証現場 定時',
    },
  };
  PreparedPastAttendance decode(List<Map<String, dynamic>> rows) =>
      PreparedPastAttendance.decode(
        jsonEncode({
          'contract_version': 1,
          'company_id': '40000000-0000-4000-8000-000000000001',
          'group_id': '50000000-0000-4000-8000-000000000001',
          'rows': rows,
        }),
        now: DateTime.utc(2026, 11, 27),
      );

  test('day and night keep separate identities on the same date', () {
    final draft = decode([row(), row(category: 'night')]);
    expect(draft.days.length, 1);
    expect(draft.nights.length, 1);
    expect(
      PreparedPastAttendance.recordKey(draft.days.single),
      isNot(PreparedPastAttendance.recordKey(draft.nights.single)),
    );
    expect(
      PreparedPastAttendance.requestItem(draft.days.single)['notes'],
      contains('30000000-0000-4000-8000-000000000002'),
    );
  });
  test('duplicate work occurrence stops before any submission', () {
    expect(() => decode([row(), row()]), throwsFormatException);
  });
  for (final bad in ['2026-02-30', '2026-11-27', '2026-11-28']) {
    test('invalid or non-past date $bad rejected', () {
      expect(() => decode([row()..['work_date'] = bad]), throwsFormatException);
    });
  }
  test('unverified IDs, category, units and hours rejected', () {
    for (final change in <String, dynamic>{
      'worker_id': 'bad',
      'work_category': 'holiday',
      'man_days': 2,
      'overtime_hours': 25,
    }.entries) {
      expect(
        () => decode([row()..[change.key] = change.value]),
        throwsFormatException,
      );
    }
  });
  test('half day requires explicit original completion evidence', () {
    expect(() => decode([row()..['man_days'] = .5]), throwsFormatException);
    final half = row()..['man_days'] = .5;
    half['evidence']['completion'] = '検証現場 試験半人区';
    expect(decode([half]).days.single['man_days'], .5);
  });
  test('roster identity and shift mismatch rejected', () {
    expect(
      () => decode([row()..['source_worker_label'] = '他人']),
      throwsFormatException,
    );
    final wrong = row();
    wrong['evidence']['roster'] = '11月20日夜勤\n検証現場 試験';
    expect(() => decode([wrong]), throwsFormatException);
  });
}

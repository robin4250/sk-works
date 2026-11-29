import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('勤務修正 exposes retrospective 休み→有給 flow', () {
    final correction = File(
      'lib/features/attendance/bulk_attendance_correction_page.dart',
    ).readAsStringSync();
    final leave = File(
      'lib/features/attendance/paid_leave_correction_page.dart',
    ).readAsStringSync();
    expect(correction, source_match.literal('勤務修正'));
    expect(correction, source_match.literal('休み → 有給'));
    expect(leave, source_match.code('submitRetrospective'));
    expect(leave, source_match.code('!date.isAfter(todayDate)'));
  });
}

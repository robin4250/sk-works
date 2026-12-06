import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('today attendance supports English display', () {
    final source =
        File('lib/features/attendance/today_attendance_page.dart').readAsStringSync();

    expect(source, source_match.code("SkoLanguageController.isEnglish ? \"Today's Attendance\""));
    expect(source, source_match.code("'My Company"));
    expect(source, source_match.code("'Subcontractors"));
    expect(source, source_match.literal('Monthly attendance, allowances and overtime'));
    expect(source, source_match.literal('No attendance records for today yet.'));
    expect(source, source_match.literal('Working'));
    expect(source, source_match.literal('Clocked Out'));
    expect(source, source_match.literal('Retry'));
  });
}

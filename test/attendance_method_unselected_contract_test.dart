import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('attendance method starts unselected and blocks save until chosen', () {
    final selection = File(
      'lib/features/attendance/attendance_selection_page.dart',
    ).readAsStringSync();
    final verification = File(
      'lib/features/attendance/attendance_verification_page.dart',
    ).readAsStringSync();
    final repository = File(
      'lib/features/attendance/attendance_verification_repository.dart',
    ).readAsStringSync();

    expect(selection, source_match.code("String _mode = 'none';"));
    expect(selection, source_match.code("value: 'none'"));
    expect(selection, source_match.code("Text(SkoLanguageController.tr('未選択'))"));
    expect(selection, source_match.code("出勤方法を選択してください"));

    expect(verification, source_match.code("String _mode = 'none';"));
    expect(verification, source_match.code("value: 'none'"));
    expect(verification, source_match.code("出勤方法を選択してください"));

    expect(repository, source_match.code("this.verificationMode = 'none'"));
    expect(repository, source_match.literal("none' => '未選択"));
    expect(repository, source_match.code("scheduledToday ? 'gps_auto' : 'none'"));
  });
}

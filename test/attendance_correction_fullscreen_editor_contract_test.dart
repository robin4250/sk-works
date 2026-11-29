import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

void main() {
  test('attendance correction uses full screen editor instead of dialog', () {
    final source = File('lib/features/attendance/bulk_attendance_correction_page.dart').readAsStringSync();
    expect(source, source_match.code('_AttendanceCorrectionEditPage'));
    expect(source, source_match.code("title: Text(SkoLanguageController.tr('勤務修正入力')"));
    expect(source, source_match.code('keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag'));
    expect(source, source_match.code('MediaQuery.viewInsetsOf(context).bottom'));
    expect(source, source_match.code("label: Text(SkoLanguageController.tr('修正内容を保存'))"));
  });
}

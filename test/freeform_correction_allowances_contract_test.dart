import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('attendance correction uses freely addable allowance names', () {
    final page = File('lib/features/attendance/bulk_attendance_correction_page.dart').readAsStringSync();
    final repo = File('lib/features/attendance/attendance_correction_repository.dart').readAsStringSync();
    expect(page, source_match.literal('手当を追加'));
    expect(page, source_match.code('_allowances.add'));
    expect(page, source_match.code('_allowances.removeAt'));
    expect(page, source_match.code("'allowanceNames': allowanceNames"));
    expect(repo, source_match.literal('allowance_names'));
    expect(repo, source_match.code('allowanceNames'));
    expect(page, isNot(source_match.code("suffixText: '円'")));
  });
}

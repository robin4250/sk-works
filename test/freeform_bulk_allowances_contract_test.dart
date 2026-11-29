import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('past bulk attendance uses freely addable allowance names', () {
    final source = File(
      'lib/features/attendance/bulk_attendance_page.dart',
    ).readAsStringSync();
    expect(source, source_match.literal('手当を追加'));
    expect(source, source_match.code('details.addAllowance'));
    expect(source, source_match.code('details.removeAllowance'));
    expect(source, source_match.code("'allowanceNames': allowanceNames"));
    expect(source, isNot(source_match.code("suffixText: '円'")));
  });
}

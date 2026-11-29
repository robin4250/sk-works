import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('past bulk attendance signs once and submits through approval', () {
    final page =
        File('lib/features/attendance/bulk_attendance_page.dart').readAsStringSync();
    final repository = File(
      'lib/features/attendance/attendance_cloud_repository.dart',
    ).readAsStringSync();

    expect(page, source_match.literal('まとめてサインして申請'));
    expect(page, source_match.code('SignatureCapturePage'));
    expect(page, source_match.code('approvalRepository.submit'));
    expect(page, source_match.code('承認完了後に正式な出勤データへ反映'));

    // Current attendance schema keeps signature data out of attendance_entries.
    expect(repository, isNot(source_match.code("'signer_name':")));
    expect(repository, isNot(source_match.code("'signature_json':")));
    expect(repository, isNot(source_match.code("'signed_at':")));
  });
}

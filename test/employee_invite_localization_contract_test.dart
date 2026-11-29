import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('employee registration supports Japanese and English without changing auth', () {
    final page =
        File('lib/features/people/employee_invite_page.dart').readAsStringSync();

    expect(page, contains("SkoLanguageController.isEnglish"));
    expect(page, contains("Employee registration"));
    expect(page, contains("Create employee registration"));
    expect(page, contains("1. Copy temporary password"));
    expect(page, contains("Share by SMS or message"));
    expect(page, contains("Share QR code"));
    expect(page, contains("Register another employee"));
    expect(page, contains("Role after registration approval"));
    expect(page, contains("Cards and editing access"));
    expect(page, contains("Assign as Sub-administrator"));
    expect(page, contains("Assign as Approver"));
    expect(page, contains('repository.createInvite('));
    expect(page, source_match.code("requestedRole: widget.isViewerInvitation ? 'reader' : _makeSubAdmin ? 'manager' : 'viewer'"));
    expect(page, contains('requestedApprovalAssignee: _makeApprovalAssignee'));
  });
}

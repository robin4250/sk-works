import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Match the same source contract independently of dart format line breaks.
Matcher containsCode(String expected) => predicate<String>(
  (source) => source.replaceAll(RegExp(r'\s+'), '').contains(
    expected.replaceAll(RegExp(r'\s+'), ''),
  ),
  'contains code contract: $expected',
);

void main() {
  test('personal payroll statement entry is available to every signed-in role', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final page =
        File('lib/features/payroll/payroll_statements_page.dart').readAsStringSync();

    expect(app, source_match.code("key: 'payroll'"));
    expect(app, source_match.code("label: SkoLanguageController.tr('給与明細')"));
    expect(app, source_match.code("accessLabel: SkoLanguageController.tr('本人')"));
    expect(app, isNot(source_match.code("if (!_isAdmin)\n        _MenuAction(\n          key: 'payroll'")));
    expect(app, source_match.code("title: '給与明細'"));
    expect(app, source_match.code('PayrollStatementsPage()'));
    expect(page, source_match.code('loadMyStatements()'));
    expect(page, source_match.code('PayrollStatementPreviewPage'));
  });

  test('management payroll review remains separate from personal payroll', () {
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(app, source_match.code("key: 'payroll_review'"));
    expect(app, source_match.code("label: SkoLanguageController.tr('給料一覧')"));
    expect(app, source_match.code("title: '給料一覧'"));
    expect(app, containsCode('PayrollReviewPage(companyId: legacyOwnerCard ? null : _identity.companyId, onOpenSettings:'));
  });
}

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
  test('role-specific sensitive routes stay behind secondary authentication', () {
    final source = File('lib/app_v2.dart').readAsStringSync();

    expect(
      source,
      containsCode(
        "SecondaryProtectedPage(\n              title: '請求書',\n              child: InvoiceCloudPage(companyId: legacyOwnerCard ? null : _identity.companyId),",
      ),
    );
    expect(
      source,
      containsCode(
        "SecondaryProtectedPage(\n          title: '現場管理',\n          entryAccess: () => siteEntryAccess,\n          child: AdminSiteFinancialPage(entryAccess: siteEntryAccess,",
      ),
    );
    expect(
      source,
      containsCode(
        "const SecondaryProtectedPage(\n          title: '給与明細',\n          child: PayrollStatementsPage(),",
      ),
    );

    expect(
      source,
      isNot(
        containsCode(
          "title: '必要書類',\n          child: WorkerDocumentPage(),",
        ),
      ),
    );
    expect(
      source,
      isNot(
        containsCode(
          "title: '資格証',\n          child: QualificationCertificatePage(),",
        ),
      ),
    );

    expect(source, source_match.code("onOpenMap: _nestedActionKeys.contains('site_map')"));

    final secondary =
        File('lib/features/auth/secondary_protected_page.dart').readAsStringSync();
    expect(secondary, source_match.code('secondaryPasswordConfigured'));
    expect(secondary, source_match.code('setSecondaryPassword'));
    expect(secondary, source_match.code('verifySecondaryPassword'));
    expect(secondary, source_match.code('Face ID / Touch IDも使う'));
    expect(secondary, source_match.code('AppLifecycleState.paused'));
  });

  test('secondary password is not required by the global auth gate', () {
    final gate = File('lib/features/auth/auth_gate.dart').readAsStringSync();

    expect(gate, isNot(source_match.code('needsSecondaryPassword')));
    expect(gate, isNot(source_match.code('SecondaryPasswordSetupPage(')));
  });
}

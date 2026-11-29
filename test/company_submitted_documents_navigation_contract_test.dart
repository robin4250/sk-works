import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/company_submitted_documents_page.dart';

void main() {
  test(
    'company submitted documents use card access while external delivery retains its management gate',
    () {
      final app = File('lib/app_v2.dart').readAsStringSync();
      final home = File(
        'lib/features/home/friendly_home_content.dart',
      ).readAsStringSync();

      expect(app, contains("case 'company_documents':"));
      expect(app, contains("key: 'company_documents'"));
      expect(app, contains("SkoLanguageController.tr('会社データ')"));
      expect(
        app,
        source_match.code(
          "key == 'company_documents' && !_identity.can('can_view_card_company_documents')",
        ),
      );
      final normalized = app.replaceAll(RegExp(r'\s+'), ' ');
      expect(
        normalized,
        contains(
          "(key == 'company_deliveries' || key == 'company_delivery_inbox') && !_identity.isManagement",
        ),
        reason:
            'Company deliveries retain their management gate; trade documents use the separate explicit card',
      );
      expect(app, contains('HomeShortcut('));
      expect(home, contains("shortcut.access"));
      expect(app, contains("'company_documents',"));
      expect(app, contains('HomeShortcutAccess.admin'));
    },
  );
  test('administrators keep their existing page; delegates use scoped RLS', () {
    const company = '86000000-0000-0000-0000-000000000001';
    for (final role in ['owner', 'admin']) {
      final page = CompanySubmittedDocumentsPage.forMember(companyId: company, role: role)!;
      expect(page.companyId, isNull);
      expect(page.rlsContract61, false);
    }
    for (final role in ['manager', 'viewer']) {
      final page = CompanySubmittedDocumentsPage.forMember(companyId: company, role: role)!;
      expect(page.companyId, company);
      expect(page.rlsContract61, true);
    }
    for (final role in ['worker', 'employee', 'unknown']) {
      expect(CompanySubmittedDocumentsPage.forMember(companyId: company, role: role), isNull);
    }
    expect(CompanySubmittedDocumentsPage.forMember(companyId: null, role: 'owner'), isNull);
  });
}

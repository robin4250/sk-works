import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('payroll review list is connected through the explicit card grant', () {
    final app = read('lib/app_v2.dart');

    expect(
      app,
      source_match.code("import 'features/payroll/payroll_review_page.dart';"),
    );
    expect(app, source_match.code("case 'payroll_review':"));
    expect(app, source_match.code("title: '給料一覧'"));
    expect(
      app,
      source_match.code(
        'child: PayrollReviewPage(companyId: legacyOwnerCard ? null : _identity.companyId, onOpenBasisEarnings:',
      ),
    );
    expect(app, source_match.code("key: 'payroll_review'"));
    expect(app, source_match.code("label: SkoLanguageController.tr('給料一覧')"));
    expect(
      app,
      source_match.code("_identity.can('can_view_card_payroll_review')"),
    );
  });
}

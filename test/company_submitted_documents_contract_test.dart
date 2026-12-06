import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('company submitted documents reuse the secure company exchange', () {
    final page = File(
      'lib/features/people/company_submitted_documents_page.dart',
    ).readAsStringSync();
    final repository = File(
      'lib/features/people/company_submitted_document_repository.dart',
    ).readAsStringSync();

    expect(repository, source_match.code("'company_required_documents'"));
    expect(repository, source_match.code("'company-required-documents'"));
    expect(repository, source_match.code("'scope': 'upstream'"));
    expect(repository, source_match.code("update({'is_active': false})"));

    expect(
      page,
      source_match.code(
        "title: CompanyLogoText113(SkoLanguageController.tr('会社データ'))",
      ),
    );
    expect(page, source_match.code("'法人番号（任意・13桁、個人事業主は空欄）'"));
    expect(page, source_match.code("'銀行名'"));
    expect(page, source_match.code("'口座名義'"));
    expect(page, source_match.code("'kind': 'company'"));
    expect(page, source_match.code('resolveReceiveCode'));
    expect(page, source_match.code('送信内容の最終確認'));
    expect(page, source_match.code('FilePicker.pickFile'));
  });
}

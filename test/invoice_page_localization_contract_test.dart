import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('invoice cloud pages support English display', () {
    final source =
        File('lib/features/invoices/invoice_cloud_page.dart').readAsStringSync();

    expect(source, source_match.code("SkoLanguageController.isEnglish ? 'Invoices'"));
    expect(source, source_match.literal('Invoice Settings'));
    expect(source, source_match.literal('By Company'));
    expect(source, source_match.literal('All Companies'));
    expect(source, source_match.literal('Annual Preview'));
    expect(source, source_match.literal('Invoice Preview'));
    expect(source, source_match.code('InvoicePdfPreviewPage('));
    expect(source, source_match.literal('Retry'));
  });
}

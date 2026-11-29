import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('payment certificate pages support English display', () {
    final source = File(
      'lib/features/payroll/payment_certificates_page.dart',
    ).readAsStringSync();

    expect(source, source_match.code("SkoLanguageController.isEnglish ? 'Payment Certificates'"));
    expect(source, source_match.code("label: '支払証明書設定'"));
    final footer = File('lib/features/shared/related_action_footer.dart').readAsStringSync();
    final english = File('lib/international/languages/en/english_language_pack.dart').readAsStringSync();
    expect(footer, source_match.code('SkoLanguageController.tr(label)'));
    expect(english, source_match.code('Payment Certificate Settings'));
    expect(source, source_match.literal('subcontractor'));
    expect(source, source_match.literal('日給'));
    expect(source, source_match.literal('時給'));
    expect(source, source_match.literal('残業 1時間単価'));
    expect(source, source_match.literal('早出 1時間単価'));
    expect(source, source_match.literal('夜勤 1日単価'));
    expect(source, source_match.literal('Draft'));
    expect(source, source_match.literal('Finalized'));
    expect(source, source_match.literal('Print'));
  });
}

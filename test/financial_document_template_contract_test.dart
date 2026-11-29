import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('invoice PDF follows provided construction invoice template', () {
    final source = read('lib/features/invoices/invoice_pdf_service.dart');
    expect(source, source_match.literal('御\u3000請\u3000求\u3000書'));
    expect(source, source_match.code("'請求書番号：{value0}'"));
    expect(source, source_match.code('{"value0": invoice.invoiceNumber}'));
    expect(source, source_match.literal('御請求金額'));
    expect(source, source_match.code("'振込先："));
    expect(source, source_match.literal('件名 ／ 工期'));
    expect(source, source_match.literal('作業所名'));
    expect(source, source_match.literal('工事内容'));
    expect(source, source_match.literal('数量'));
    expect(source, source_match.literal('単価'));
    expect(source, source_match.literal('請求金額'));
    expect(source, source_match.literal('小計'));
    expect(source, source_match.literal('福利厚生費'));
    expect(source, source_match.literal('ご請求金額（税込）'));
  });

  test('payroll PDF uses adopted A4 payroll statement template', () {
    final source = read('lib/features/payroll/payroll_pdf_service.dart');
    expect(source, source_match.code('PdfPageFormat.a4,'));
    expect(source, source_match.literal('給 与 明 細 書'));
    expect(source, source_match.literal('S A L A R Y   S T A T E M E N T'));
    expect(source, source_match.literal('勤務実績'));
    expect(source, source_match.literal('2\u3000●\u3000支給（＋）'));
    expect(source, source_match.literal('3\u3000\u3000控除（－）'));
    expect(source, source_match.literal('支給合計（A）'));
    expect(source, source_match.literal('控除合計（B）'));
    expect(source, source_match.literal('差引支給額'));
  });

  test(
    'payment certificate follows provided construction payment template',
    () {
      final source = read(
        'lib/features/payroll/payment_certificate_pdf_service.dart',
      );
      expect(source, source_match.literal('工事代金支払明細書'));
      expect(source, source_match.literal('作\u3000業\u3000所\u3000名'));
      expect(source, source_match.literal('工\u3000事\u3000内\u3000容'));
      expect(source, source_match.literal('数\u3000量'));
      expect(source, source_match.literal('単\u3000価'));
      expect(source, source_match.literal('支払金額'));
      expect(source, source_match.literal('小計'));
      expect(source, source_match.literal('福利厚生費'));
    },
  );
}

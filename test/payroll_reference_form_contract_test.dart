import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';
import 'package:sk_works/features/payroll/payroll_pdf_service.dart';

void main() {
  test('payroll PDF follows the adopted A4 card design', () {
    final source = File(
      'lib/features/payroll/payroll_pdf_service.dart',
    ).readAsStringSync();
    for (final token in [
      'statement.documentTitle',
      '勤務実績',
      '2　●　支給（＋）',
      '3　　控除（－）',
      '支給合計',
      '控除合計',
      '差引支給額',
      '給与形態',
      '社員番号',
      '所属',
      '職種',
      '入社日',
      '_attendanceCards',
      '_moneyPanel',
      '_moneyExplanation',
      '_paymentDate(statement, detail)',
      'PdfPageFormat.a4,',
    ]) {
      expect(source, contains(token));
    }
    expect(source, contains('_customMoneyEntries(detail, direction: 1)'));
    expect(source, contains('_customMoneyEntries(detail, direction: -1)'));
  });

  test('payroll adopted design emphasizes net pay and adapts row height', () {
    final pdf = File(
      'lib/features/payroll/payroll_pdf_service.dart',
    ).readAsStringSync();
    expect(pdf, contains('fontSize: 12'));
    expect(pdf, contains('_yen(statement.netPay)'));
    expect(
      pdf,
      contains('final rowCount = visible.length < 15 ? 15 : visible.length'),
    );
    expect(pdf, contains('220.0 / rowCount'));
  });
  test(
    'shared PDF text uses each document title and retains the same money',
    () {
      PayrollStatementRecord record(Map<String, dynamic> detail) =>
          PayrollStatementRecord(
            id: 'title-fixture',
            companyName: 'Synthetic company',
            workerName: 'Synthetic worker',
            periodStart: DateTime(2026, 10),
            periodEnd: DateTime(2026, 10, 31),
            grossPay: 100000,
            deductions: 10000,
            netPay: 90000,
            detail: detail,
          );
      final payroll = record({});
      final allowance = record({'special_salary_policy_version': 1});
      expect(payroll.documentTitle, '給与明細書');
      expect(allowance.documentTitle, '手当明細書');
      for (final statement in [payroll, allowance]) {
        final text = PayrollPdfService.buildTextSnapshot(statement);
        expect(text.split('\n').first, statement.documentTitle);
        expect(text, contains('100,000'));
        expect(text, contains('10,000'));
        expect(text, contains('90,000'));
      }
    },
  );
}

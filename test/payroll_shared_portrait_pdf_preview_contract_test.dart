import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
void main() {
  test('payroll preview uses the same portrait A4 PDF builder', () {
    final s=File('lib/features/payroll/payroll_statements_page.dart').readAsStringSync();
    expect(s, contains('initialPageFormat: PdfPageFormat.a4,'));
    expect(s, isNot(contains('PdfPageFormat.a4.landscape')));
    expect(s.replaceAll(RegExp(r'\s+'), ' '),
        contains('build: (_) => _buildOutput(statement)'));
    final compact = s.replaceAll(RegExp(r'\s+'), ' ');
    expect(compact, contains('if (refresh == null) { return _pdfBytes.get(() => _buildStatementPdf(statement)); }'));
    expect(compact, contains('final fresh = await refresh(statement); return _buildStatementPdf(fresh);'));
    expect(s, contains('PayrollPdfService.buildPdf(statement, employmentContract: contract)'));
    expect(s, contains('allowPrinting: true'));
    expect(s, contains('allowSharing: true'));
  });
}

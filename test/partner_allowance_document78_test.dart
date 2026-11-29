import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';
import 'package:sk_works/features/payroll/payroll_pdf_service.dart';

void main() {
  test('separate allowance label preserves saved earnings and deductions', () {
    for (final allowance in [false, true]) {
      final statement = PayrollStatementRecord(
        id: 'sample',
        companyName: '発行会社',
        workerName: '対象者',
        periodStart: DateTime(2026, 12),
        periodEnd: DateTime(2026, 12, 31),
        grossPay: 90000,
        deductions: 12345,
        netPay: 77655,
        detail: {if (allowance) 'special_salary_policy_version': 4},
      );
      final text = PayrollPdfService.buildTextSnapshot(statement);
      expect(text.startsWith(allowance ? '手当明細書\n' : '給与明細書\n'), true);
      expect(statement.grossPay, 90000);
      expect(statement.deductions, 12345);
      expect(statement.netPay, 77655);
      expect(text, contains('77,655'));
    }
  });
}

import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';
import 'package:sk_works/features/payroll/payroll_statements_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  test('personal payslip pages support English display', () {
    final source = File(
      'lib/features/payroll/payroll_statements_page.dart',
    ).readAsStringSync();

    expect(
      source,
      source_match.code("SkoLanguageController.isEnglish ? 'Payslips'"),
    );
    expect(source, source_match.literal('No payslips have been issued yet.'));
    expect(
      source,
      source_match.code(
        "SkoLanguageController.isEnglish ? (statement.isPartnerAllowance ? 'Allowance statement' : 'Payslip') : SkoLanguageController.tr(statement.documentTitle)",
      ),
    );
    expect(source, source_match.code('PdfPreview('));
    expect(source, source_match.code('initialPageFormat: PdfPageFormat.a4,'));
    expect(source, source_match.literal('Confirmed'));
    expect(source, source_match.literal('Unconfirmed'));

    // Keep the personal-only repository boundary.
    expect(source, source_match.code('loadMyStatements()'));
  });
  testWidgets(
    'normal and partner preview AppBars use correct Japanese and English titles',
    (tester) async {
      addTearDown(
        () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          'ja',
        ),
      );
      for (final language in ['ja', 'en']) {
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        for (final partner in [false, true]) {
          final statement = PayrollStatementRecord(
            id: '$language-$partner',
            companyName: 'Synthetic company',
            workerName: 'Synthetic worker',
            periodStart: DateTime(2026, 10),
            periodEnd: DateTime(2026, 10, 31),
            grossPay: 100000,
            deductions: 10000,
            netPay: 90000,
            detail: partner ? {'special_salary_policy_version': 1} : {},
          );
          await tester.pumpWidget(
            MaterialApp(
              home: PayrollStatementPreviewPage(
                key: ValueKey(statement.id),
                statement: statement,
                allowMonthConfirmation: false,
                includeEmploymentContract: false,
                previewBuilder: (_) => const Text('Synthetic PDF placeholder'),
              ),
            ),
          );
          await tester.pump();
          final expected = language == 'en'
              ? (partner ? 'Allowance statement' : 'Payslip')
              : (partner ? '手当明細書' : '給与明細書');
          expect(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(expected),
            ),
            findsOneWidget,
          );
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

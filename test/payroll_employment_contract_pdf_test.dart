import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/features/expenses/expense_claim.dart';
import 'package:sk_works/features/expenses/expense_detail_pdf.dart';
import 'package:sk_works/features/expenses/expense_document_repository.dart';
import 'package:sk_works/features/payroll/payroll_pdf_service.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final month = DateTime(2026, 11);
  PayrollStatementRecord statement({
    int revision = 3,
    String state = 'finalized',
  }) => PayrollStatementRecord(
    id: 'test-payroll',
    companyName: 'テスト会社',
    workerName: 'テスト従業員',
    periodStart: month,
    periodEnd: DateTime(2026, 11, 30),
    issuedAt: DateTime(2026, 12, 25),
    grossPay: 20000,
    deductions: 0,
    netPay: 20000,
    workflowState: state,
    revision: revision,
    detail: {'基本給': 20000, 'company_seal_enabled': false},
  );

  final contract = PayrollEmploymentContractPage(
    statementId: 'test-payroll',
    statementRevision: 3,
    imageBytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4//8/AAX+Av4N70a4AAAAAElFTkSuQmCC',
    ),
  );

  test('only the matching finalized statement accepts the contract', () async {
    await expectLater(
      PayrollPdfService.buildPdf(
        statement(revision: 4),
        employmentContract: contract,
      ),
      throwsStateError,
    );
    await expectLater(
      PayrollPdfService.buildPdf(
        statement(state: 'draft'),
        employmentContract: contract,
      ),
      throwsStateError,
    );
  });

  test(
    'renders an optional second page and preserves the payroll-only export',
    () async {
      final font = pw.Font.ttf(
        ByteData.sublistView(
          await File(
            'assets/fonts/company-seal/NotoSansJP-Bold.ttf',
          ).readAsBytes(),
        ),
      );
      final expenses = ExpenseDocumentDetails(
        kind: ExpenseDocument.payroll,
        documentId: 'test-payroll',
        subjectId: 'test-worker',
        month: month,
        claims: ExpenseClaims(companyId: 'test-company', claims: const []),
      );
      final linkedContract = await PayrollEmploymentContractPage.fromDocument(
        {
          'layout': 'a4_typeset',
          'workplace': '東京都墨田区の工事現場',
          'duties': '足場の組立・解体',
          'values': {
            'name': '給与PDF検証 従業員',
            'signedOn': '2026年11月9日',
            'period': '2026-11-09～2027-10-31',
          },
          'positions': {
            'name': [.21, .128],
            'signedOn': [.69, .106],
            'period': [.365, .224],
          },
          'issuer': {
            'name': '給与PDF検証 発行元（架空）',
            'representative_name': '検証 太郎',
            'postal_code': '000-0000',
            'address': '検証用住所',
            'phone': '00-0000-0000',
          },
        },
        statementId: 'test-payroll',
        statementRevision: 3,
      );
      for (final includeContract in [false, true]) {
        final bytes = await PayrollPdfService.buildPdf(
          statement(),
          expenseDetails: expenses,
          regularFont: font,
          boldFont: font,
          employmentContract: includeContract ? linkedContract : null,
        );
        final pageCount = RegExp(
          r'/Type\s*/Page\b',
        ).allMatches(latin1.decode(bytes)).length;
        expect(pageCount, includeContract ? 2 : 1);
        final output = Platform.environment['SKO_CONTRACT_PDF_TEST_DIR'];
        if (output != null && includeContract) {
          await File('$output/payroll-contract.pdf').writeAsBytes(bytes);
        }
      }
    },
  );
  test(
    'field-based contract needs a registered issuer instead of a scanned default',
    () async {
      await expectLater(
        PayrollEmploymentContractPage.fromDocument(
          {'values': <String, String>{}, 'positions': <String, Object>{}},
          statementId: 'test-payroll',
          statementRevision: 3,
        ),
        throwsStateError,
      );
      await expectLater(
        PayrollEmploymentContractPage.fromDocument(
          {
            'values': <String, String>{},
            'positions': <String, Object>{},
            'issuer': {'name': '   '},
          },
          statementId: 'test-payroll',
          statementRevision: 3,
        ),
        throwsStateError,
      );
    },
  );

  test(
    'clean registered issuer stays frozen and employee footer remains handwriting space',
    () async {
      final issuer = <String, String>{
        'name': '登録会社検証 株式会社第二建設',
        'representative_name': '登録代表 検証太郎',
        'postal_code': '000-0000',
        'address': '登録情報の検証住所',
        'phone': '00-0000-0000',
      };
      final page = await PayrollEmploymentContractPage.fromDocument(
        {
          // No layout or background in a legacy field snapshot: use clean typeset,
          // never the reference scan with a different company's printed name.
          'values': {
            'name': '直筆欄確認 従業員',
            'signedOn': '2026年11月29日',
            'period': '2026年11月29日～2027年11月28日',
            'dailyPay': '4500',
          },
          'positions': {
            'name': [.21, .128],
            'signedOn': [.69, .106],
            'period': [.365, .224],
            'dailyPay': [.4, .426],
          },
          'issuer': issuer,
        },
        statementId: 'test-payroll',
        statementRevision: 3,
      );
      issuer['name'] = '別会社への変更は保存済み原本に反映しない';
      final font = pw.Font.ttf(
        ByteData.sublistView(
          await File(
            'assets/fonts/company-seal/NotoSansJP-Bold.ttf',
          ).readAsBytes(),
        ),
      );
      final doc = pw.Document(
        theme: pw.ThemeData.withFont(base: font, bold: font),
      );
      page.appendTo(doc);
      final bytes = await doc.save();
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(bytes)).length,
        1,
      );
      final fields = PayrollEmploymentContractPage.issuerFields({
        'name': '登録会社',
        'representative_name': '登録代表',
      });
      final footer = fields.where((f) => f.y >= 740).toList();
      expect(footer.every((f) => f.x >= 327), isTrue);
      expect(footer.any((f) => f.value == '登録代表' && f.y == 799), isTrue);
      final output = Platform.environment['SKO_CONTRACT_PDF_TEST_DIR'];
      if (output != null) {
        await File(
          '$output/employment-registered-company.pdf',
        ).writeAsBytes(bytes);
      }
    },
  );

  test(
    'unregistered representative stays blank without inventing a person or title',
    () async {
      final page = await PayrollEmploymentContractPage.fromDocument(
        {
          'layout': 'a4_typeset',
          'values': <String, String>{},
          'positions': <String, Object>{},
          'issuer': {'name': '登録会社のみ'},
        },
        statementId: 'test-payroll',
        statementRevision: 3,
      );
      expect(page.statementRevision, 3);
      final fields = PayrollEmploymentContractPage.issuerFields({
        'name': '登録会社のみ',
      });
      expect(
        fields
            .where((f) => f.y == 168 || f.y == 799)
            .every((f) => f.value.isEmpty),
        isTrue,
      );
    },
  );
  test(
    'explicit historical image without issuer metadata remains available',
    () async {
      final page = await PayrollEmploymentContractPage.fromDocument(
        {
          'values': <String, String>{},
          'positions': <String, Object>{},
          'background':
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4//8/AAX+Av4N70a4AAAAAElFTkSuQmCC',
        },
        statementId: 'historical-approved-statement',
        statementRevision: 1,
      );
      expect(page.statementId, 'historical-approved-statement');
      final pdf = pw.Document();
      page.appendTo(pdf);
      final bytes = await pdf.save();
      expect(bytes.length, greaterThan(100));
    },
  );
}

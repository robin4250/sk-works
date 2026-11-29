import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/domain/invoice_engine.dart';
import 'package:sk_works/features/expenses/expense_claim.dart';
import 'package:sk_works/features/expenses/expense_detail_pdf.dart';
import 'package:sk_works/features/expenses/expense_document_repository.dart';
import 'package:sk_works/features/invoices/invoice_pdf_service.dart';
import 'package:sk_works/features/invoices/invoice_settings_repository.dart';
import 'package:sk_works/features/payroll/payment_certificate_pdf_service.dart';
import 'package:sk_works/features/payroll/payment_certificate_repository.dart';
import 'package:sk_works/features/shared/company_seal_pdf.dart';
import 'package:sk_works/features/shared/invoice_payment_card_session.dart';
import 'package:sk_works/features/shared/trade_document_attachment.dart';
import 'trade_document_form_draft_test.dart' show formBody;

// Unit port: no token, Auth request or RPC. Financial verification stays observable;
// any legacy attachment read fails immediately rather than returning a fake success.
class _FinancialOnlyScope implements InvoicePaymentCardSession {
  _FinancialOnlyScope(this.client);
  @override
  final SupabaseClient client;
  @override
  void dispose() {}
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected financial port call');
  int financialReads = 0;
  int attachmentReads = 0;
  @override
  Future<void> verifyInvoice(String id, String revision) async {
    financialReads++;
    expect(id, 'saved-invoice');
    expect(revision, '2026-10-31T00:00:00Z');
  }

  @override
  Future<void> refresh() async {}
  @override
  Future<Map<String, dynamic>> workspace() async => {
    'invoices': [
      {'id': 'saved-invoice'},
    ],
  };
  @override
  Future<Object?> rpc(
    String action,
    Map<String, dynamic> params, {
    bool edit = false,
    bool paymentV2 = false,
  }) async {
    expect(edit, false);
    expect(params['p_invoice_id'], 'saved-invoice');
    if (action == 'invoice_approval_status_rows_v2') return <Object>[];
    if (action == 'invoice_stamp_surname_rows') {
      return {'enabled': false, 'names': <Object>[]};
    }
    throw StateError('Unexpected financial RPC');
  }

  @override
  Future<InvoiceSettingsData> invoiceSettings() async =>
      const InvoiceSettingsData(
        companyName: '本文会社',
        taxRate: 10,
        welfareRate: 0,
        templateTitle: '請求書',
        footerNote: '',
        bankName: '',
        bankBranch: '',
        bankAccountType: '',
        bankAccountNumber: '',
        bankAccountHolder: '',
        companySealEnabled: false,
      );
  @override
  Future<void> verifyPayment(String id, int revision) async {
    financialReads++;
    expect(id, 'saved-payment');
    expect(revision, 3);
  }

  @override
  Future<ExpenseDocumentDetails> expenseDetails(
    ExpenseDocument kind,
    String id,
    DateTime month, {
    int? revision,
    String? updatedAt,
  }) async => ExpenseDocumentDetails(
    kind: kind,
    documentId: id,
    subjectId: 'partner',
    month: month,
    claims: ExpenseClaims(companyId: 'company', claims: []),
  );
  @override
  Future<TradeDocumentAttachment?> savedAppendix(
    String kind,
    String id,
    String revision,
  ) async {
    attachmentReads++;
    throw StateError('Legacy attachment workspace unavailable');
  }

  @override
  Future<void> verifyAppendix(
    String kind,
    String id,
    String revision,
    TradeDocumentAttachment? expected,
  ) async {
    attachmentReads++;
    throw StateError('Legacy attachment verification unavailable');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'saved invoice verifies financial revision despite unavailable legacy attachment workspace',
    () async {
      final client = SupabaseClient(
        'http://127.0.0.1:1',
        'unused-public-unit-key',
      );
      final scope = _FinancialOnlyScope(client);
      addTearDown(() async {
        scope.dispose();
        await client.dispose();
      });
      final font = await CompanySealPdf.loadFont();
      final invoice = InvoiceCalculationResult(
        invoiceId: 'saved-invoice',
        documentUpdatedAt: '2026-10-31T00:00:00Z',
        customerId: '取引先',
        billingPeriod: '2026年10月',
        detailMode: InvoiceDetailMode.consolidatedOnly,
        siteCalculations: const [],
        taxRateBps: 1000,
        subtotalYenOverride: 100000,
        taxYenOverride: 10000,
        grandTotalYenOverride: 110000,
      );
      final bytes = await InvoicePdfService.buildPdf(
        [invoice],
        cardSession: scope,
        regularFont: font,
        boldFont: font,
        allowLegacyApprovalInitialization: false,
      );
      expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
      expect(scope.financialReads, 2);
      expect(scope.attachmentReads, 0);
    },
  );
  test(
    'saved payment remains readable with a failed legacy attachment workspace',
    () async {
      final client = SupabaseClient(
        'http://127.0.0.1:1',
        'unused-public-unit-key',
      );
      final scope = _FinancialOnlyScope(client);
      addTearDown(() async {
        scope.dispose();
        await client.dispose();
      });
      final font = await CompanySealPdf.loadFont();
      final bytes = await PaymentCertificatePdfService.buildPdf(
        PaymentCertificateRecord(
          id: 'saved-payment',
          partnerCompanyName: '取引先',
          periodStart: DateTime(2026, 10),
          periodEnd: DateTime(2026, 10, 31),
          grossAmount: 110000,
          deductions: 0,
          netAmount: 110000,
          status: 'draft',
          revision: 3,
          payerCompanySealEnabled: false,
        ),
        cardSession: scope,
        regularFont: font,
        boldFont: font,
      );
      expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
      expect(scope.financialReads, 2);
      expect(scope.attachmentReads, 0);
    },
  );
  test(
    'financial PDFs exclude supplied historical documents and retain body amounts',
    () async {
      final font = await CompanySealPdf.loadFont();
      final body = formBody()..['kind'] = 'acceptance';
      body['work_name'] = 'LEGACY_APPENDIX_MUST_NOT_RENDER';
      final historical = TradeDocumentAttachment.fromJson({
        'version': 7,
        'payload': body,
      });
      final before = jsonEncode(historical.payload);
      const settings = InvoiceSettingsData(
        companyName: '金融本文会社',
        taxRate: 10,
        welfareRate: 0,
        templateTitle: '請求書',
        footerNote: '',
        bankName: '',
        bankBranch: '',
        bankAccountType: '',
        bankAccountNumber: '',
        bankAccountHolder: '',
        companySealEnabled: false,
      );
      final invoice = InvoiceEngine.calculate(
        customerId: '金融本文取引先',
        invoiceId: 'body-only',
        billingPeriod: '2026年10月',
        detailMode: InvoiceDetailMode.consolidatedOnly,
        sites: const [
          SiteInvoiceCalculation(
            siteId: 'site',
            siteName: '本文工事',
            lines: [
              InvoiceLine(label: '工事', quantity: 1, unitPriceYen: 100000),
            ],
          ),
        ],
        taxRateBps: 1000,
      );
      var missingAttachmentCalls = 0;
      final invoiceBytes = await InvoicePdfService.buildPdf(
        [invoice],
        settings: settings,
        regularFont: font,
        boldFont: font,
        approvalsByInvoice: const {'body-only': []},
        acceptanceByInvoice: {'body-only': historical},
        onMissingLockedAcceptance: () {
          missingAttachmentCalls++;
          throw StateError('old attachment unavailable');
        },
      );
      // A historical document with an unrelated month cannot block a saved financial body.
      final payment = PaymentCertificateRecord(
        id: 'body-only',
        partnerCompanyName: '金融本文取引先',
        periodStart: DateTime(2026, 11),
        periodEnd: DateTime(2026, 11, 30),
        grossAmount: 110000,
        deductions: 0,
        netAmount: 110000,
        status: 'draft',
        revision: 1,
        payerCompanySealEnabled: false,
      );
      final paymentBytes = await PaymentCertificatePdfService.buildPdf(
        payment,
        regularFont: font,
        boldFont: font,
        orderAttachment: historical,
      );
      final temporary = Directory.systemTemp.createTempSync(
        'sko-financial-only64-',
      );
      addTearDown(() => temporary.deleteSync(recursive: true));
      for (final entry in {
        'invoice': invoiceBytes,
        'payment': paymentBytes,
      }.entries) {
        final file = File('${temporary.path}/${entry.key}.pdf')
          ..writeAsBytesSync(entry.value);
        final inspected = await Process.run('python', [
          '-c',
          'import fitz,json,sys; d=fitz.open(sys.argv[1]); print(json.dumps({"pages":len(d),"text":"".join(p.get_text() for p in d)},ensure_ascii=False))',
          file.path,
        ]);
        expect(inspected.exitCode, 0, reason: inspected.stderr.toString());
        final result = jsonDecode(inspected.stdout.toString()) as Map;
        expect(result['pages'], 1, reason: entry.key);
        expect(result['text'], contains('110,000'));
        expect(
          result['text'],
          isNot(contains('LEGACY_APPENDIX_MUST_NOT_RENDER')),
        );
        expect(result['text'], isNot(contains('注文書')));
        expect(result['text'], isNot(contains('注文請書')));
      }
      expect(missingAttachmentCalls, 0);
      expect(jsonEncode(historical.payload), before);
      expect(invoice.grandTotalYen, 110000);
    },
    skip: Platform.environment['SKO_PDF_FONT_PATH'] == null
        ? 'Requires dedicated PDF/font environment'
        : false,
  );

  test(
    'financial preview paths have no legacy appendix workspace or order actions',
    () {
      for (final path in [
        'lib/features/invoices/invoice_pdf_service.dart',
        'lib/features/payroll/payment_certificate_pdf_service.dart',
      ]) {
        final source = File(path).readAsStringSync();
        for (final forbidden in [
          'savedAppendix(',
          'verifyAppendix(',
          'loadWorkspace(',
          'InvoiceOrderAcceptancePdf.append',
          'PaymentOrderPdf.append',
          'openTradeDocumentConfirmation(',
        ]) {
          expect(
            source,
            isNot(contains(forbidden)),
            reason: '$path: $forbidden',
          );
        }
      }
      final invoice = File(
        'lib/features/invoices/invoice_pdf_service.dart',
      ).readAsStringSync();
      final payment = File(
        'lib/features/payroll/payment_certificates_page.dart',
      ).readAsStringSync();
      for (final label in ['請書入力', '請書保存・印刷', '承認済み請書']) {
        expect(invoice, isNot(contains(label)));
      }
      for (final label in ['注文書入力', '注文書保存・印刷', '承認済み注文書']) {
        expect(payment, isNot(contains(label)));
      }
      expect(invoice, contains('await repository.approve(invoice.invoiceId)'));
      expect(invoice, contains('ExpenseDetailPdf.append'));
      expect(
        File(
          'lib/features/payroll/payment_certificate_pdf_service.dart',
        ).readAsStringSync(),
        contains('ExpenseDetailPdf.append'),
      );
    },
  );
}

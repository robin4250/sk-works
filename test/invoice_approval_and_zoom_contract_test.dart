import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test(
    'invoice confirmers are configurable from one to three registered users',
    () {
      final page = read('lib/features/invoices/invoice_settings_page.dart');
      final repo = read(
        'lib/features/invoices/invoice_approval_repository.dart',
      );
      final sql = read(
        'supabase/migrations/20261005081500_invoice_approval_workflow.sql',
      );

      expect(page, source_match.code("'請求書の承認者'"));
      expect(page, source_match.code("'承認者は1～3名で設定してください'"));
      expect(page, source_match.code("'承認者は最大3名です'"));
      expect(repo, source_match.code("'invoice_approver_rows'"));
      expect(repo, source_match.code("'set_invoice_approvers'"));
      expect(sql, source_match.code('position between 1 and 3'));
      final latest = read(
        'supabase/migrations/20261007221757_invoice_stamp_policy_and_approval_history.sql',
      );
      expect(
        latest,
        source_match.code('invoice approvers must contain 1 to 3 users'),
      );
      expect(
        sql,
        source_match.code('approver must be a registered company user'),
      );
      expect(sql, source_match.code("cm.role::text='owner'"));
    },
  );

  test('invoice approval is audited and final only after every approver', () {
    final sql = read(
      'supabase/migrations/20261005081500_invoice_approval_workflow.sql',
    );

    expect(sql, source_match.code('invoice_approval_audit'));
    expect(sql, source_match.code("'approved'"));
    expect(sql, source_match.code("status<>'approved'"));
    expect(sql, source_match.code('approval_finalized_at'));
    expect(sql, source_match.code("'invoice_approval'"));
    expect(sql, source_match.code("'月末の請求書を確認して承認してください。'"));
  });

  test(
    'notification uses a dedicated target entry and keeps the existing preview',
    () {
      final notifications = read(
        'lib/features/notifications/notifications_page.dart',
      );
      final notice = read(
        'lib/features/invoices/invoice_notification_page.dart',
      );
      expect(
        notifications,
        source_match.code("'invoice_approval' => InvoiceNotificationPage("),
      );
      expect(
        notifications,
        source_match.code("invoiceId: item.actionId ?? ''"),
      );
      expect(notice, source_match.code('InvoicePreviewPage('));
    },
  );

  test('invoice PDF keeps adopted v8 recipient panel and A4 geometry', () {
    final pdf = read('lib/features/invoices/invoice_pdf_service.dart');
    expect(pdf, source_match.code('box(28, 80, 266, 96)'));
    expect(pdf, source_match.code('invoice.customerId'));
    expect(pdf, source_match.code('御中'));
    expect(pdf, source_match.code('margin: pw.EdgeInsets.zero'));
    expect(pdf, source_match.code('box(316, 80,'));
    expect(pdf, source_match.code('const gridBottom = 669.8898'));
  });

  test(
    'invoice surname-only stamps retain roles and immutable audit dates in records',
    () {
      final pdf = read('lib/features/invoices/invoice_pdf_service.dart');
      final migration = read(
        'supabase/migrations/20261007221757_invoice_stamp_policy_and_approval_history.sql',
      );
      expect(pdf, source_match.code('確 認 印'));
      expect(pdf, source_match.code('approvals[i].approved'));
      expect(pdf, source_match.code('_legacyApprovalStamp(record)'));
      expect(pdf, source_match.code('record.stampDisplayDate'));
      final model = read(
        'lib/features/invoices/invoice_approval_repository.dart',
      );
      expect(model, source_match.code('DateTime? get stampDisplayDate'));
      expect(model, source_match.code('final String stampRole;'));
      expect(model, source_match.code('final DateTime? approvedAt;'));
      expect(model, source_match.code('final String name;'));
      expect(pdf, source_match.code('CompanySealPdf.build('));
      expect(pdf, isNot(source_match.code('companySealImage')));
      expect(
        pdf,
        isNot(source_match.code('record.approvedAt ?? DateTime.now()')),
      );
      expect(migration, source_match.code('display_date_override'));
      expect(migration, source_match.code('invoice_stamp_date_mode'));
      expect(migration, source_match.code('stamp_role text'));
      expect(migration, source_match.code('cancel_invoice_approval'));
      expect(migration, source_match.code('invoice_approval_audit'));
      expect(pdf, source_match.code('for (var i = 0; i < 3; i++)'));
    },
  );

  test(
    'invoice preview uses the exact shared PDF bytes while payroll keeps zoom',
    () {
      final invoice = read('lib/features/invoices/invoice_pdf_service.dart');
      final payroll = read('lib/features/payroll/payroll_statements_page.dart');
      expect(invoice, source_match.code('child: _InvoicePdfZoomView('));
      expect(
        invoice,
        source_match.code('Printing.raster(widget.pdfBytes, dpi: 120)'),
      );
      expect(invoice, isNot(source_match.code('child: _ExactInvoiceScreen(')));
      expect(
        invoice,
        source_match.code("'A4を画面幅に合わせて表示します。プレビュー上で拡大・縮小できます。'"),
      );
      expect(payroll, source_match.code('InteractiveViewer('));
      expect(payroll, source_match.code('TransformationController'));
      expect(payroll, source_match.code('minScale: 1'));
      expect(payroll, source_match.code('maxScale: 5'));
    },
  );

  test('preview print and share keep the same PDF builders', () {
    final invoice = read('lib/features/invoices/invoice_pdf_service.dart');
    final payroll = read('lib/features/payroll/payroll_statements_page.dart');

    expect(invoice, source_match.code('InvoicePdfService.buildPdf('));
    expect(invoice, source_match.code('Printing.layoutPdf('));
    expect(invoice, source_match.code('Printing.sharePdf('));
    expect(payroll, source_match.code('_buildStatementPdf(statement)'));
    expect(
      payroll,
      source_match.code(
        'PayrollPdfService.buildPdf(statement, employmentContract: contract)',
      ),
    );
    expect(payroll, source_match.code('allowPrinting: true'));
    expect(payroll, source_match.code('allowSharing: true'));
  });

  test('invoice screen preview renders the complete shared PDF output', () {
    final invoice = read('lib/features/invoices/invoice_pdf_service.dart');
    expect(invoice, source_match.code('InvoicePdfService.buildPdf('));
    expect(
      invoice,
      source_match.code('Printing.raster(widget.pdfBytes, dpi: 120)'),
    );
    expect(invoice, source_match.code('minScale: 1'));
    expect(invoice, source_match.code('maxScale: 5'));
    expect(invoice, isNot(source_match.code('child: _ExactInvoiceScreen(')));
  });
}

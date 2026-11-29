import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('recent device regressions stay fixed together', () {
    final prereg = read(
      'supabase/migrations/20261006193110_activate_preregistered_employees.sql',
    );
    final invite = read('supabase/functions/create-employee-invite/index.ts');
    final personnel = read(
      'supabase/migrations/20261006192517_worker_personnel_approvers_one_to_three.sql',
    );
    final approvalsHub = read('lib/features/approvals/approvals_hub_page.dart');
    final siteApprovals = read(
      'lib/features/sites/site_information_approvals_page.dart',
    );
    final payrollTarget = read(
      'supabase/migrations/20261006190922_payroll_adjustment_latest_statement_period.sql',
    );
    final payrollPdf = read('lib/features/payroll/payroll_pdf_service.dart');
    final invoicePreview = read(
      'lib/features/invoices/invoice_pdf_service.dart',
    );

    // Employees registered with name + phone must be management-visible before
    // first-login linkage, and the invite flow must not hide them again.
    expect(prereg, source_match.literal('active'));
    expect(prereg, source_match.code("status='inactive'"));
    expect(prereg, source_match.code('user_id is null'));
    expect(invite, source_match.code('status: "active"'));
    expect(invite, isNot(source_match.code('status: "inactive"')));

    // Personnel changes use a configurable 1-3 approver workflow.
    expect(personnel, source_match.code('worker_personnel_approvers'));
    expect(personnel, source_match.code('between 1 and 3'));
    expect(personnel, source_match.code('required_approvals'));
    expect(personnel, source_match.code('v_count>=v_required'));

    // Site information/completion requests must be reachable from 承認待ち.
    expect(approvalsHub, source_match.literal('現場データの承認待ち'));
    expect(approvalsHub, source_match.code('SiteInformationApprovalsPage'));
    expect(siteApprovals, source_match.code('loadInformationRequests'));
    expect(siteApprovals, source_match.code('reviewInformationRequest'));

    // Payroll adjustments target an existing payslip period and deductions are
    // rendered both for fixed names and freeform adjustment labels.
    expect(
      payrollTarget,
      source_match.code('payroll_adjustment_latest_statement_period'),
    );
    expect(payrollTarget, source_match.code('order by ps.period_end desc'));
    expect(payrollPdf, source_match.code("MapEntry<String, Object?>('道具代'"));
    expect(
      payrollPdf,
      source_match.code('final adjustmentDeductions = _customMoneyEntries'),
    );
    expect(
      payrollPdf,
      source_match.code('...adjustmentDeductions.entries.map('),
    );

    // Invoice zoom must use the same PDF raster in a bounded viewport.
    // A missing viewport height previously made the A4 content vanish.
    // Saved and inline-edited invoices use the same PDF source for every output.
    expect(invoicePreview, source_match.code('List<InvoiceCalculationResult> get _invoices => widget.invoiceEdits?.value ?? widget.invoices;'));
    expect(invoicePreview, source_match.code('child: _InvoicePdfZoomView('));
    expect(
      invoicePreview,
      source_match.code('Printing.raster(widget.pdfBytes, dpi: 120)'),
    );
    expect(
      invoicePreview,
      source_match.code(
        'onLayout: (_) async { _actorLease.verify(); return widget.cardSession == null ? pdfBytes : InvoicePdfService.buildPdf(_invoices, title: widget.title, cardSession: widget.cardSession); }',
      ),
    );
    expect(
      invoicePreview,
      source_match.code(
        'bytes: widget.cardSession == null ? pdfBytes : await InvoicePdfService.buildPdf(_invoices, title: widget.title, cardSession: widget.cardSession),',
      ),
    );
    expect(invoicePreview, source_match.code('while (rows.length < 35)'));
    expect(
      invoicePreview,
      isNot(source_match.code('child: _ExactInvoiceScreen(')),
    );
    expect(
      invoicePreview,
      isNot(source_match.code('transformationController: _zoomController')),
    );
  });
}

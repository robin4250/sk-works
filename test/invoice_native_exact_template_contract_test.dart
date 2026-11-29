import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('screen print and share use the exact same formal invoice PDF bytes', () {
    final s = File(
      'lib/features/invoices/invoice_pdf_service.dart',
    ).readAsStringSync();
    expect(
      s,
      source_match.code('final pdfBytes = await InvoicePdfService.buildPdf('),
    );
    // Saved and inline-edited invoices use the same PDF source for every output.
    expect(s, source_match.code('List<InvoiceCalculationResult> get _invoices => widget.invoiceEdits?.value ?? widget.invoices;'));
    expect(s, source_match.code('child: _InvoicePdfZoomView('));
    expect(s, source_match.code('Printing.raster(widget.pdfBytes, dpi: 120)'));
    expect(s, isNot(source_match.code('child: _ExactInvoiceScreen(')));
    expect(
      s,
      source_match.code(
        'onLayout: (_) async { _actorLease.verify(); return widget.cardSession == null ? pdfBytes : InvoicePdfService.buildPdf(_invoices, title: widget.title, cardSession: widget.cardSession); }',
      ),
    );
    expect(
      s,
      source_match.code(
        'bytes: widget.cardSession == null ? pdfBytes : await InvoicePdfService.buildPdf(_invoices, title: widget.title, cardSession: widget.cardSession),',
      ),
    );
    expect(s, source_match.code('while (rows.length < 35)'));
    expect(s, source_match.code('pageIndex * 35'));
    expect(s, source_match.code('Printing.raster(widget.pdfBytes, dpi: 120)'));
  });
}

import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('invoice preview renders the exact shared PDF bytes', () {
    final s = File('lib/features/invoices/invoice_pdf_service.dart')
        .readAsStringSync();
    // Saved and inline-edited invoices use the same PDF source for every output.
    expect(s, source_match.code('List<InvoiceCalculationResult> get _invoices => widget.invoiceEdits?.value ?? widget.invoices;'));
    expect(s, source_match.code('child: _InvoicePdfZoomView('));
    expect(s, source_match.code('Printing.raster(widget.pdfBytes, dpi: 120)'));
    expect(s, source_match.code('minScale: 1'));
    expect(s, source_match.code('maxScale: 5'));
    expect(s, source_match.code('constraints.maxHeight'));
    expect(s, source_match.code('onLayout: (_) async { _actorLease.verify(); return widget.cardSession == null ? pdfBytes : InvoicePdfService.buildPdf(_invoices, title: widget.title, cardSession: widget.cardSession); }'));
    expect(s, source_match.code('bytes: widget.cardSession == null ? pdfBytes : await InvoicePdfService.buildPdf(_invoices, title: widget.title, cardSession: widget.cardSession),'));
    expect(s, isNot(source_match.code('child: _ExactInvoiceScreen(')));
    expect(s, source_match.code('Printing.layoutPdf('));
    expect(s, source_match.code('Printing.sharePdf('));
  });
}

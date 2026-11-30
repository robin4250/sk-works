import '../../branding/company_logo113.dart';
import '../../branding/company_logo_pdf113.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'document_layout87.dart';
import 'document_input_validation123.dart';

class DocumentPdf87 {
  static (double, double) _paper(double width, double height) {
    for (final f in [
      PdfPageFormat.a4,
      PdfPageFormat.a3,
      PdfPageFormat.letter,
    ]) {
      if ((width - f.width).abs() < 0.75 && (height - f.height).abs() < 0.75) {
        return (f.width, f.height);
      }
      if ((width - f.height).abs() < 0.75 && (height - f.width).abs() < 0.75) {
        return (f.height, f.width);
      }
    }
    return (width, height);
  }

  /// Rasterization is sequential; original PDF remains a separate immutable asset.
  static Stream<DocumentPage87> pages(Uint8List bytes) async* {
    await for (final p in Printing.raster(bytes, dpi: 144)) {
      final size = _paper(p.width / 2, p.height / 2);
      yield DocumentPage87(size.$1, size.$2, await p.toPng());
    }
  }

  static Future<DocumentPage87> page(
    Uint8List bytes,
    int index, {
    double? width,
    double? height,
  }) async {
    final image = await Printing.raster(bytes, pages: [index], dpi: 144).first;
    final size = _paper(image.width / 2, image.height / 2);
    return DocumentPage87(
      width ?? size.$1,
      height ?? size.$2,
      await image.toPng(),
    );
  }

  static Future<Uint8List> flatten(
    List<DocumentPage87> pages,
    List<DocumentElement87> elements,
    Map<String, Uint8List> stamps,
  ) async {
    await CompanyLogo113.ensureLoaded();
    if (pages.isEmpty) throw StateError('PDF pages unavailable');
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'),
    );
    final pdf = pw.Document();
    final measureContext = pw.Context(
      document: pdf.document,
    ).inheritFrom(pw.ThemeData.base());
    for (final e in elements) {
      validateDocumentInput123(e);
      if (e.page < 0 || e.page >= pages.length) {
        throw StateError('Invalid page');
      }
      final paper = pages[e.page];
      if (e.x < 0 ||
          e.y < 0 ||
          e.x + e.width > paper.width ||
          e.y + e.height > paper.height) {
        throw StateError('Placement exceeds paper bounds');
      }
      if (e.kind == 'text' && e.displayText.isNotEmpty) {
        // Measure with the same PDF font/layout engine as output. Flutter's
        // extra line leading incorrectly rejected short original kana fields.
        final measure = CompanyLogoPdf113.text(
          e.displayText,
          tightBounds: true,
          textAlign: switch (e.textAlign) {
            'right' => pw.TextAlign.right,
            'center' => pw.TextAlign.center,
            _ => pw.TextAlign.left,
          },
          style: pw.TextStyle(font: font, fontSize: e.fontSize),
        );
        measure.layout(measureContext, pw.BoxConstraints(maxWidth: e.width));
        final overflow = measure.box!.height > e.height;
        if (overflow) {
          throw StateError(
            '入力欄「${documentFieldLabel123(e)}」：文字が枠に収まりません。文字を減らすか枠・文字サイズを調整してください。',
          );
        }
      }
    }
    for (var i = 0; i < pages.length; i++) {
      final page = pages[i];
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(page.width, page.height),
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Stack(
            children: [
              pw.Positioned.fill(
                child: pw.Image(pw.MemoryImage(page.png), fit: pw.BoxFit.fill),
              ),
              for (final e in elements.where((e) => e.page == i))
                pw.Positioned(
                  left: e.x,
                  top: e.y,
                  child: pw.Transform.rotate(
                    angle: e.rotation,
                    child: pw.SizedBox(
                      width: e.width,
                      height: e.height,
                      child: e.kind == 'text'
                          ? CompanyLogoPdf113.text(
                              e.displayText,
                              textAlign: switch (e.textAlign) {
                                'right' => pw.TextAlign.right,
                                'center' => pw.TextAlign.center,
                                _ => pw.TextAlign.left,
                              },
                              style: pw.TextStyle(
                                font: font,
                                fontSize: e.fontSize,
                              ),
                            )
                          : pw.Image(
                              pw.MemoryImage(
                                stamps[e.assetId] ??
                                    (throw StateError('Stamp unavailable')),
                              ),
                              fit: pw.BoxFit.contain,
                            ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return pdf.save();
  }
}

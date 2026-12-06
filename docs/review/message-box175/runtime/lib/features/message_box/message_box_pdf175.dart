import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'message_box_repository172.dart';

String messageBoxPdfName175(MessageBoxEntry172 entry) =>
    'SKO-message-${entry.id.substring(0, 8)}.pdf';

/// Uses bundled Japanese fonts; private message text never goes to a font service.
Future<Uint8List> messageBoxPdf175(
  MessageBoxEntry172 entry, {
  required bool english,
  Uint8List? image,
  String? imageName,
}) async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/company-seal/NotoSansJP-Bold.ttf'),
  );
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  final label = english ? 'Message box' : '伝言BOX';
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      maxPages: 40 + entry.body.length ~/ 100,
      header: (_) => pw.Text(
        'SKO / $label',
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
      ),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          '${c.pageNumber} / ${c.pagesCount}',
          style: const pw.TextStyle(fontSize: 9),
        ),
      ),
      build: (_) => [
        pw.SizedBox(height: 16),
        pw.Text(
          entry.title,
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 16),
        if (image != null) ...[
          pw.Text(imageName ?? '', style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 8),
          pw.SizedBox(
            height: 590,
            child: pw.Center(
              child: pw.Image(pw.MemoryImage(image), fit: pw.BoxFit.contain),
            ),
          ),
        ] else ...[
          pw.Paragraph(
            text: entry.body,
            style: const pw.TextStyle(fontSize: 11),
          ),
          if (entry.files.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text(
              english ? 'Attachments (saved separately)' : '添付一覧（ファイルは個別に保存）',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            for (final file in entry.files)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 6),
                child: pw.Text(
                  '${file.name}  (${(file.size / 1024).ceil()} KB)',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
          ],
        ],
      ],
    ),
  );
  return doc.save();
}

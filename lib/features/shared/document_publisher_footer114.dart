import 'package:pdf/widgets.dart' as pw;

/// Publisher attribution only. Registered issuing company data stays separate.
class DocumentPublisherFooter114 {
  const DocumentPublisherFooter114._();
  static const text = '（株）SKOJAPAN.com';
  static pw.Widget positioned(pw.Font font) => pw.Positioned(
    right: 34,
    bottom: 14,
    child: pw.Text(text, style: pw.TextStyle(font: font, fontSize: 7)),
  );
}

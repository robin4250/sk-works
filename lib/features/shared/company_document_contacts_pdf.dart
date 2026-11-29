import '../../branding/company_logo_pdf113.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../domain/company_document_contact.dart';

/// Explicit business-contact lines from the document's own company snapshot.
/// Bounded rows fit long values without clipping or replacing saved content.
class CompanyDocumentContactsPdf {
  const CompanyDocumentContactsPdf._();
  static pw.Widget build(
    List<CompanyDocumentContact> contacts, {
    double fontSize = 6,
    double rowHeight = 10,
  }) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: contacts
        .map(
          (contact) => pw.SizedBox(
            height: rowHeight,
            child: pw.FittedBox(
              fit: pw.BoxFit.scaleDown,
              alignment: pw.Alignment.centerLeft,
              child: CompanyLogoPdf113.text(
                contact.displayLine,
                style: pw.TextStyle(fontSize: fontSize),
              ),
            ),
          ),
        )
        .toList(),
  );
}

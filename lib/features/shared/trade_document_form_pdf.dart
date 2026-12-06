import 'package:pdf/widgets.dart' as pw;

import '../../domain/trade_document_form_draft.dart';
import '../../domain/company_document_contact.dart';
import 'trade_document_form_pdf_v1.dart';
import 'trade_document_form_pdf_v2.dart';
import 'trade_document_form_pdf_v3.dart';
import 'trade_document_form_pdf_v4.dart';

/// Explicit form schema selects its frozen renderer, never its current status,
/// company profile, date, or app release. Missing fields remain the original v1.
class TradeDocumentFormPdf {
  const TradeDocumentFormPdf._();
  // Contact-note envelopes were introduced after v1 was frozen. Decode only
  // that transport metadata at the boundary; ordinary historical payloads
  // reach the immutable renderer unchanged and the saved map is never edited.
  static Map<String, dynamic> _legacyDisplayPayload(
    Map<String, dynamic> payload,
  ) {
    final notes = payload['notes']?.toString() ?? '';
    final displayed = CompanyDocumentContact.displayedNotes(notes);
    return displayed == notes ? payload : {...payload, 'notes': displayed};
  }

  static bool _v4(Map<String, dynamic> payload) =>
      payload.containsKey('form_fields') &&
      TradeDocumentFormFields.fromJson(
            payload['form_fields'],
          ).toJson()['schema'] ==
          4;
  static bool _v3(Map<String, dynamic> payload) =>
      payload.containsKey('form_fields') &&
      TradeDocumentFormFields.fromJson(
            payload['form_fields'],
          ).toJson()['schema'] ==
          3;
  static bool _v2(Map<String, dynamic> payload) =>
      payload.containsKey('form_fields') &&
      TradeDocumentFormFields.fromJson(
            payload['form_fields'],
          ).toJson()['schema'] ==
          2;
  static Future<void> append(
    pw.Document document,
    Map<String, dynamic> payload, {
    required pw.Font regularFont,
    required pw.Font boldFont,
  }) => _v4(payload)
      ? TradeDocumentFormPdfV4.append(
          document,
          payload,
          regularFont: regularFont,
          boldFont: boldFont,
        )
      : _v3(payload)
      ? TradeDocumentFormPdfV3.append(
          document,
          payload,
          regularFont: regularFont,
          boldFont: boldFont,
        )
      : _v2(payload)
      ? TradeDocumentFormPdfV2.append(
          document,
          payload,
          regularFont: regularFont,
          boldFont: boldFont,
        )
      : TradeDocumentFormPdfV1.append(
          document,
          _legacyDisplayPayload(payload),
          regularFont: regularFont,
          boldFont: boldFont,
        );
  static Future<pw.Widget> buildCanvas(
    Map<String, dynamic> payload, {
    required pw.Font regularFont,
    required pw.Font boldFont,
  }) => _v4(payload)
      ? TradeDocumentFormPdfV4.buildCanvas(
          payload,
          regularFont: regularFont,
          boldFont: boldFont,
        )
      : _v3(payload)
      ? TradeDocumentFormPdfV3.buildCanvas(
          payload,
          regularFont: regularFont,
          boldFont: boldFont,
        )
      : _v2(payload)
      ? TradeDocumentFormPdfV2.buildCanvas(
          payload,
          regularFont: regularFont,
          boldFont: boldFont,
        )
      : TradeDocumentFormPdfV1.buildCanvas(
          _legacyDisplayPayload(payload),
          regularFont: regularFont,
          boldFont: boldFont,
        );
}

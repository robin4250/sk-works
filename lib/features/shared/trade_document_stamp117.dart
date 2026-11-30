import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../branding/company_logo113.dart';
import '../../domain/trade_document_terms_snapshot.dart';
import 'company_seal_pdf.dart';
import 'trade_document_attachment.dart';
import 'trade_document_form_pdf.dart';
import 'trade_document_terms_pdf.dart';
import 'trade_document_output_layout.dart';

/// A local output annotation. It is never a company seal setting, an approval
/// event, a contract record, or a mutation of a saved original.
class TradeDocumentStamp117 {
  TradeDocumentStamp117({
    required this.assetId,
    required Uint8List png,
    this.x = 360,
    this.y = 160,
    this.side = 64,
  }) : png = Uint8List.fromList(png).asUnmodifiableView() {
    validate();
  }
  final String assetId;
  final Uint8List png;
  final double x, y, side;
  void validate() {
    if (assetId.isEmpty ||
        png.isEmpty ||
        png.length > 8 * 1024 * 1024 ||
        !x.isFinite ||
        !y.isFinite ||
        !side.isFinite ||
        side < 12 ||
        side > 200 ||
        x < 0 ||
        y < 0 ||
        x + side > PdfPageFormat.a4.width ||
        y + side > PdfPageFormat.a4.height) {
      throw const FormatException('印鑑の画像・配置・大きさを確認してください。');
    }
  }

  TradeDocumentStamp117 moved(double nextX, double nextY, double nextSide) =>
      TradeDocumentStamp117(
        assetId: assetId,
        png: png,
        x: nextX.clamp(0, PdfPageFormat.a4.width - nextSide).toDouble(),
        y: nextY.clamp(0, PdfPageFormat.a4.height - nextSide).toDouble(),
        side: nextSide,
      );
}

Future<Uint8List> renderTradeDocumentStamps117(
  Map<String, dynamic> payload,
  List<TradeDocumentStamp117> stamps,
  TradeDocumentOutputLayout layout,
) async {
  if (stamps.isEmpty || stamps.length > 8) {
    throw const FormatException('印鑑は1〜8個で指定してください。');
  }
  TradeDocumentAttachment.fromJson({'version': 1, 'payload': payload});
  TradeDocumentTermsSnapshot.fromJson(payload['contract_terms']);
  for (final stamp in stamps) {
    stamp.validate();
  }
  await CompanyLogo113.ensureLoaded();
  final font = await CompanySealPdf.loadFont();
  return composeTradeDocumentOutput(
    layout: layout,
    frontA4: () async => pw.Stack(
      children: [
        await TradeDocumentFormPdf.buildCanvas(
          payload,
          regularFont: font,
          boldFont: font,
        ),
        for (final stamp in stamps)
          pw.Positioned(
            left: stamp.x,
            top: stamp.y,
            child: pw.SizedBox(
              width: stamp.side,
              height: stamp.side,
              child: pw.Image(
                pw.MemoryImage(stamp.png),
                fit: pw.BoxFit.contain,
              ),
            ),
          ),
      ],
    ),
    termsA4: () async => TradeDocumentTermsPdf.buildCanvas(
      payload,
      regularFont: font,
      boldFont: font,
    ),
  );
}

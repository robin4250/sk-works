import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/domain/trade_document_form_draft.dart';
import 'package:sk_works/features/shared/trade_document_form_pdf.dart';
import 'package:sk_works/features/shared/trade_document_terms_pdf.dart';
import 'package:sk_works/features/shared/document_publisher_footer114.dart';
import 'trade_document_form_draft_test.dart' show formBody;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final schema in [1, 2]) {
    for (final kind in ['order', 'acceptance']) {
      test(
        'publisher footer is separate from registered issuer on $kind schema$schema',
        () async {
          final p = formBody()..['kind'] = kind;
          p['issuer'] = {
            'name': '登録会社検証社',
            'address': '登録住所',
            'representative_name': '登録代表者',
          };
          if (schema == 2) {
            final fields = TradeDocumentFormFields.empty().toJson();
            fields['schema'] = 2;
            fields['issuer_representative_title'] = '';
            fields['amount_description'] = '';
            p['form_fields'] = fields;
          }
          final before = jsonEncode(p);
          final font = pw.Font.ttf(
            ByteData.sublistView(
              await File(
                'assets/fonts/company-seal/NotoSansJP-Bold.ttf',
              ).readAsBytes(),
            ),
          );
          final pdf = pw.Document(
            theme: pw.ThemeData.withFont(base: font, bold: font),
          );
          await TradeDocumentFormPdf.append(
            pdf,
            p,
            regularFont: font,
            boldFont: font,
          );
          TradeDocumentTermsPdf.append(
            pdf,
            p,
            regularFont: font,
            boldFont: font,
          );
          final bytes = await pdf.save();
          expect(jsonEncode(p), before);
          expect(
            RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(bytes)).length,
            2,
          );
          expect(DocumentPublisherFooter114.text, '（株）SKOJAPAN.com');
          final output = Platform.environment['SKO_CONTRACT_PDF_TEST_DIR'];
          if (output != null) {
            await File(
              '$output/publisher-$kind-v$schema.pdf',
            ).writeAsBytes(bytes);
          }
        },
      );
    }
  }
}

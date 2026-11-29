import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/domain/company_seal_design.dart';
import 'package:sk_works/domain/company_seal_snapshot.dart';
import 'package:sk_works/features/chat/line_historical_amount_preview.dart';
import 'package:sk_works/features/chat/line_historical_invoice_edit.dart';
import 'package:sk_works/features/invoices/invoice_pdf_service.dart';
import 'package:sk_works/features/invoices/invoice_settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final output = Platform.environment['SKO_HISTORICAL_PDF_QA_DIR'];
  test(
    'existing adopted PDF layout renders edited historical invoices',
    () async {
      final directory = Directory(output!)..createSync(recursive: true);
      final regular = pw.Font.ttf(
        ByteData.sublistView(
          File('assets/fonts/web-ui/NotoSansJP-Regular.ttf').readAsBytesSync(),
        ),
      );
      final bold = pw.Font.ttf(
        ByteData.sublistView(
          File(
            'assets/fonts/company-seal/NotoSansJP-Bold.ttf',
          ).readAsBytesSync(),
        ),
      );
      final seal = CompanySealSnapshot.forPreview({
        'id': CompanySealDesign.companyId,
        'name': CompanySealDesign.companyName,
        'company_seal_style': 'png_sumida_v1_worn',
      });
      const settings = InvoiceSettingsData(
        companyName: 'すみだ建設株式会社',
        taxRate: 10,
        welfareRate: 15,
        templateTitle: '請求書',
        footerNote: '',
        bankName: '検証用銀行',
        bankBranch: '検証用支店',
        bankAccountType: '普通',
        bankAccountNumber: '0000000',
        bankAccountHolder: '検証用',
      );
      for (final month in [DateTime(2025, 1), DateTime(2026, 9)]) {
        final initial = LineHistoricalInvoiceEdit.fromPreview(
          month,
          lineHistoricalAmountPreview([
            {
              'site_id': 'site',
              'site_name': '元の現場名',
              'work_category': 'day',
              'man_days': 1,
              'overtime_hours': 2,
              'early_hours': 1,
              'allowance_names': ['鉄骨'],
              'confirmed': true,
            },
          ]),
        );
        final site = initial.sites.single;
        final edited = initial.withSite(
          0,
          site.copyWith(
            name: '東京都中央区日本橋再開発工事Ａ街区建設現場',
            lines: [
              site.lines.first.copyWith(quantity: 2, unitPriceYen: 40000),
              ...site.lines.skip(1),
            ],
          ),
        );
        final invoice = edited.invoice(seal: seal);
        expect(invoice.grandTotalYen, 124444);
        final bytes = await InvoicePdfService.buildPdf(
          [invoice],
          settings: settings,
          regularFont: regular,
          boldFont: bold,
        );
        expect(bytes.length, greaterThan(10000));
        await File(
          '${directory.path}/${historicalInvoiceNumber(month)}.pdf',
        ).writeAsBytes(bytes);
      }
    },
    skip: output == null
        ? 'Set SKO_HISTORICAL_PDF_QA_DIR for rendering QA.'
        : false,
  );
}

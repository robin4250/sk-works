import 'package:sk_works/domain/trade_document_form_draft.dart';
import 'package:sk_works/domain/trade_document_terms_snapshot.dart';
import 'package:sk_works/features/shared/trade_document_form_pdf.dart';
import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/domain/company_document_contact.dart';
import 'package:sk_works/domain/invoice_engine.dart';
import 'package:sk_works/features/invoices/invoice_pdf_service.dart';
import 'package:sk_works/features/invoices/invoice_settings_repository.dart';
import 'package:sk_works/features/payroll/payment_certificate_pdf_service.dart';
import 'package:sk_works/features/payroll/payment_certificate_repository.dart';
import 'package:sk_works/features/payroll/payroll_pdf_service.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';
import 'package:sk_works/features/payroll/payment_order_pdf.dart';
import 'package:sk_works/features/invoices/invoice_order_acceptance_pdf.dart';
import 'package:sk_works/features/shared/trade_document_attachment.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fontPath = Platform.environment['SKO_PDF_FONT_PATH'];
  test(
    'five business document families render only explicit saved business contacts',
    () async {
      final font = pw.Font.ttf(
        ByteData.sublistView(File(fontPath!).readAsBytesSync()),
      );
      const contacts = [
        CompanyDocumentContact(label: 'ホームページ', value: 'https://sumida.cc'),
        CompanyDocumentContact(label: 'Instagram', value: '@company_sample'),
      ];
      final raw = contacts.map((e) => e.toJson()).toList();
      final files = <String, List<int>>{};
      final invoice = InvoiceEngine.calculate(
        customerId: '検証先',
        billingPeriod: '2026-10',
        detailMode: InvoiceDetailMode.consolidatedOnly,
        sites: [],
        documentContacts: contacts,
        documentContactsFrozen: true,
      );
      files['invoice'] = await InvoicePdfService.buildPdf(
        [invoice],
        regularFont: font,
        boldFont: font,
        settings: const InvoiceSettingsData(
          companyName: 'すみだ建設株式会社',
          taxRate: 10,
          welfareRate: 0,
          templateTitle: '請求書',
          footerNote: '',
          bankName: '',
          bankBranch: '',
          bankAccountType: '',
          bankAccountNumber: '',
          bankAccountHolder: '',
          companyPhone: '03-3633-3110',
          companyFax: '03-0000-0012',
          companySealEnabled: false,
        ),
      );
      files['certificate'] = await PaymentCertificatePdfService.buildPdf(
        PaymentCertificateRecord(
          id: 'fixture',
          partnerCompanyName: '検証先',
          periodStart: DateTime(2026, 10),
          periodEnd: DateTime(2026, 10, 31),
          grossAmount: 20000,
          deductions: 0,
          netAmount: 20000,
          status: 'draft',
          revision: 1,
          payerCompanyName: 'すみだ建設株式会社',
          payerCompanySealEnabled: false,
          documentContacts: contacts,
        ),
        regularFont: font,
        boldFont: font,
      );
      files['payroll'] = await PayrollPdfService.buildPdf(
        PayrollStatementRecord(
          id: 'fixture',
          companyName: 'すみだ建設株式会社',
          workerName: '検証対象',
          periodStart: DateTime(2026, 10),
          periodEnd: DateTime(2026, 10, 31),
          grossPay: 10000,
          deductions: 0,
          netPay: 10000,
          detail: {
            'company_seal_enabled': false,
            'company_document_contacts': raw,
          },
        ),
        regularFont: font,
        boldFont: font,
      );
      for (final kind in ['order', 'acceptance']) {
        final p = <String, dynamic>{
          'version': 1,
          'kind': kind,
          'month': '2026-10',
          'issue_date': '2026-10-16',
          'order_date': '2026-10-15',
          'period_start': '2026-10-01',
          'period_end': '2026-10-31',
          'total_amount_yen': 110000,
          'tax_amount_yen': 10000,
          'work_name': '検証工事',
          'work_address': '検証現場',
          'intro_text': '検証用',
          'acceptance_text': '検証用',
          'payment_conditions': '翌月払い',
          'notes': '',
          'issuer': {
            'name': 'すみだ建設株式会社',
            'address': '東京都墨田区',
            'corporate_number': '',
            'representative_name': '検証代表',
            'phone': '',
            'fax': '',
            'document_contacts': raw,
          },
          'counterparty': {
            'name': '検証会社',
            'address': '東京都',
            'corporate_number': '',
            'representative_name': '検証担当',
          },
          'company_seal_enabled': false,
        };
        final doc = pw.Document(
          theme: pw.ThemeData.withFont(base: font, bold: font),
        );
        final attachment = TradeDocumentAttachment.fromJson({
          'version': 1,
          'payload': p,
        });
        if (kind == 'order') {
          await PaymentOrderPdf.append(
            doc,
            attachment,
            regularFont: font,
            boldFont: font,
          );
        } else {
          await InvoiceOrderAcceptancePdf.append(
            doc,
            attachment,
            regularFont: font,
            boldFont: font,
          );
        }
        files[kind] = await doc.save();
        for (final schema in [1, 2]) {
          final maxContacts = [
            CompanyDocumentContact(label: 'HP', value: 'v' * 160),
            CompanyDocumentContact(label: 'LINE', value: 'l' * 160),
          ];
          final paper = TradeDocumentFormDraft.fromPayload(
            {
              ...p,
              'contract_terms': TradeDocumentTermsSnapshot.reference,
              'issuer': Map<String, dynamic>.from(p['issuer'] as Map)
                ..remove('document_contacts'),
              'notes': CompanyDocumentContact.notesWithContacts(
                '手入力' * 200,
                maxContacts,
              ),
            },
            allowAmountEditing: true,
            initializeExtendedFields: schema == 2,
          ).payload;
          final formDoc = pw.Document(
            theme: pw.ThemeData.withFont(base: font, bold: font),
          );
          final canvas = await TradeDocumentFormPdf.buildCanvas(
            paper,
            regularFont: font,
            boldFont: font,
          );
          formDoc.addPage(
            pw.Page(margin: pw.EdgeInsets.zero, build: (_) => canvas),
          );
          files['$kind-form$schema-max'] = await formDoc.save();
        }
      }
      final folder = Directory(
        Platform.environment['SKO_PDF_OUTPUT_DIR'] ??
            Directory.systemTemp.createTempSync('contacts76-').path,
      )..createSync(recursive: true);
      for (final entry in files.entries) {
        final file = File('${folder.path}/contacts76-${entry.key}.pdf')
          ..writeAsBytesSync(entry.value);
        final report = await Process.run(
          Platform.environment['SKO_PDF_PYTHON'] ?? 'python3',
          [
            '-c',
            "import fitz,sys,json;p=fitz.open(sys.argv[1]);print(json.dumps({'text': ''.join(x.get_text() for x in p),'pages':len(p),'contacts':[{'text':s['text'],'bbox':s['bbox']} for x in p for b in x.get_text('dict')['blocks'] for l in b.get('lines',[]) for s in l['spans'] if 'https://sumida.cc' in s['text'] or '@company_sample' in s['text']]}))",
            file.path,
          ],
        );
        expect(report.exitCode, 0, reason: report.stderr.toString());
        final data = jsonDecode(report.stdout.toString()) as Map;
        final text = (data['text'] as String).replaceAll(RegExp(r'\s+'), '');
        if (entry.key.contains('-max')) {
          expect(text, contains('手入力' * 200), reason: entry.key);
          expect(
            RegExp('v{160}').allMatches(text),
            hasLength(1),
            reason: entry.key,
          );
          expect(text, contains('l' * 160), reason: entry.key);
          expect(
            text,
            isNot(contains('#')),
            reason: 'Internal marker must not appear in PDF',
          );
          continue;
        }
        expect(text, contains('https://sumida.cc'), reason: entry.key);
        expect(text, contains('@company_sample'), reason: entry.key);
        expect(text, contains('ホームページ'), reason: entry.key);
        if (entry.key == 'invoice') {
          final rows = (data['contacts'] as List).cast<Map>();
          expect(rows, hasLength(2));
          for (final row in rows) {
            final b = (row['bbox'] as List).cast<num>();
            expect(b[0], greaterThanOrEqualTo(50));
            expect(b[2], lessThanOrEqualTo(365.3));
            expect(b[1], greaterThanOrEqualTo(744.8));
            expect(b[3], lessThanOrEqualTo(814.9));
          }
          expect(
            ((rows[1]['bbox'] as List)[1] as num) -
                ((rows[0]['bbox'] as List)[1] as num),
            closeTo(10.5, .1),
          );
        }
        expect(data['pages'], 1, reason: entry.key);
        expect(text, isNot(contains('personal@example.com')));
      }
    },
    skip: fontPath == null ? 'Embedded Japanese font required' : false,
  );
  test(
    'invoice long contact continuation retains readable text within pages',
    () async {
      final font = pw.Font.ttf(
        ByteData.sublistView(File(fontPath!).readAsBytesSync()),
      );
      final contacts = [
        CompanyDocumentContact(
          label: '連絡窓口名称' * 4,
          value: ('長い連絡内容' * 27).substring(0, 160),
        ),
        CompanyDocumentContact(
          label: 'ホームページ',
          value: 'https://example.invalid/${'a' * 136}',
        ),
      ];
      for (final extended in [false, true]) {
        final active = extended
            ? contacts
            : const [
                CompanyDocumentContact(
                  label: 'ホームページ',
                  value: 'https://sumida.cc',
                ),
                CompanyDocumentContact(
                  label: 'Instagram',
                  value: '@sumida_sample',
                ),
              ];
        final invoice = InvoiceEngine.calculate(
          customerId: '検証先',
          billingPeriod: '2026-10',
          detailMode: InvoiceDetailMode.consolidatedOnly,
          sites: [],
          documentContacts: active,
          documentContactsFrozen: true,
        );
        final bytes = await InvoicePdfService.buildPdf(
          [invoice],
          regularFont: font,
          boldFont: font,
          settings: InvoiceSettingsData(
            companyName: extended ? '長い名称の会社' * 8 : 'すみだ建設株式会社',
            companyPostalCode: '130-0003',
            companyAddress: extended ? '東京都墨田区横川の長い建物名' * 10 : '東京都墨田区横川1-9-1',
            companyPhone: '03-3633-3110',
            companyFax: '03-0000-0012',
            taxRate: 10,
            welfareRate: 0,
            templateTitle: '請求書',
            footerNote: '',
            bankName: '',
            bankBranch: '',
            bankAccountType: '',
            bankAccountNumber: '',
            bankAccountHolder: '',
          ),
        );
        final directory =
            Platform.environment['SKO_PDF_OUTPUT_DIR'] ??
            Directory.systemTemp.path;
        final file = File(
          '$directory/invoice76-${extended ? 'maximum-continuation' : 'sumida-two-contacts'}-v8.pdf',
        );
        await file.writeAsBytes(bytes);
        final check = await Process.run(
          Platform.environment['SKO_PDF_PYTHON'] ?? 'python3',
          [
            '-c',
            '''import fitz,sys,json
p=fitz.open(sys.argv[1]);bad=[];sizes=[];issuer=[]
for i,x in enumerate(p):
 for b in x.get_text('dict')['blocks']:
  for l in b.get('lines',[]):
   for s in l['spans']:
    a=s['bbox']
    if a[0]<0 or a[1]<0 or a[2]>x.rect.width+.1 or a[3]>x.rect.height+.1:bad.append([i,s['text'],a])
    if i>0:sizes.append(s['size'])
    if i==0 and s['color']!=0xff0000 and a[1]>744.8 and a[0]<377:issuer.append(a)
print(json.dumps({'pages':len(p),'bad':bad,'sizes':sizes,'issuer':issuer,'text':[''.join(x.get_text().split()) for x in p]}))''',
            file.path,
          ],
        );
        expect(check.exitCode, 0, reason: check.stderr.toString());
        final data = jsonDecode(check.stdout.toString()) as Map;
        expect(data['pages'], extended ? 2 : 1);
        expect(data['bad'], isEmpty);
        if (!extended) {
          for (final bounds in data['issuer'] as List) {
            expect((bounds as List)[2], lessThanOrEqualTo(365.3));
            expect(bounds[3], lessThanOrEqualTo(814.9));
          }
        }
        final text = (data['text'] as List).join();
        for (final contact in active) {
          expect(text, contains(contact.value));
        }
        if (extended) {
          expect(
            (data['sizes'] as List).cast<num>().every((size) => size >= 8),
            isTrue,
          );
          expect((data['text'] as List)[1], isNot(contains('振込先')));
          expect((data['text'] as List)[1], isNot(contains('確認印')));
        }
      }
    },
    skip: fontPath == null,
  );
}

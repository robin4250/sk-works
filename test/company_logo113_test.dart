import 'package:sk_works/features/invoices/invoice_pdf_service.dart';
import 'package:sk_works/features/invoices/invoice_settings_repository.dart';
import 'package:sk_works/domain/invoice_engine.dart';
import 'dart:io';
import 'package:pdf/widgets.dart' as pw;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/data/supabase_backend.dart';
import 'package:sk_works/branding/company_logo113.dart';
import 'package:sk_works/branding/company_logo_text113.dart';
import 'package:sk_works/branding/company_logo_pdf113.dart';
import 'package:sk_works/branding/company_logo_seed113.dart';
import 'package:sk_works/branding/company_logo_image113.dart';
import 'own_bank_account_repository_test.dart' as auth;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var enabled = true, calls = 0;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channel in [
      'com.llfbandit.app_links/events',
      'com.llfbandit.app_links/methods',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(channel),
        (call) async => null,
      );
    }
    await SupabaseBackend.initializeForTesting(
      url: 'https://logo-fixture.invalid',
      publishableKey: 'synthetic-public',
      httpClient: MockClient((r) async {
        if (r.url.path.endsWith('/company_logos113')) {
          calls++;
          return http.Response(
            jsonEncode([
              {
                'company_id': auth.company,
                'company_name': 'すみだ建設株式会社',
                'enabled': enabled,
                'image_base64': base64Encode(
                  CompanyLogoImage113.normalize(
                    CompanyLogoSeed113.bytes,
                    suppliedSk: true,
                  ),
                ),
                'revision': calls,
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }
        return http.Response(
          '{}',
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await SupabaseBackend.client.auth.setInitialSession(
      jsonEncode(auth.session('logo-fixture')),
    );
    await CompanyLogo113.ensureLoaded(refresh: true);
    expect(SupabaseBackend.client.auth.currentUser?.id, auth.actor);
    expect(calls, greaterThan(0));
    expect(CompanyLogo113.entries.length, 1);
  });
  test('PDF embeds one shared image when ON and none when OFF', () async {
    final path = Platform.environment['SKO_PDF_FONT_PATH'];
    if (path == null) return;
    final output = Directory('../branding113-pdf')..createSync(recursive: true);
    Future<void> render(String label) async {
      final font = pw.Font.ttf(
        ByteData.sublistView(File(path).readAsBytesSync()),
      );
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          build: (_) => pw.Column(
            children: [
              CompanyLogoPdf113.text(
                'すみだ建設株式会社',
                style: pw.TextStyle(font: font, fontSize: 20),
              ),
              CompanyLogoPdf113.text(
                'すみだ建設株式会社',
                style: pw.TextStyle(font: font, fontSize: 12),
              ),
              CompanyLogoPdf113.text(
                '株式会社別会社',
                style: pw.TextStyle(font: font, fontSize: 20),
              ),
            ],
          ),
        ),
      );
      File('${output.path}/logo-$label.pdf').writeAsBytesSync(await doc.save());
    }

    await render('on');
    enabled = false;
    await CompanyLogo113.ensureLoaded(refresh: true);
    await render('off');
    enabled = true;
    await CompanyLogo113.ensureLoaded(refresh: true);
  });
  test(
    'adopted invoice issuer embeds registered logo and respects OFF',
    () async {
      final path = Platform.environment['SKO_PDF_FONT_PATH'];
      if (path == null) return;
      final output = Directory('../invoice114-pdf')
        ..createSync(recursive: true);
      final invoice = InvoiceCalculationResult(
        customerId: '株式会社別会社',
        billingPeriod: '2026年11月',
        detailMode: InvoiceDetailMode.siteBreakdownOnInvoice,
        siteCalculations: [],
        taxRateBps: 1000,
      );
      const settings = InvoiceSettingsData(
        companyName: 'すみだ建設株式会社',
        companySealEnabled: false,
        taxRate: 10,
        welfareRate: 0,
        templateTitle: '請求書',
        footerNote: '',
        bankName: '',
        bankBranch: '',
        bankAccountType: '普通',
        bankAccountNumber: '',
        bankAccountHolder: '',
      );
      for (final on in [true, false]) {
        enabled = on;
        await CompanyLogo113.ensureLoaded(refresh: true);
        final font = pw.Font.ttf(
          ByteData.sublistView(File(path).readAsBytesSync()),
        );
        final bytes = await InvoicePdfService.buildPdf(
          [invoice],
          settings: settings,
          regularFont: font,
          boldFont: font,
        );
        final file = File(
          '${output.path}/invoice-logo-${on ? 'on' : 'off'}.pdf',
        )..writeAsBytesSync(bytes);
        final probe = await Process.run('python', [
          '-c',
          r'''
import fitz,sys
page=fitz.open(sys.argv[1])[0]
images=page.get_image_info()
assert len(images)==int(sys.argv[2]), images
if images:
 box=fitz.Rect(images[0]['bbox'])
 assert box.x0<377 and 744<box.y0<810, box
 assert 7.5<=box.width<=11.1 and abs(box.width-box.height)<.1, box
assert 'すみだ建設株式会社' in page.get_text()
''',
          file.path,
          on ? '1' : '0',
        ]);
        expect(probe.exitCode, 0, reason: probe.stderr.toString());
      }
      enabled = true;
      await CompanyLogo113.ensureLoaded(refresh: true);
    },
  );
  testWidgets(
    'ON displays registered logo at font height; OFF removes it and retains image',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CompanyLogoText113(
              'すみだ建設株式会社',
              style: TextStyle(fontSize: 20),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.height, 20);
      expect(image.image, isA<ResizeImage>());
      expect(CompanyLogoPdf113.extraWidth('すみだ建設株式会社', 20), 25);
      final before = calls;
      await CompanyLogo113.ensureLoaded();
      await CompanyLogo113.ensureLoaded();
      expect(calls, before);
      enabled = false;
      await tester.runAsync(() => CompanyLogo113.ensureLoaded(refresh: true));
      await tester.pump();
      expect(find.byType(Image), findsNothing);
      expect(CompanyLogo113.entries.single.bytes, isNotNull);
      expect(CompanyLogoPdf113.extraWidth('すみだ建設株式会社', 20), 0);
    },
  );
  testWidgets('other company remains unbranded and logout clears branding', (
    tester,
  ) async {
    enabled = true;
    await tester.runAsync(() => CompanyLogo113.ensureLoaded(refresh: true));
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CompanyLogoText113('株式会社別会社'))),
    );
    expect(find.byType(Image), findsNothing);
    await tester.runAsync(() => SupabaseBackend.client.auth.signOut());
    await tester.pump();
    expect(CompanyLogo113.entries, isEmpty);
    expect(CompanyLogo113.applies('すみだ建設株式会社'), false);
  });
}

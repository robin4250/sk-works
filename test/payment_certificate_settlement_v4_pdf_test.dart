import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/domain/payment_certificate_settlement_v4.dart';
import 'package:sk_works/features/payroll/payment_certificate_pdf_service.dart';
import 'package:sk_works/features/payroll/payment_certificate_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('verified insurance and membership deductions survive PDF export', () async {
    const snapshot = <String, dynamic>{
      'settlement_v4': {
        'policy_version': 4,
        'verified': true,
        'partner_company_id': 'fixture-partner',
        'month': '2026-10',
        'source_reference': 'isolated-test-only',
        'gross_yen': 500000,
        'personal_social_yen': 17080,
        'employer_social_yen': 18000,
        'membership_yen': 10000,
        'net_yen': 454920,
        'special_salary_gross_yen': 90000,
        'special_salary_principal_deducted_yen': 0,
        'income_tax_recovered_yen': 0,
      },
    };
    final settlement = PaymentCertificateSettlementV4.parse(snapshot,
        partnerId: 'fixture-partner', month: '2026-10', grossYen: 500000,
        deductionsYen: 45080, netYen: 454920)!;
    final record = PaymentCertificateRecord(
      id: 'isolated-settlement-fixture', partnerCompanyId: 'fixture-partner',
      partnerCompanyName: '個人事業の検証先', payerCompanyName: '検証用会社',
      periodStart: DateTime(2026, 10, 1), periodEnd: DateTime(2026, 10, 31),
      grossAmount: 500000, deductions: 45080, netAmount: 454920,
      status: 'draft', revision: 1, settlementV4: settlement,
    );
    final font = pw.Font.ttf(ByteData.sublistView(
        await File('assets/fonts/web-ui/NotoSansJP-Regular.ttf').readAsBytes()));
    final bytes = await PaymentCertificatePdfService.buildPdf(record,
        regularFont: font, boldFont: font);
    final output = Directory(Platform.environment['SKO_PDF_OUTPUT_DIR'] ??
        '${Directory.systemTemp.path}/sko75-settlement-fixture')..createSync(recursive: true);
    final file = File('${output.path}/settlement-v4-fixture.pdf')..writeAsBytesSync(bytes);
    final result = await Process.run('python3', ['-c',
      'import fitz,sys;d=fitz.open(sys.argv[1]);assert len(d)==1;print(d[0].get_text())', file.path]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    final text = result.stdout.toString().replaceAll(RegExp(r'\s+'), '');
    for (final value in ['社会保険 本人負担', '社会保険 会社負担', 'SKB会費',
      '差引支払・振込額', '500,000', '-17,080', '-18,000', '-10,000', '454,920']) {
      expect(text, contains(value.replaceAll(' ', '')));
    }
    expect(text, isNot(contains('90,000')),
        reason: 'special salary principal is not a certificate deduction');
  });
}

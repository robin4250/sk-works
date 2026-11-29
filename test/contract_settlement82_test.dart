import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/domain/contract_settlement.dart';
import 'package:sk_works/features/payroll/payment_certificate_pdf_service.dart';
import 'package:sk_works/features/payroll/payment_certificate_repository.dart';

Map<String, dynamic> fixture() => {
  'contract_settlement_v1': {
    'version': 1,
    'blocked': false,
    'company_id': 'issuer',
    'partner_id': 'partner',
    'month': '2026-12-01',
    'settings_revision': 1,
    'total_yen': 45080,
    'lines': <Map<String, dynamic>>[
      for (final entry in [
        ('保険料の本人分', 'payroll_social', 17080),
        ('契約の会社費用', 'payroll_employer_social', 18000),
        ('親睦会費', 'fixed', 10000),
      ])
        {
          'name': entry.$1,
          'reason': '契約に基づく月次精算',
          'source': entry.$2,
          'amount_yen': entry.$3,
          if (entry.$2 != 'fixed')
            'source_reference': {
              'statement_id': 'statement',
              'revision': 4,
              'detail_md5': '0123456789abcdef0123456789abcdef',
            },
        },
    ],
  },
};
ContractSettlement? parse(Map<String, dynamic> v) => ContractSettlement.parse(
  v,
  companyId: 'issuer',
  partnerId: 'partner',
  month: '2026-12',
  deductionsYen: 45080,
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('unconfigured originals remain legacy', () => expect(parse({}), isNull));
  test(
    'scoped three references reconcile once and retain contract reasons',
    () {
      final v = parse(fixture())!;
      expect(v.totalYen, 45080);
      expect(v.lines.length, 3);
      expect(v.lines.every((l) => l.reason == '契約に基づく月次精算'), isTrue);
    },
  );
  test(
    'different month, tenant, partner, totals or source version are refused',
    () {
      for (final key in [
        'company_id',
        'partner_id',
        'month',
        'total_yen',
        'settings_revision',
      ]) {
        final v = fixture();
        final raw = v['contract_settlement_v1'] as Map;
        raw[key] = key == 'total_yen'
            ? 45079
            : key == 'settings_revision'
            ? 0
            : 'foreign';
        expect(() => parse(v), throwsFormatException, reason: key);
      }
      final v = fixture();
      ((v['contract_settlement_v1'] as Map)['lines']
              as List)[0]['source_reference']['revision'] =
          0;
      expect(() => parse(v), throwsFormatException);
    },
  );
  test('same source twice cannot become two deductions', () {
    final v = fixture();
    final raw = v['contract_settlement_v1'] as Map;
    (raw['lines'] as List).add(
      jsonDecode(jsonEncode((raw['lines'] as List).first)),
    );
    expect(() => parse(v), throwsFormatException);
  });
  test(
    'contract labels reach the PDF with exactly one deduction per selected item',
    () async {
      final contract = parse(fixture())!;
      final record = PaymentCertificateRecord(
        id: 'contract-fixture',
        partnerCompanyId: 'partner',
        partnerCompanyName: '検証先',
        payerCompanyName: '検証元',
        periodStart: DateTime(2026, 12),
        periodEnd: DateTime(2026, 12, 31),
        grossAmount: 500000,
        deductions: 45080,
        netAmount: 454920,
        status: 'draft',
        revision: 1,
        contractSettlement: contract,
      );
      final font = pw.Font.ttf(
        ByteData.sublistView(
          await File(
            'assets/fonts/web-ui/NotoSansJP-Regular.ttf',
          ).readAsBytes(),
        ),
      );
      final pdf = await PaymentCertificatePdfService.buildPdf(
        record,
        regularFont: font,
        boldFont: font,
      );
      final folder = Directory(
        '${Directory.systemTemp.path}/sko-contract82-test',
      )..createSync(recursive: true);
      final file = File('${folder.path}/contract.pdf')..writeAsBytesSync(pdf);
      final result = await Process.run('python3', [
        '-c',
        'import fitz,sys;d=fitz.open(sys.argv[1]);assert len(d)==1;print(d[0].get_text())',
        file.path,
      ]);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      final text = result.stdout.toString().replaceAll(RegExp(r'\s+'), '');
      for (final value in [
        '保険料の本人分',
        '契約の会社費用',
        '親睦会費',
        '-17,080',
        '-18,000',
        '-10,000',
        '454,920',
      ]) {
        expect(value.allMatches(text).length, 1, reason: value);
      }
    },
  );
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:sk_works/domain/payment_certificate_display_labels99.dart';
import 'package:sk_works/domain/contract_settlement.dart';
import 'package:sk_works/features/payroll/payment_certificate_repository.dart';
import 'package:sk_works/features/payroll/payment_certificate_pdf_service.dart';

Map<String, dynamic> rawSnapshot() => {
  'contract_settlement_v1': {
    'version': 1,
    'blocked': false,
    'company_id': 'company',
    'partner_id': 'partner',
    'month': '2026-10-01',
    'settings_revision': 1,
    'total_yen': 107,
    'lines': [
      {
        'name': '社会保険 本人負担',
        'reason': 'personal reason',
        'source': 'payroll_social',
        'amount_yen': 3,
        'source_reference': {
          'statement_id': 'statement',
          'revision': 1,
          'detail_md5': 'a' * 32,
        },
      },
      {
        'name': '社会保険 会社負担',
        'reason': 'employer reason',
        'source': 'payroll_employer_social',
        'amount_yen': 4,
        'source_reference': {
          'statement_id': 'statement',
          'revision': 1,
          'detail_md5': 'b' * 32,
        },
      },
      {
        'name': 'SKB会費',
        'reason': 'membership reason',
        'source': 'fixed',
        'amount_yen': 100,
        'source_reference': null,
      },
    ],
  },
};
PaymentCertificateDisplayLabels99 labels(int revision, {bool frozen = false}) =>
    PaymentCertificateDisplayLabels99.fromReceipt(
      {
        'version': 1,
        'contract': 'payment_certificate_display_labels99',
        'actor_id': 'actor',
        'company_id': 'company',
        'partner_id': 'partner',
        'month': '2026-10-01',
        'document_id': 'document',
        'document_revision': 4,
        'draft': !frozen,
        'label_mode': frozen ? 'frozen' : 'live',
        'labels': [
          {
            'source_key': 'payroll_employer_social',
            'effective_from': '2026-10-01',
            'revision': revision,
            'label': '月次業務支援費精算',
          },
        ],
      },
      actorId: 'actor',
      companyId: 'company',
      partnerId: 'partner',
      month: '2026-10',
      documentId: 'document',
      documentRevision: 4,
    );
PaymentCertificateRecord record(
  Map<String, dynamic> raw,
  Future<PaymentCertificateDisplayLabels99> Function() read, {
  String status = 'draft',
}) => PaymentCertificateRecord(
  id: 'document',
  partnerCompanyName: '検証協力会社',
  partnerCompanyId: 'partner',
  periodStart: DateTime(2026, 10, 1),
  periodEnd: DateTime(2026, 10, 31),
  grossAmount: 1000,
  deductions: 107,
  netAmount: 893,
  status: status,
  revision: 4,
  payerCompanyName: '検証会社',
  payerCompanySealEnabled: false,
  contractSettlement: ContractSettlement.parse(
    raw,
    companyId: 'company',
    partnerId: 'partner',
    month: '2026-10',
    deductionsYen: 107,
  ),
  loadDisplayLabels99: read,
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late pw.Font font;
  setUpAll(() async {
    font = pw.Font.ttf(
      ByteData.sublistView(
        await File('assets/fonts/web-ui/NotoSansJP-Regular.ttf').readAsBytes(),
      ),
    );
  });
  test('canonical certificate PDF overlays only display name and reads same live revision before and after', () async {
    final raw = rawSnapshot(), before = jsonEncode(raw);
    var reads = 0;
    final item = record(raw, () async {
      reads++;
      return labels(1);
    });
    final bytes = await PaymentCertificatePdfService.buildPdf(
      item,
      regularFont: font,
      boldFont: font,
    );
    expect(reads, 2);
    expect(jsonEncode(raw), before);
    expect(item.contractSettlement!.lines[1].name, '社会保険 会社負担');
    expect(item.grossAmount, 1000);
    expect(item.deductions, 107);
    expect(item.netAmount, 893);
    final out = Directory(
      Platform.environment['SKO_LABEL_PDF_OUTPUT'] ?? '../pdf-output',
    )..createSync(recursive: true);
    final file = File('${out.path}/display-label-only99.pdf')
      ..writeAsBytesSync(bytes);
    final result = await Process.run(
      Platform.environment['SKO_PDF_PYTHON'] ?? 'python3',
      [
        '-c',
        'import fitz,sys;d=fitz.open(sys.argv[1]);print("\\n".join(p.get_text() for p in d))',
        file.path,
      ],
    );
    expect(result.exitCode, 0, reason: result.stderr.toString());
    final text = result.stdout.toString().replaceAll(RegExp(r'\s+'), '');
    for (final term in [
      '月次業務支援費精算',
      '社会保険本人負担',
      'SKB会費',
      '-3',
      '-4',
      '-100',
      '893',
    ]) {
      expect(text, contains(term));
    }
    expect(text, isNot(contains('社会保険会社負担')));
  });
  test('new finalized certificate keeps captured label in PDF', () async {
    final item = record(
      rawSnapshot(),
      () async => labels(1, frozen: true),
      status: 'finalized',
    );
    final bytes = await PaymentCertificatePdfService.buildPdf(
      item,
      regularFont: font,
      boldFont: font,
    );
    final out = Directory(
      Platform.environment['SKO_LABEL_PDF_OUTPUT'] ?? '../pdf-output',
    )..createSync(recursive: true);
    final file = File('${out.path}/display-label-frozen99a.pdf')
      ..writeAsBytesSync(bytes);
    final result = await Process.run(
      Platform.environment['SKO_PDF_PYTHON'] ?? 'python3',
      [
        '-c',
        'import fitz,sys;print("\\n".join(p.get_text() for p in fitz.open(sys.argv[1])))',
        file.path,
      ],
    );
    expect(result.exitCode, 0, reason: result.stderr.toString());
    final text = result.stdout.toString().replaceAll(RegExp(r'\s+'), '');
    expect(text, contains('月次業務支援費精算'));
    expect(text, contains('893'));
    expect(text, isNot(contains('社会保険会社負担')));
  });
  test('mid-render label revision or lost authority fails before returning PDF bytes', () async {
    var reads = 0;
    final changing = record(rawSnapshot(), () async => labels(++reads));
    await expectLater(
      PaymentCertificatePdfService.buildPdf(
        changing,
        regularFont: font,
        boldFont: font,
      ),
      throwsStateError,
    );
    expect(reads, 2);
    reads = 0;
    final revoked = record(rawSnapshot(), () async {
      if (++reads == 2) throw StateError('revoked');
      return labels(1);
    });
    await expectLater(
      PaymentCertificatePdfService.buildPdf(
        revoked,
        regularFont: font,
        boldFont: font,
      ),
      throwsStateError,
    );
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/features/payroll/payroll_pdf_service.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('identity names fit and preserve source money and detail', () async {
    final requestedOutput = Platform.environment['SKO_IDENTITY_PDF_OUTPUT'];
    final output = requestedOutput == null
        ? await Directory.systemTemp.createTemp('sko-identity-pdf60-')
        : Directory(requestedOutput);
    if (requestedOutput == null) {
      addTearDown(() async => output.delete(recursive: true));
    }
    await output.create(recursive: true);
    final font = pw.Font.ttf(
      ByteData.sublistView(
        await File(
          Platform.environment['SKO_PDF_FONT_PATH'] ??
              'assets/fonts/web-ui/NotoSansJP-Regular.ttf',
        ).readAsBytes(),
      ),
    );
    final names = {
      'normal': '山田 太郎',
      'japanese-long': '山田佐藤鈴木高橋伊藤渡辺中村小林加藤吉田',
      'english-long': 'Alexander Christopher Montgomery Fitzgerald Williams',
    };
    for (final entry in names.entries) {
      final detail = <String, dynamic>{
        '社員番号': 'QA60',
        'pay_type': 'monthly',
        '所属': '検証部',
        'custom_earnings': [
          {'name': '基本給', 'amount_yen': 300000},
        ],
        'custom_deductions': [
          {'name': '所得税', 'amount_yen': 10000},
        ],
      };
      final before = jsonEncode(detail);
      final record = PayrollStatementRecord(
        id: 'synthetic-name60',
        companyName: '検証用株式会社',
        workerName: entry.value,
        periodStart: DateTime(2026, 11, 1),
        periodEnd: DateTime(2026, 11, 30),
        issuedAt: DateTime(2026, 11, 22),
        grossPay: 300000,
        deductions: 10000,
        netPay: 290000,
        detail: detail,
      );
      final pdf = await PayrollPdfService.buildPdf(
        record,
        regularFont: font,
        boldFont: font,
      );
      await File('${output.path}/${entry.key}.pdf').writeAsBytes(pdf);
      expect(jsonEncode(record.detail), before);
      expect(record.workerName, entry.value);
      expect(
        [record.grossPay, record.deductions, record.netPay],
        [300000, 10000, 290000],
      );
    }
  });
}

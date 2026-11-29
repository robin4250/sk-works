import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/features/payroll/payroll_pdf_service.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final version in [0, 1, 2]) {
    final combined = version > 0;
    final line = version == 2;
    test(
      'actual persisted ${line
          ? "LINE night and override"
          : combined
          ? "night and override"
          : "override"} payroll renders matching money once in PDF',
      () async {
        final fontPath = Platform.environment['SKO_PDF_FONT_PATH'];
        expect(
          fontPath,
          isNotNull,
          reason: 'Use existing local Japanese font; no download',
        );
        final font = pw.Font.ttf(
          ByteData.sublistView(await File(fontPath!).readAsBytes()),
        );
        final row =
            jsonDecode(
                  await File(
                    line
                        ? 'test/fixtures/common_allowance_override/actual_combined_line_night_override.json'
                        : combined
                        ? 'test/fixtures/common_allowance_override/actual_combined_night_override.json'
                        : 'test/fixtures/common_allowance_override/actual_legacy_payroll.json',
                  ).readAsString(),
                )
                as Map<String, dynamic>;
        final original = jsonEncode(row),
            detail = Map<String, dynamic>.from(row['detail'] as Map)
              ..['company_seal_enabled'] = false;
        expect(row['gross_pay'], combined ? 37697 : 21400);
        if (combined) {
          expect(row['deductions'], 4500);
          expect(row['net_pay'], 33197);
        }
        if (combined) {
          final item = (detail['unit_resolution']['items'] as List)
              .where((dynamic x) => x['name'] == 'QA combined monthly')
              .single;
          expect(item['amount_yen'], 700);
        } else {
          expect(
            (detail['custom_earnings'] as List).single['amount_yen'],
            1400,
          );
        }
        final record = PayrollStatementRecord(
          id: 'synthetic-override-proof',
          companyName: 'Synthetic company',
          workerName: 'Synthetic employee',
          periodStart: DateTime.parse(row['period_start'] as String),
          periodEnd: DateTime.parse(row['period_end'] as String),
          grossPay: row['gross_pay'],
          deductions: row['deductions'],
          netPay: row['net_pay'],
          detail: detail,
        );
        final bytes = await PayrollPdfService.buildPdf(
          record,
          regularFont: font,
          boldFont: font,
        );
        final dir = Directory(
          Platform.environment['SKO_PDF_OUTPUT_DIR'] ??
              '/private/tmp/sko-allowance58-pdf',
        );
        await dir.create(recursive: true);
        final file = File(
          '${dir.path}/${line
              ? "actual-line-night-override"
              : combined
              ? "actual-night-override"
              : "actual-legacy-override"}.pdf',
        );
        await file.writeAsBytes(bytes);
        final result = await Process.run(
          Platform.environment['SKO_PDF_PYTHON'] ?? 'python3',
          [
            '-c',
            r'''
import fitz,json,re,sys
p=fitz.open(sys.argv[1]);spans=[s for b in p[0].get_text('dict')['blocks'] for l in b.get('lines',[]) for s in l['spans']]
rows=[s for s in spans if 321<=s['bbox'][1]<541]
def money(left,right):return sum(int(s['text'].replace(',','')) for s in rows if left<=s['bbox'][0] and s['bbox'][2]<=right and re.fullmatch(r'[0-9,]+',s['text']))
print(json.dumps({'pages':len(p),'earnings':money(240,293),'deductions':money(490,558),'text':p[0].get_text()}))
''',
            file.path,
          ],
        );
        expect(result.exitCode, 0, reason: result.stderr.toString());
        final pdf = jsonDecode(result.stdout.toString());
        expect(pdf['pages'], 1);
        expect(pdf['earnings'], record.grossPay);
        expect(pdf['deductions'], record.deductions);
        expect(
          (pdf['text'] as String)
              .replaceAll(RegExp(r'\s+'), ' ')
              .split(
                combined ? 'QA combined monthly' : 'Legacy company allowance',
              ),
          hasLength(2),
        );
        expect(
          jsonEncode(row),
          original,
          reason: 'Rendering leaves persisted payroll untouched',
        );
      },
    );
  }
}

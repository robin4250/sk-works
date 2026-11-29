import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/features/payroll/payroll_pdf_service.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = Platform.environment['SKO_RECLASSIFICATION_FIXTURE'];
  final python = Platform.environment['SKO_PDF_PYTHON'];
  test(
    'eight saved workspaces render every financial component once',
    () async {
      final input = File(fixture!);
      final original = await input.readAsString();
      final data = jsonDecode(original) as Map<String, dynamic>;
      final font = pw.Font.ttf(
        ByteData.sublistView(
          await File(
            'assets/fonts/web-ui/NotoSansJP-Regular.ttf',
          ).readAsBytes(),
        ),
      );
      final output = Directory(Platform.environment['SKO_PDF_OUTPUT_DIR']!);
      await output.create(recursive: true);
      final reports = <Map<String, dynamic>>[];
      for (final value in data['cases'] as List) {
        final item = Map<String, dynamic>.from(value as Map);
        final row = Map<String, dynamic>.from(item['display_row'] as Map);
        final rowBefore = jsonEncode(row);
        final canonical = Map<String, dynamic>.from(item['canonical'] as Map);
        final expected = Map<String, dynamic>.from(
          canonical['workspace'] as Map,
        );
        final record = payrollStatementFromRow(
          row,
          null,
          managementBankHidden: true,
        );
        expect(record.grossPay, expected['gross']);
        expect(record.deductions, expected['deductions']);
        expect(record.netPay, expected['net']);
        final bytes = await PayrollPdfService.buildPdf(
          record,
          regularFont: font,
          boldFont: font,
        );
        final pdf = File('${output.path}/${item['key']}.pdf');
        await pdf.writeAsBytes(bytes);
        final result = await Process.run(python!, [
          '-c',
          r'''
import json,pdfplumber,re,sys
with pdfplumber.open(sys.argv[1]) as doc:
 p=doc.pages[0]; words=p.extract_words()
 rows=[w for w in words if 321<=w['top']<541]
 def panel(left,right):
  return [w for w in rows if left<=w['x0'] and w['x1']<=right and re.fullmatch(r'[0-9,]+',w['text'])]
 earning=panel(240,293); deduction=panel(490,558)
 lines=[]
 for w in deduction:
  label=''.join(v['text'] for v in rows if 302<=v['x0']<385 and abs(v['top']-w['top'])<2)
  lines.append({'label':label,'amount':int(w['text'].replace(',',''))})
 print(json.dumps({'pages':len(doc.pages),'gross':sum(int(w['text'].replace(',','')) for w in earning),'deductions':sum(int(w['text'].replace(',','')) for w in deduction),'deduction_rows':lines,'text':p.extract_text()},ensure_ascii=False))
''',
          pdf.path,
        ]);
        expect(result.exitCode, 0, reason: result.stderr.toString());
        final report =
            jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
        expect(report['pages'], 1, reason: item['key'].toString());
        expect(
          report['gross'],
          expected['gross'],
          reason: item['key'].toString(),
        );
        expect(
          report['deductions'],
          expected['deductions'],
          reason: item['key'].toString(),
        );
        expect(
          (report['gross'] as int) - (report['deductions'] as int),
          expected['net'],
        );
        // Individual insurance checks detect offsetting errors hidden by a total.
        final tax = canonical['tax'] as Map;
        final components = <String, dynamic>{
          ...Map<String, dynamic>.from(canonical['insurance'] as Map),
          '所得税': tax['income_tax_yen'],
          '住民税': tax['resident_tax_yen'],
          for (final deduction in canonical['custom_deductions'] as List)
            (deduction as Map)['name'].toString(): deduction['amount_yen'],
          for (final adjustment
              in (canonical['overlay'] as Map)['rows'] as List)
            if ((adjustment as Map)['direction'] == 'deduction')
              adjustment['label_snapshot'].toString(): adjustment['amount_yen'],
        };
        for (final insurance in components.entries) {
          if (insurance.value == 0) continue;
          final label = insurance.key.toString();
          final rows = (report['deduction_rows'] as List).cast<Map>();
          final matches = rows.where((r) => r['label'] == label).toList();
          expect(matches, hasLength(1), reason: '${item['key']} $label');
          expect(matches.single['amount'], insurance.value);
        }
        expect(
          jsonEncode(row),
          rowBefore,
          reason: 'PDF cannot modify saved values.',
        );
        reports.add({
          'key': item['key'],
          'gross': report['gross'],
          'deductions': report['deductions'],
          'net': expected['net'],
          'deduction_rows': report['deduction_rows'],
        });
      }
      expect(reports, hasLength(8));
      expect(await input.readAsString(), original);
      await File(
        '${output.path}/financial-render-report.private.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(reports));
    },
    skip: fixture == null || python == null
        ? 'Requires private read-only fixture and bundled PDF Python.'
        : false,
  );
}

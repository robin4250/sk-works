import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/features/payroll/payroll_pdf_service.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';

// Actual HR rows stay in private work files. Missing explicit fixture paths are
// an error, never a skip or a replacement with fabricated statement amounts.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'native SQL workspace rows survive mapper and actual Japanese PDF',
    () async {
      String requiredEnvironment(String name) {
        final value = Platform.environment[name];
        expect(
          value,
          isNotNull,
          reason: 'Explicit private fixture environment is required: $name',
        );
        expect(value, isNotEmpty);
        return value!;
      }

      final manifestFile = File(
        requiredEnvironment('SKO_FORMULA85_SQL_FIXTURES_PATH'),
      );
      final manifestBytes = await manifestFile.readAsBytes();
      final manifest = jsonDecode(utf8.decode(manifestBytes)) as Map;
      final fontFile = File(requiredEnvironment('SKO_PDF_FONT_PATH'));
      final font = pw.Font.ttf(
        ByteData.sublistView(await fontFile.readAsBytes()),
      );
      final python = requiredEnvironment('SKO_PDF_PYTHON');
      final directory = Directory(requiredEnvironment('SKO_PDF_OUTPUT_DIR'));
      await directory.create(recursive: true);
      final results = <Map<String, dynamic>>[];
      for (final rawCase in manifest['cases'] as List) {
        final fixture = Map<String, dynamic>.from(rawCase as Map);
        final source = File(fixture['path'] as String);
        final beforeBytes = await source.readAsBytes();
        final sourceDigest = sha256.convert(beforeBytes).toString();
        expect(sourceDigest, fixture['sha256']);
        final row = Map<String, dynamic>.from(
          jsonDecode(utf8.decode(beforeBytes)) as Map,
        );
        final beforeRow = jsonEncode(row);
        final statement = payrollStatementFromRow(row, null);
        expect(statement.grossPay, fixture['gross']);
        expect(statement.deductions, fixture['deductions']);
        expect(statement.netPay, fixture['net']);
        expect(statement.detail['有給日数'], fixture['approvedLeaveDays']);
        expect(
          statement.detail['attendance_unit_evidence'],
          row['detail']['attendance_unit_evidence'],
        );
        expect(
          statement.detail['unit_resolution'],
          row['detail']['unit_resolution'],
        );
        final bytes = await PayrollPdfService.buildPdf(
          statement,
          regularFont: font,
          boldFont: font,
        );
        expect(
          jsonEncode(row),
          beforeRow,
          reason: 'Mapper/PDF must not mutate the SQL snapshot',
        );
        expect(
          sha256.convert(await source.readAsBytes()).toString(),
          sourceDigest,
        );
        final pdf = File('${directory.path}/${fixture['id']}.pdf');
        await pdf.writeAsBytes(bytes);
        final extracted = await Process.run(python, [
          '-c',
          r'''
import fitz,json,re,sys,unicodedata
pdf=fitz.open(sys.argv[1]);texts=[];outside=[];sizes=[]
for index,page in enumerate(pdf):
    texts.append(page.get_text())
    sizes.append([page.rect.width,page.rect.height])
    for block in page.get_text('dict')['blocks']:
        for line in block.get('lines',[]):
            for span in line['spans']:
                if not span['text'].strip():continue
                x0,y0,x1,y1=span['bbox']
                if x0<-.5 or y0<-.5 or x1>page.rect.width+.5 or y1>page.rect.height+.5:
                    outside.append({'page':index+1,'bbox':span['bbox'],'text':span['text']})
    page.get_pixmap(matrix=fitz.Matrix(1.5,1.5)).save(sys.argv[1]+'.page-'+str(index+1)+'.png')
text='\n'.join(texts)
print(json.dumps({'pages':len(pdf),'sizes':sizes,'text':re.sub(r'\s+','',unicodedata.normalize('NFKC',text)),
                 'outside':outside,'replacementGlyphs':text.count('\ufffd')},ensure_ascii=False))
''',
          pdf.path,
        ]);
        expect(extracted.exitCode, 0, reason: extracted.stderr.toString());
        final report = Map<String, dynamic>.from(
          jsonDecode(extracted.stdout.toString()) as Map,
        );
        await File(
          '${pdf.path}.text-and-bounds.private.json',
        ).writeAsString(jsonEncode(report));
        expect(report['pages'], greaterThanOrEqualTo(1));
        for (final size in report['sizes'] as List) {
          expect((size as List)[0] as num, closeTo(595.276, 1));
          expect(size[1] as num, closeTo(841.89, 1));
        }
        expect(
          report['outside'],
          isEmpty,
          reason: 'All extracted glyph boxes must remain inside the page',
        );
        expect(report['replacementGlyphs'], 0);
        final normalized = report['text'] as String;
        for (final token in fixture['requiredPdfNormalizedTokens'] as List) {
          expect(
            normalized,
            contains(token),
            reason: 'Saved SQL money/unit evidence must be printed',
          );
        }
        results.add({
          'fixtureId': fixture['id'],
          'sourceSHA256': sourceDigest,
          'pdfSHA256': sha256.convert(bytes).toString(),
          'pages': report['pages'],
          'sourceUnchanged': true,
          'mapperAndPdfMoneyVerified': true,
          'boundsVerified': true,
        });
      }
      expect(await manifestFile.readAsBytes(), manifestBytes);
      await File(
        '${directory.path}/actual-sql-to-pdf-proof.json',
      ).writeAsString(jsonEncode(results));
    },
  );
}

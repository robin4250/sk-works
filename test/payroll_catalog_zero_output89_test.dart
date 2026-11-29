import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/features/payroll/payroll_pdf_service.dart';
import 'package:sk_works/features/payroll/payroll_recorded_unit_evidence.dart';
import 'package:sk_works/features/payroll/payroll_statement_repository.dart';
import 'package:sk_works/features/payroll/payroll_statements_page.dart';

Map<String, dynamic> savedRow89() => {
  'id': '11111111-1111-1111-1111-111111111111',
  'company_name': '検証会社',
  'worker_name': '検証社員',
  'period_start': '2026-10-01',
  'period_end': '2026-10-31',
  'workflow_state': 'draft',
  'revision': 1,
  'gross_pay': 29000,
  'deductions': 0,
  'net_pay': 29000,
  'detail': <String, dynamic>{
    'pay_type': 'daily',
    '基本給': 26000,
    '残業手当': 0,
    'company_seal_enabled': false,
    'custom_earnings': <dynamic>[
      {'name': '登録済み日支給', 'amount_yen': 3000},
      for (final unit in ['hour', 'day', 'month'])
        {'name': '未使用の基礎支給_$unit', 'amount_yen': 0},
    ],
    'custom_deductions': <dynamic>[],
    'unit_resolution': <String, dynamic>{
      'contract_version': 1,
      'blocked': false,
      'items': <dynamic>[
        {
          'id': '22222222-2222-2222-2222-222222222222',
          'name': '登録済み日支給',
          'section': 'earning',
          'unit': 'day',
          'rate_yen': 1000,
          'quantity': 3,
          'amount_yen': 3000,
        },
        for (final unit in ['hour', 'day', 'month'])
          {
            'name': '未使用の基礎支給_$unit',
            'section': 'earning',
            'unit': unit,
            'rate_yen': 0,
            'quantity': 1,
            'amount_yen': 0,
          },
      ],
    },
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'normal payslip preview receives saved zero and nonzero amounts unchanged',
    (tester) async {
      final row = savedRow89(), original = jsonEncode(savedRow89());
      final statement = payrollStatementFromRow(
        row,
        null,
        managementBankHidden: true,
      );
      PayrollStatementRecord? shown;
      await tester.pumpWidget(
        MaterialApp(
          home: PayrollStatementPreviewPage(
            statement: statement,
            allowMonthConfirmation: false,
            includeEmploymentContract: false,
            previewBuilder: (value) {
              shown = value;
              return const Text(
                'Actual statement passed to the shared PDF preview',
              );
            },
          ),
        ),
      );
      await tester.pump();
      expect(shown, isNotNull);
      expect(shown!.grossPay, 29000);
      expect(shown!.netPay, 29000);
      expect((shown!.detail['custom_earnings'] as List).length, 4);
      expect(
        recordedPayrollUnitEvidence(
          shown!.detail,
          name: '登録済み日支給',
          section: 'earning',
          displayedAmount: 3000,
        )?.calculation,
        '1,000円 × 3日',
      );
      expect(jsonEncode(row), original);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('null and blocked saved evidence cannot become a verified zero', () {
    for (final blocked in [false, true]) {
      final row = savedRow89(), detail = rowDetail89;
      detail.addAll(Map<String, dynamic>.from(row['detail'] as Map));
      final resolution = detail['unit_resolution'] as Map;
      resolution['blocked'] = blocked;
      (resolution['items'] as List).add(<String, dynamic>{
        'name': '未計算の支給',
        'section': 'earning',
        'unit': 'day',
        'rate_yen': 1000,
        'quantity': null,
        'amount_yen': null,
      });
      final original = jsonEncode(detail);
      final record = payrollStatementFromRow(
        {...row, 'detail': detail},
        null,
        managementBankHidden: true,
      );
      expect(
        recordedPayrollUnitEvidence(
          record.detail,
          name: '未計算の支給',
          section: 'earning',
          displayedAmount: 0,
        ),
        isNull,
      );
      final unresolved =
          ((record.detail['unit_resolution'] as Map)['items'] as List).last
              as Map;
      expect(unresolved['quantity'], isNull);
      expect(unresolved['amount_yen'], isNull);
      if (blocked) {
        expect(
          recordedPayrollUnitEvidence(
            record.detail,
            name: '登録済み日支給',
            section: 'earning',
            displayedAmount: 3000,
          ),
          isNull,
        );
      }
      expect(jsonEncode(detail), original);
    }
  });

  final python =
      Platform.environment['SKO_PDF_PYTHON'] ??
      '${Platform.environment['HOME']}/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/bin/python3';
  test(
    'real PDF omits all known zero catalog labels and preserves existing paid rows',
    () async {
      final row = savedRow89(), original = jsonEncode(savedRow89());
      final record = payrollStatementFromRow(
        row,
        null,
        managementBankHidden: true,
      );
      final font = pw.Font.ttf(
        ByteData.sublistView(
          await File(
            'assets/fonts/web-ui/NotoSansJP-Regular.ttf',
          ).readAsBytes(),
        ),
      );
      final bytes = await PayrollPdfService.buildPdf(
        record,
        regularFont: font,
        boldFont: font,
      );
      final directory = await Directory.systemTemp.createTemp(
        'sko-zero-output89-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/statement.pdf');
      await file.writeAsBytes(bytes);
      final result = await Process.run(python, [
        '-c',
        r'''
import json,pdfplumber,re,sys
with pdfplumber.open(sys.argv[1]) as doc:
 p=doc.pages[0]; w=[x for x in p.extract_words() if 321<=x['top']<541]
 money=lambda left,right:sum(int(x['text'].replace(',','')) for x in w if left<=x['x0'] and x['x1']<=right and re.fullmatch(r'[0-9,]+',x['text']))
 print(json.dumps({'text':p.extract_text(),'earning':money(240,293),'deduction':money(490,558),'pages':len(doc.pages)},ensure_ascii=False))
''',
        file.path,
      ]);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      final report = jsonDecode(result.stdout.toString()) as Map;
      expect(report['pages'], 1);
      expect(report['text'], contains('登録済み日支給'));
      expect(report['text'], contains('基本給'));
      for (final unit in ['hour', 'day', 'month']) {
        expect(report['text'], isNot(contains('未使用の基礎支給_$unit')));
      }
      expect(report['earning'], 29000);
      expect(report['deduction'], 0);
      expect(jsonEncode(row), original);
    },
    skip: !File(python).existsSync() ? 'Requires bundled PDF Python.' : false,
  );
}

Map<String, dynamic> get rowDetail89 => <String, dynamic>{};

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/company_seal_snapshot.dart';
import 'package:sk_works/features/chat/line_historical_amount_preview.dart';
import 'package:sk_works/features/chat/line_historical_invoice_edit.dart';
import 'package:sk_works/features/chat/line_historical_invoice_editor.dart';

Map<String, dynamic> row({String category = 'day', String site = 'site'}) => {
  'site_id': site,
  'site_name': '現場名',
  'formal_site_name': '正式現場名',
  'work_category': category,
  'man_days': 1,
  'overtime_hours': 2,
  'early_hours': 1,
  'allowance_names': ['鉄骨'],
  'confirmed': true,
  'work_date': '2025-01-03',
};

void main() {
  test('all21 monthly numbers are consecutive, padded and bounded', () {
    for (var offset = 0; offset < 21; offset++) {
      expect(
        historicalInvoiceNumber(DateTime(2025, 1 + offset)),
        (1120 + offset).toString().padLeft(6, '0'),
      );
    }
    expect(historicalInvoiceNumber(DateTime(2026, 9)), '001140');
    expect(
      () => historicalInvoiceNumber(DateTime(2024, 12)),
      throwsFormatException,
    );
    expect(
      () => historicalInvoiceNumber(DateTime(2026, 10)),
      throwsFormatException,
    );
  });

  test(
    'LINE quantities remain the initial values, with only day label changed',
    () {
      final rows = [
        row(),
        row(category: 'night', site: 'night'),
        row(category: 'holiday', site: 'sunday'),
      ];
      final original = jsonEncode(rows);
      final document = LineHistoricalInvoiceEdit.fromPreview(
        DateTime(2025, 1),
        lineHistoricalAmountPreview(rows),
      );
      expect(document.sites.first.lines.take(4).map((line) => line.label), [
        '通常作業',
        '残業',
        '早出',
        '鉄骨手当',
      ]);
      expect(document.sites.first.lines.take(4).map((line) => line.quantity), [
        1,
        2,
        1,
        1,
      ]);
      expect(
        document.sites.first.lines.take(4).map((line) => line.unitPriceYen),
        [32800, 5125, 5125, 3000],
      );
      expect(document.sites[1].lines.first.label, '作業（night）');
      expect(document.sites[1].lines.first.unitPriceYen, 49200);
      expect(document.sites[2].lines.first.unitPriceYen, 44280);
      expect(document.invoice().customerId, '株式会社秀中');
      expect(jsonEncode(rows), original);
    },
  );

  test(
    'manual quantities and prices recalculate welfare, tax and invoice output',
    () {
      final initial = LineHistoricalInvoiceEdit.fromPreview(
        DateTime(2025, 1),
        lineHistoricalAmountPreview([row()]),
      );
      expect(initial.invoice().grandTotalYen, 64736);
      final site = initial.sites.first;
      final document = initial.withSite(
        0,
        site.copyWith(
          name: '長い現場名をそのまま保存する現場',
          lines: [
            site.lines.first.copyWith(quantity: 2, unitPriceYen: 40000),
            ...site.lines.skip(1),
          ],
        ),
      );
      final invoice = document.invoice();
      expect(invoice.grandTotalYen, 124444);
      expect(invoice.taxYen, 11313);
      expect(invoice.siteCalculations.single.welfareAmountYen, 14756);
      final restored = LineHistoricalInvoiceEdit.fromJson(
        jsonDecode(jsonEncode(document.toJson())),
      );
      expect(restored.invoice().grandTotalYen, invoice.grandTotalYen);
      expect(
        restored.invoice().siteCalculations.single.siteName,
        document.sites.first.name,
      );
      expect(initial.sites.first.lines.first.quantity, 1);
      expect(initial.sites.first.lines.first.unitPriceYen, 32800);
    },
  );

  test('malformed amounts and cross-month numbers cannot be restored', () {
    final data = LineHistoricalInvoiceEdit.fromPreview(
      DateTime(2025, 1),
      lineHistoricalAmountPreview([row()]),
    ).toJson();
    expect(
      () => LineHistoricalInvoiceEdit.fromJson({
        ...data,
        'invoice_number': '001140',
      }),
      throwsFormatException,
    );
    final line = ((data['sites'] as List).single['lines'] as List).first as Map;
    expect(
      () =>
          HistoricalInvoiceEditLine.fromJson({...line, 'quantity': double.nan}),
      throwsFormatException,
    );
    expect(
      () => HistoricalInvoiceEditLine.fromJson({...line, 'unit_price_yen': -1}),
      throwsFormatException,
    );
  });

  testWidgets(
    'inline editing on320px preserves long names and saves the same calculation',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = HistoricalInvoiceEditController(
        LineHistoricalInvoiceEdit.fromPreview(
          DateTime(2025, 1),
          lineHistoricalAmountPreview([row()]),
        ),
        CompanySealSnapshot.legacy,
      );
      LineHistoricalInvoiceEdit? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LineHistoricalInvoiceEditor(
                controller: c,
                onSave: (document) async {
                  saved = document;
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('請求書の内容を編集'));
      await tester.pumpAndSettle();
      final name = find.byKey(const ValueKey('historical-site-site'));
      await tester.ensureVisible(name);
      final longName = List.filled(8, '長い正式現場名').join();
      await tester.enterText(name, longName);
      await tester.pump();
      final quantity = find.byKey(
        const ValueKey('historical-line-site/0/quantity'),
      );
      await tester.ensureVisible(quantity);
      await tester.enterText(quantity, '2');
      await tester.pump();
      expect(c.document.sites.single.name, longName);
      expect(c.value.single.siteCalculations.single.lines.first.quantity, 2);
      final save = find.byKey(const ValueKey('historical-invoice-save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(saved?.toJson(), c.document.toJson());
      expect(c.dirty, false);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
    },
  );
  testWidgets(
    'invalid input blocks saving and output; failed save retains the same draft',
    (tester) async {
      final c = HistoricalInvoiceEditController(
        LineHistoricalInvoiceEdit.fromPreview(
          DateTime(2025, 1),
          lineHistoricalAmountPreview([row()]),
        ),
        CompanySealSnapshot.legacy,
      );
      var attempts = 0;
      final received = <Map<String, dynamic>>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LineHistoricalInvoiceEditor(
                controller: c,
                onSave: (document) async {
                  received.add(document.toJson());
                  if (attempts++ == 0) {
                    throw StateError('simulated lost receipt');
                  }
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('請求書の内容を編集'));
      await tester.pumpAndSettle();
      final quantity = find.byKey(
        const ValueKey('historical-line-site/0/quantity'),
      );
      await tester.ensureVisible(quantity);
      await tester.enterText(quantity, '-1');
      await tester.pump();
      expect(c.valid, false);
      expect(c.value.single.outputReadinessError, isNotNull);
      final save = find.byKey(const ValueKey('historical-invoice-save'));
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.enterText(quantity, '1.5');
      await tester.pump();
      expect(c.valid, true);
      expect(c.value.single.outputReadinessError, isNull);
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(c.dirty, true);
      expect(tester.widget<TextFormField>(quantity).enabled, false);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(received.length, 2);
      expect(received[0], received[1]);
      expect(c.dirty, false);
      expect(tester.widget<TextFormField>(quantity).enabled, true);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
    },
  );
}

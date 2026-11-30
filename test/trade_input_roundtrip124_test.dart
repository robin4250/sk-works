import 'dart:io';
import 'package:sk_works/branding/company_logo_text113.dart';
import 'dart:convert';
import 'package:sk_works/domain/trade_document_form_draft.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: implementation_imports
import 'package:printing/src/interface.dart' show PrintingPlatform;
import 'package:sk_works/features/shared/trade_document_form_renderer.dart';
import 'trade_document_touch_editor_test.dart'
    show body, mount, target, input, confirm;
import 'document_blank_matrix123_test.dart' show MatrixPrinting;

void main() {
  for (final kind in ['order', 'acceptance']) {
    testWidgets(
      '$kind tapped unit price survives remarks, PDF and return without becoming item',
      (t) async {
        final oldPrinting = PrintingPlatform.instance;
        PrintingPlatform.instance = MatrixPrinting();
        addTearDown(() => PrintingPlatform.instance = oldPrinting);
        final p = TradeDocumentFormDraft.fromPayload(
          body(),
          allowAmountEditing: true,
          initializeDefaults: true,
          initializeExtendedFields: true,
          initializeFlexiblePeriod: true,
        ).payload..['kind'] = kind;
        p['form_fields']['rows'][0]['item'] = '';
        if (kind == 'acceptance') p['acceptance_text'] = '承諾します。';
        p['issuer'] = {
          ...p['issuer'],
          'representative_name': '登録代表者',
          'document_contacts': [
            {'label': 'ホームページ', 'value': 'https://example.invalid/registered'},
          ],
        };
        final expected = jsonDecode(jsonEncode(p)) as Map<String, dynamic>;
        expected['form_fields']['rows'][0]['unit_price_yen'] = 4321;
        expected['notes'] = '利用者が入力した特記事項だけ';
        final bytes = (await t.runAsync(
          () => TradeDocumentFormRenderer.canonical(expected),
        ))!;
        final out = Directory('../proof124')..createSync();
        File('${out.path}/$kind.pdf').writeAsBytesSync(bytes);
        File('${out.path}/$kind.json').writeAsStringSync(jsonEncode(expected));
        Map<String, dynamic>? previewed;
        final h = await mount(
          t,
          payload: p,
          extended: true,
          preview: (value) async {
            previewed = jsonDecode(jsonEncode(value)) as Map<String, dynamic>;
            expect(jsonEncode(value), jsonEncode(expected));
            return bytes;
          },
        );
        final rowRect = t.getRect(target('row_0'));
        // Unit-price column center in the actual paper hit geometry.
        await t.tapAt(
          Offset(rowRect.left + rowRect.width * .625, rowRect.center.dy),
        );
        await t.pumpAndSettle();
        t.testTextInput.enterText('4321');
        await t.pump();
        expect(
          t
              .widget<TextField>(input('form.rows.0.unit_price_yen'))
              .controller!
              .text,
          '4321',
        );
        expect(
          t.widget<TextField>(input('form.rows.0.item')).controller!.text,
          '',
        );
        await t.tap(confirm);
        await t.pumpAndSettle();
        expect(
          target('notes'),
          findsOneWidget,
          reason: t.allWidgets
              .whereType<CompanyLogoText113>()
              .map((w) => w.data)
              .join('|'),
        );
        await t.tap(target('notes'));
        await t.pumpAndSettle();
        await t.enterText(input('base.notes'), '利用者が入力した特記事項だけ');
        await t.tap(confirm);
        await t.pumpAndSettle();
        await t.tap(find.text('PDF確認'));
        await t.pump(const Duration(seconds: 1));
        expect(previewed!['form_fields']['rows'][0]['unit_price_yen'], 4321);
        expect(previewed!['form_fields']['rows'][0]['item'], '');
        expect(
          find.text('正式PDFの確認'),
          findsOneWidget,
          reason: t.allWidgets
              .whereType<CompanyLogoText113>()
              .map((w) => w.data)
              .join('|'),
        );
        await t.pump(const Duration(milliseconds: 350));
        await t.tap(find.byType(BackButton).last);
        await t.pumpAndSettle();
        await t.tap(target('row_0'));
        await t.pumpAndSettle();
        expect(
          input('form.rows.0.unit_price_yen'),
          findsOneWidget,
          reason: t.allWidgets
              .whereType<CompanyLogoText113>()
              .map((w) => w.data)
              .join('|'),
        );
        expect(
          t
              .widget<TextField>(input('form.rows.0.unit_price_yen'))
              .controller!
              .text,
          '4321',
        );
        expect(
          t.widget<TextField>(input('form.rows.0.item')).controller!.text,
          '',
        );
        await t.tap(confirm);
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('trade-touch-save')));
        await t.pumpAndSettle();
        expect(
          h.saves.single['form_fields']['rows'][0]['unit_price_yen'],
          4321,
        );
        expect(h.saves.single['form_fields']['rows'][0]['item'], '');
        expect(h.saves.single['notes'], '利用者が入力した特記事項だけ');
      },
    );
  }
}

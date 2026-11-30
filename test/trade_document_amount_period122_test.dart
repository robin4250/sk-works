import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/trade_document_form_draft.dart';
import 'package:sk_works/features/shared/standalone_trade_document_validation.dart';
import 'package:sk_works/features/shared/trade_document_form_renderer.dart';
import 'trade_document_touch_editor_test.dart' as ui;

TradeDocumentFormDraft fresh(String kind) {
  final payload = ui.body()..['kind'] = kind;
  payload['acceptance_text'] = '記載条件で承諾します。';
  return TradeDocumentFormDraft.fromPayload(
    payload,
    allowAmountEditing: true,
    initializeDefaults: true,
    initializeExtendedFields: true,
    initializeFlexiblePeriod: true,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final kind in ['order', 'acceptance']) {
    test(
      '$kind retains caption with money and accepts three completion modes',
      () async {
        final initial = fresh(kind);
        expect(initial.payload['form_fields']['schema'], 3);
        expect(
          initial.payload['form_fields']['amount_description'],
          '下記「施工単価内訳書」による',
        );
        for (final end in ['2026-10-31', '完成まで', '〜']) {
          final draft = initial.withChanges({'period_end': end});
          validateStandaloneTradeDocumentDraft(draft);
          expect(draft.payload['total_amount_yen'], 110000);
          final bytes = await TradeDocumentFormRenderer.canonical(
            draft.payload,
          );
          expect(bytes.length, greaterThan(1000));
          final dir = Platform.environment['SKO_PDF_OUTPUT_DIR'];
          if (dir != null) {
            Directory(dir).createSync(recursive: true);
            File(
              '$dir/$kind-${end == '完成まで'
                  ? 'completion'
                  : end == '〜'
                  ? 'open'
                  : 'dates'}.pdf',
            ).writeAsBytesSync(bytes);
          }
        }
        validateStandaloneTradeDocumentDraft(
          initial.withChanges({
            'total_amount_yen': null,
            'tax_amount_yen': null,
          }),
        );
      },
    );
    testWidgets('$kind shows caption and completion choices', (t) async {
      final h = await ui.mount(
        t,
        payload: fresh(kind).payload,
        amount: true,
        extended: true,
        size: const Size(900, 1200),
      );
      expect(find.textContaining('下記「施工単価内訳書」による'), findsWidgets);
      await t.tap(ui.target('period'));
      await t.pumpAndSettle();
      expect(find.text('日付を指定'), findsOneWidget);
      expect(find.text('完成まで'), findsOneWidget);
      expect(find.text('〜'), findsOneWidget);
      await t.tap(find.text('完成まで'));
      await t.tap(ui.confirm);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('trade-touch-save')));
      await t.pumpAndSettle();
      expect(h.saves.single['period_end'], '完成まで');
      expect(h.saves.single['form_fields']['schema'], 3);
    });
  }
  test('saved schema2 keeps strict dates', () {
    final legacy = TradeDocumentFormDraft.fromPayload(
      ui.body(),
      allowAmountEditing: true,
      initializeDefaults: true,
      initializeExtendedFields: true,
    );
    expect(legacy.payload['form_fields']['schema'], 2);
    expect(
      () => legacy.withChanges({'period_end': '完成まで'}),
      throwsFormatException,
    );
  });
}

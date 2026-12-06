import 'dart:convert';
import 'dart:io';
import 'package:sk_works/features/shared/company_seal_pdf.dart';
// ignore: implementation_imports
import 'package:printing/src/interface.dart' show PrintingPlatform;
import 'document_blank_matrix123_test.dart' show MatrixPrinting;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/trade_document_form_draft.dart';
import 'package:sk_works/domain/trade_document_party_display126.dart';
import 'package:sk_works/features/shared/trade_document_form_renderer.dart';
import 'package:sk_works/features/shared/trade_document_issuer_name125.dart';
import 'trade_document_touch_editor_test.dart'
    show body, mount, target, input, confirm;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await CompanySealPdf.loadFont();
  });
  late PrintingPlatform prior;
  setUp(() {
    prior = PrintingPlatform.instance;
    PrintingPlatform.instance = MatrixPrinting();
  });
  tearDown(() {
    PrintingPlatform.instance = prior;
  });
  for (final monthly in [false, true]) {
    for (final kind in ['order', 'acceptance']) {
      testWidgets(
        '$kind monthly=$monthly changes only paper company name and keeps identity, amounts and seal snapshot',
        (t) async {
          final p = TradeDocumentFormDraft.fromPayload(
            body(),
            allowAmountEditing: true,
            initializeDefaults: true,
            initializeExtendedFields: true,
            initializeFlexiblePeriod: true,
          ).payload;
          p['kind'] = kind;
          if (kind == 'acceptance') p['acceptance_text'] = '承諾します。';
          p['form_fields']['schema'] = monthly ? 4 : 3;
          p['company_seal_enabled'] = true;
          final original = jsonDecode(jsonEncode(p)) as Map;
          final h = await mount(
            t,
            payload: p,
            amount: !monthly,
            extended: true,
          );
          await t.tap(target('issuer'));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const Key('trade-document-company-name125')));
          await t.pumpAndSettle();
          expect(
            t
                .widget<TextField>(input('form.issuer_display_name'))
                .controller!
                .text,
            '登録自社',
          );
          await t.enterText(input('form.issuer_display_name'), '変更建設株式会社');
          for (final e in const {
            'address': '変更住所一丁目',
            'representative_name': '変更代表太郎',
            'phone': '03-1234-5678',
            'fax': '03-1234-5679',
            'postal_code': '100-0001',
            'representative_title': '代表取締役',
            'corporate_number': '1234567890123',
          }.entries) {
            await t.ensureVisible(input('form.issuer_display_${e.key}'));
            await t.enterText(input('form.issuer_display_${e.key}'), e.value);
          }
          await t.ensureVisible(confirm);
          await t.tap(confirm);
          await t.pumpAndSettle();
          expect(find.text('変更建設株式会社'), findsOneWidget);
          expect(
            find.byKey(const Key('trade-input-seal-position')),
            findsNothing,
          );
          await t.tap(find.byKey(const Key('trade-touch-save')));
          await t.pumpAndSettle();
          final saved = h.saves.single;
          final shown = tradePartyDisplay126(saved, 'issuer');
          expect(shown['address'], '変更住所一丁目');
          expect(shown['phone'], '03-1234-5678');
          expect(shown['fax'], '03-1234-5679');
          expect(shown['representative_name'], '変更代表太郎');
          expect(saved['issuer'], original['issuer']);
          expect(saved['counterparty'], original['counterparty']);
          expect(saved['total_amount_yen'], original['total_amount_yen']);
          expect(
            saved['company_seal_snapshot'],
            original['company_seal_snapshot'],
          );
          expect(saved['company_seal_enabled'], true);
          expect(tradeDocumentIssuerName125(saved), '変更建設株式会社');
          expect(
            tradeDocumentIssuerName125(jsonDecode(jsonEncode(saved))),
            '変更建設株式会社',
          );
          expect(p, original);
          final bytes = (await t.runAsync(
            () => TradeDocumentFormRenderer.canonical(saved),
          ))!;
          final out = Directory('../proof126/trade')
            ..createSync(recursive: true);
          File(
            '${out.path}/${monthly ? 'monthly' : 'standalone'}-$kind.pdf',
          ).writeAsBytesSync(bytes);
          File(
            '${out.path}/${monthly ? 'monthly' : 'standalone'}-$kind.json',
          ).writeAsStringSync(jsonEncode(saved));
          final reopened = await mount(
            t,
            payload: saved,
            amount: !monthly,
            extended: true,
          );
          await t.tap(target('issuer'));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const Key('trade-document-company-name125')));
          await t.pumpAndSettle();
          expect(
            t
                .widget<TextField>(input('form.issuer_display_name'))
                .controller!
                .text,
            '変更建設株式会社',
          );
          for (final key in tradePartyDisplayLimits126.keys) {
            await t.ensureVisible(input('form.issuer_display_$key'));
            await t.enterText(input('form.issuer_display_$key'), '');
          }
          await t.ensureVisible(confirm);
          await t.tap(confirm);
          await t.pumpAndSettle();
          expect(
            find.byKey(const Key('trade-input-seal-position')),
            findsNothing,
          );
          await t.tap(find.byKey(const Key('trade-touch-save')));
          await t.pumpAndSettle();
          final blank = reopened.saves.single;
          for (final key in tradePartyDisplayLimits126.keys) {
            expect(tradePartyDisplay126(blank, 'issuer')[key], '');
          }
          File(
            '${out.path}/blank-${monthly ? 'monthly' : 'standalone'}-$kind.pdf',
          ).writeAsBytesSync(
            (await t.runAsync(
              () => TradeDocumentFormRenderer.canonical(blank),
            ))!,
          );
        },
      );
    }
  }
  test(
    'display names are explicit, single-line and bounded; old payloads retain registered company',
    () {
      final draft = TradeDocumentFormDraft.fromPayload(
        body(),
        allowAmountEditing: true,
        initializeDefaults: true,
        initializeExtendedFields: true,
      );
      final original = draft.payload;
      expect(tradeDocumentIssuerName125(original), '登録自社');
      for (final name in ['', '変更建設株式会社']) {
        final changed = draft.withChanges({
          'form_fields': {
            ...original['form_fields'] as Map,
            'issuer_display_name': name,
          },
        });
        expect(tradeDocumentIssuerName125(changed.payload), name);
        expect(changed.payload['issuer'], original['issuer']);
      }
      for (final name in ['a' * 201, '改行\n会社']) {
        expect(
          () => draft.withChanges({
            'form_fields': {
              ...original['form_fields'] as Map,
              'issuer_display_name': name,
            },
          }),
          throwsFormatException,
        );
      }
    },
  );
  test('counterparty display overrides preserve registered identity and validate every field', () async {
    final draft=TradeDocumentFormDraft.fromPayload(body(),allowAmountEditing:true,initializeDefaults:true,initializeExtendedFields:true,initializeFlexiblePeriod:true);
    final original=draft.payload;
    for(final party in ['issuer','counterparty']) {
      final changed=draft.withChanges({'form_fields':{...original['form_fields'] as Map,
        for(final field in tradePartyDisplayLimits126.keys) '${party}_display_$field':''}});
      expect(changed.payload[party],original[party]);
      for(final key in tradePartyDisplayLimits126.keys) {
        expect(tradePartyDisplay126(changed.payload,party)[key],'');
      }
      for(final entry in tradePartyDisplayLimits126.entries){
        expect(()=>draft.withChanges({'form_fields':{...original['form_fields'] as Map,'${party}_display_${entry.key}':'a'*(entry.value+1)}}),throwsFormatException);
      }
    }
  });

}

import 'dart:convert';
import 'dart:io';
import 'package:sk_works/features/shared/company_seal_pdf.dart';
// ignore: implementation_imports
import 'package:printing/src/interface.dart' show PrintingPlatform;
import 'document_blank_matrix123_test.dart' show MatrixPrinting;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/trade_document_form_draft.dart';
import 'package:sk_works/features/shared/trade_document_form_renderer.dart';
import 'package:sk_works/features/shared/trade_document_issuer_name125.dart';
import 'trade_document_touch_editor_test.dart' show body, mount, target, input, confirm;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await CompanySealPdf.loadFont(); });
  late PrintingPlatform prior;
  setUp((){prior=PrintingPlatform.instance;PrintingPlatform.instance=MatrixPrinting();});
  tearDown((){PrintingPlatform.instance=prior;});
  for (final monthly in [false, true]) {
    for (final kind in ['order','acceptance']) {
      testWidgets('$kind monthly=$monthly changes only paper company name and keeps identity, amounts and seal snapshot', (t) async {
        final p = TradeDocumentFormDraft.fromPayload(body(),allowAmountEditing:true,
          initializeDefaults:true,initializeExtendedFields:true,initializeFlexiblePeriod:true).payload;
        p['kind']=kind;
        if(kind=='acceptance')p['acceptance_text']='承諾します。';
        p['form_fields']['schema']=monthly?4:3;
        p['company_seal_enabled']=true;
        final original=jsonDecode(jsonEncode(p)) as Map;
        final h=await mount(t,payload:p,amount:!monthly,extended:true);
        await t.tap(target('issuer'));await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('trade-document-company-name125')));await t.pumpAndSettle();
        expect(t.widget<TextField>(input('form.issuer_display_name')).controller!.text,'登録自社');
        await t.enterText(input('form.issuer_display_name'),'変更建設株式会社');
        await t.tap(confirm);await t.pumpAndSettle();
        expect(find.text('変更建設株式会社'),findsOneWidget);
        expect(find.byKey(const Key('trade-input-seal-position')),findsNothing);
        await t.tap(find.byKey(const Key('trade-touch-save')));await t.pumpAndSettle();
        final saved=h.saves.single;
        expect(saved['issuer'],original['issuer']);
        expect(saved['counterparty'],original['counterparty']);
        expect(saved['total_amount_yen'],original['total_amount_yen']);
        expect(saved['company_seal_snapshot'],original['company_seal_snapshot']);
        expect(saved['company_seal_enabled'],true);
        expect(tradeDocumentIssuerName125(saved),'変更建設株式会社');
        expect(tradeDocumentIssuerName125(jsonDecode(jsonEncode(saved))),'変更建設株式会社');
        expect(p,original);
        final bytes=(await t.runAsync(()=>TradeDocumentFormRenderer.canonical(saved)))!;
        final out=Directory('../proof125/trade')..createSync(recursive:true);
        File('${out.path}/${monthly?'monthly':'standalone'}-$kind.pdf').writeAsBytesSync(bytes);
        File('${out.path}/${monthly?'monthly':'standalone'}-$kind.json').writeAsStringSync(jsonEncode(saved));
        await mount(t,payload:saved,amount:!monthly,extended:true);
        await t.tap(target('issuer'));await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('trade-document-company-name125')));await t.pumpAndSettle();
        expect(t.widget<TextField>(input('form.issuer_display_name')).controller!.text,'変更建設株式会社');
        await t.enterText(input('form.issuer_display_name'),'');
        await t.tap(confirm);await t.pumpAndSettle();
        expect(find.byKey(const Key('trade-input-seal-position')),findsNothing);
      });
    }
  }
  test('display names are explicit, single-line and bounded; old payloads retain registered company',(){
    final draft=TradeDocumentFormDraft.fromPayload(body(),allowAmountEditing:true,initializeDefaults:true,initializeExtendedFields:true);
    final original=draft.payload;
    expect(tradeDocumentIssuerName125(original),'登録自社');
    for(final name in ['','変更建設株式会社']){
      final changed=draft.withChanges({'form_fields':{...original['form_fields'] as Map,'issuer_display_name':name}});
      expect(tradeDocumentIssuerName125(changed.payload),name);
      expect(changed.payload['issuer'],original['issuer']);
    }
    for(final name in ['a'*201,'改行\n会社']){
      expect(()=>draft.withChanges({'form_fields':{...original['form_fields'] as Map,'issuer_display_name':name}}),throwsFormatException);
    }
  });
}

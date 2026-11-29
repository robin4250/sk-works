import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/trade_document_form_draft.dart';
import 'package:sk_works/domain/trade_document_terms_snapshot.dart';
import 'package:sk_works/domain/company_seal_snapshot.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/features/shared/company_seal_pdf.dart';
import 'package:sk_works/features/shared/trade_document_terms_pdf.dart';
import 'contract_delivery_front99.dart';

const supportClause99 = '安全衛生管理及び業務支援に関する費用負担\n\n'
    '甲は乙に対し、作業服の提供、資格取得支援、安全衛生管理及び各種事務支援を必要に応じて実施する。'
    'これらの支援に伴う適法な費用負担については、実際の支援内容及び費用に基づき双方で確認し、'
    '毎月「月次業務支援費精算」として精算する。なお、法令上、甲が負担すべき費用は精算対象外とする。';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('user requested separate open-ended contract PDFs from registered companies', () async {
    final path = Platform.environment['SKO_CONTRACT99_CONTEXT']!;
    final context = jsonDecode(File(path).readAsStringSync()) as Map;
    final output = Directory(Platform.environment['SKO_CONTRACT99_OUTPUT']!)..createSync(recursive: true);
    final own = Map<String, dynamic>.from(context['own'] as Map);
    final template = context['template'] as Map;
    final before = jsonEncode(context);
    final manifest = <Map<String, dynamic>>[];
    const rates = {'長谷川興業': 27000, '小野寺架設': 24500, 'アテフ': 22500};
    final seal = CompanySealSnapshot.forPreview({...own, 'id': own['company_id']});
    for (final raw in context['counterparties'] as List) {
      final party = Map<String, dynamic>.from(raw as Map);
      final name = party['name'] as String;
      expect(rates.containsKey(name), true);
      for (final kind in ['order', 'acceptance']) {
        final order = kind == 'order';
        final issuer = order ? own : party;
        final counter = order ? party : own;
        final fields = TradeDocumentFormFields.empty().toJson();
        fields['schema'] = 2;
        fields['issuer_representative_title'] = order ? '代表取締役' : '代表者';
        fields['amount_description'] = '下記「施工単価内訳書」による（数量・総額は実績に基づき精算）';
        fields['work_content'] = template['work_name'];
        fields['issuer_phone'] = issuer['phone'] ?? '';
        fields['issuer_fax'] = issuer['fax'] ?? '';
        fields['rows'][0] = {'item': '日額契約単価', 'quantity': '', 'unit': '人日',
          'unit_price_yen': rates[name], 'amount_yen': null, 'note': '数量は実績による'};
        fields['rows'][1] = {'item': '福利厚生費', 'quantity': '', 'unit': '',
          'unit_price_yen': null, 'amount_yen': null, 'note': '15％'};
        fields['rows'][2] = {'item': '消費税', 'quantity': '', 'unit': '',
          'unit_price_yen': null, 'amount_yen': null, 'note': '10％'};
        TradeDocumentFormFields.fromJson(fields);
        final payload = TradeDocumentTermsSnapshot.initialize({
          'version': 1, 'kind': kind, 'month': '2026-10',
          'issue_date': '2026-09-15', 'order_date': '2026-09-15',
          'period_start': '2026-10-01', 'period_end': '',
          'total_amount_yen': null, 'tax_amount_yen': null,
          'pricing_mode': 'unit_price_agreement',
          'issuer': issuer, 'counterparty': counter,
          'work_name': template['work_name'], 'work_address': template['work_address'],
          'intro_text': template['intro_text'],
          'acceptance_text': (template['acceptance_text'] as String).replaceAll('{order_date}', '2026年9月15日'),
          'payment_conditions': template['payment_conditions'],
          'notes': supportClause99, 'form_fields': fields,
          'company_seal_enabled': order,
          'company_seal_snapshot': order ? {'version': 1, 'style': seal.style, 'name': seal.name, 'company_id': seal.companyId} : null,
        });
        final font = await CompanySealPdf.loadFont();
        final doc = pw.Document(theme: pw.ThemeData.withFont(base: font, bold: font));
        await ContractDeliveryFront99.append(doc, payload, regularFont: font, boldFont: font);
        TradeDocumentTermsPdf.append(doc, payload, regularFont: font, boldFont: font);
        final bytes = await doc.save();
        final filename = '${name}_${order ? '注文書' : '請書'}_2026-09-15.pdf';
        File('${output.path}/$filename').writeAsBytesSync(bytes);
        File('${output.path}/$filename.payload.private.json').writeAsStringSync(jsonEncode(payload));
        manifest.add({'file': filename, 'kind': kind, 'company': name,
          'unit_price_yen': rates[name], 'sha256': sha256.convert(bytes).toString(),
          'issue_date': '2026-09-15', 'period_start': '2026-10-01', 'period_end': '',
          'seal': order ? seal.style : 'none', 'notes': supportClause99,
          'signed_or_approved_by_counterparty': false});
      }
    }
    expect(manifest.length, 6);
    expect(jsonEncode(context), before);
    File('${output.path}/manifest.private.json').writeAsStringSync(jsonEncode(manifest));
  });
}

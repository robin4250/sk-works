import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/trade_document_form_draft.dart';
import 'package:sk_works/features/shared/standalone_trade_document.dart';
import 'package:sk_works/features/shared/trade_document_form_renderer.dart';
import 'trade_document_form_draft_test.dart' show formBody;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = Directory('../proof123/trade')..createSync(recursive: true);
  for (final monthly in [false, true]) {
    for (final acceptance in [false, true]) {
      for (final mode in ['blank', 'partial', 'normal']) {
        test(
          '${monthly ? 'monthly' : 'standalone'} ${acceptance ? 'acceptance' : 'order'} $mode preserves editable blanks, dates, original company/terms/money through reopen and PDF',
          () async {
            var payload = monthly
                ? formBody()
                : standaloneTradeDocument(
                    context: {
                      'acceptance': acceptance,
                      'issuer': {
                        'name': 'すみだ建設株式会社',
                        'address': '東京都墨田区',
                        'representative_name': '齊藤竜一',
                      },
                      'counterparty': {'name': '試験用会社'},
                      'company_seal_enabled': false,
                      'company_seal_snapshot': {
                        'version': 1,
                        'style': 'legacy',
                        'name': 'すみだ建設株式会社',
                      },
                    },
                    fields: const {},
                    fallbackMonth: '2026-11',
                    allowFlexiblePeriod: true,
                  ).payload;
            payload = {...payload, 'kind': acceptance ? 'acceptance' : 'order'};
            final original = jsonDecode(jsonEncode(payload)) as Map;
            var f = TradeDocumentFormFields.empty().toJson()
              ..addAll({
                'schema': monthly ? 4 : 3,
                'issuer_representative_title': '',
                'amount_description': '',
              });
            for (final key in [
              'issue_date',
              'order_date',
              'work_name',
              'work_address',
              'period_start',
              'period_end',
              'intro_text',
              'acceptance_text',
              'payment_conditions',
              'notes',
            ]) {
              payload[key] = '';
            }
            if (!monthly) {
              payload['total_amount_yen'] = null;
              payload['tax_amount_yen'] = null;
            }
            if (mode != 'blank') payload['work_name'] = '一部入力の工事';
            if (mode == 'normal') {
              payload.addAll({
                'issue_date': '2026-11-01',
                'order_date': '2026-11-01',
                'work_address': '東京都墨田区',
                'period_start': '2026-11-01',
                'period_end': '2026-11-30',
                'intro_text': '工事を発注します',
                'acceptance_text': '注文を承諾します',
                'payment_conditions': '翌月支払い',
                'notes': '試験記入',
              });
              if (!monthly) {
                payload['total_amount_yen'] = 110000;
                payload['tax_amount_yen'] = 10000;
              }
              f.addAll({
                'work_content': '足場作業',
                'amount_description': '下記「施工単価内訳書」による',
                'issuer_representative_title': '代表取締役',
                'progress_cutoff_day': 'month_end',
                'invoice_cutoff_day': 10,
                'payment_day': 25,
                'payment_month_offset': 1,
                'cash_ratio_percent': '100',
                'bill_ratio_percent': '0',
                'bill_months': 0,
                'supplies': '仮設材',
              });
              f['rows'][0] = {
                'item': '足場作業',
                'quantity': '1',
                'unit': '人日',
                'unit_price_yen': 100000,
                'amount_yen': 100000,
                'note': '確認',
              };
            }
            payload['form_fields'] = f;
            final draft = TradeDocumentFormDraft.fromPayload(
              payload,
              allowAmountEditing: !monthly,
            );
            draft.validateForSave(allowBlankFields: true);
            final persisted = jsonEncode(draft.payload);
            final reopened = TradeDocumentFormDraft.fromPayload(
              Map<String, dynamic>.from(jsonDecode(persisted) as Map),
              allowAmountEditing: !monthly,
              initializeDefaults: true,
              initializeExtendedFields: true,
              initializeFlexiblePeriod: !monthly,
            );
            expect(jsonEncode(reopened.payload), persisted);
            for (final key in [
              'issuer',
              'counterparty',
              'contract_terms',
              'company_seal_snapshot',
              'company_seal_enabled',
            ]) {
              expect(reopened.payload[key], original[key]);
            }
            if (monthly) {
              expect(
                reopened.payload['total_amount_yen'],
                original['total_amount_yen'],
              );
              expect(
                () => reopened.withChanges({'total_amount_yen': 0}),
                throwsFormatException,
              );
            }
            if (mode != 'normal') {
              expect(reopened.payload['issue_date'], '');
              expect(reopened.payload['period_end'], '');
              expect(reopened.payload['form_fields']['amount_description'], '');
            }
            final bytes = await TradeDocumentFormRenderer.canonical(
              reopened.payload,
            );
            expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
            expect(
              RegExp(
                r'/Type\s*/Page\b',
              ).allMatches(String.fromCharCodes(bytes)),
              hasLength(2),
            );
            File(
              '${out.path}/${monthly ? 'monthly' : 'standalone'}-${acceptance ? 'acceptance' : 'order'}-$mode.pdf',
            ).writeAsBytesSync(bytes);
          },
        );
      }
    }
  }
}

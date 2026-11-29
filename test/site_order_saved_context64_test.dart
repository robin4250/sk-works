import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/sites/site_order_saved_context64.dart';

String id(int n) => '64000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';
Map<String, dynamic> context() {
  final evidence =
      jsonDecode(
            File(
              'tool/canonical_renderer/synthetic-evidence.json',
            ).readAsStringSync(),
          )
          as Map;
  final body = Map<String, dynamic>.from(evidence['body'] as Map)
    ..['issuer_company_id'] = id(1)
    ..['counterparty_company_id'] = id(2)
    ..['transaction_id'] = id(3);
  body.addAll({
    'intro_text': '合成発注内容',
    'acceptance_text': '合成承諾内容',
    'form_fields': {
      'schema': 2,
      'work_content': '合成工事',
      'issuer_phone': '',
      'issuer_fax': '',
      'issuer_representative_title': '',
      'amount_description': '',
      'payments': {
        for (final k in ['advance', 'partial', 'completion'])
          k: {'choice': 'unspecified', 'date': null, 'amount_yen': null},
      },
      'progress_cutoff_day': null,
      'invoice_cutoff_day': null,
      'payment_day': null,
      'payment_month_offset': null,
      'cash_ratio_percent': null,
      'bill_ratio_percent': null,
      'bill_months': null,
      'supplies': '',
      'rows': List.generate(
        9,
        (_) => {
          'item': '',
          'quantity': '',
          'unit': '',
          'unit_price_yen': null,
          'amount_yen': null,
          'note': '',
        },
      ),
    },
  });
  return {
    'contract_version': 1,
    'order_id': id(4),
    'company_id': id(1),
    'expected_revision': 1,
    'document_id': id(3),
    'operation_id': id(5),
    'original_receipt_id': id(4),
    'sharing_state': 'not_observed',
    'predecessor_order_id': null,
    'deleted_for_issuer': false,
    'body': body,
    'can_edit': true,
    'can_delete': true,
    'requires_fresh_consent': true,
    'site_id': id(6),
    'trade_company_id': id(7),
  };
}

SiteOrderSavedContext64 decode(Object? raw) =>
    SiteOrderSavedContext64.decode(raw, companyId: id(1), orderId: id(4));
void main() {
  test(
    'saved context binds issuer, original receipt and immutable source identifiers',
    () {
      final c = decode(context());
      expect(c.orderId, id(4));
      expect(c.siteId, id(6));
      expect(c.tradeId, id(7));
      expect(c.shared, isFalse);
      c.body['notes'] = 'changed outside';
      expect(c.body['notes'], isNot('changed outside'));
    },
  );
  for (final key in context().keys) {
    test('missing $key rejects incomplete saved context', () {
      final c = context()..remove(key);
      expect(() => decode(c), throwsStateError);
    });
  }
  test('foreign issuer, receipt, or document identity is rejected', () {
    for (final key in ['company_id', 'original_receipt_id', 'document_id']) {
      final c = context()..[key] = id(99);
      expect(() => decode(c), throwsStateError);
    }
    final c = context();
    (c['body'] as Map)['issuer_company_id'] = id(99);
    expect(() => decode(c), throwsStateError);
  });
  test('hidden originals cannot retain edit or delete permissions', () {
    final c = context()..['deleted_for_issuer'] = true;
    expect(() => decode(c), throwsStateError);
  });
  test('extra seal or metadata never enters the pure legal body', () {
    final c = context();
    (c['body'] as Map)['company_seal_enabled'] = true;
    expect(() => decode(c), throwsStateError);
  });
  test('empty rows or decimal stored amounts cannot seed the editor', () {
    final c = context();
    ((c['body'] as Map)['form_fields'] as Map)['rows'] = [];
    expect(() => decode(c), throwsStateError);
    final d = context();
    (d['body'] as Map)['total_amount_yen'] = 1.5;
    expect(() => decode(d), throwsStateError);
  });
}

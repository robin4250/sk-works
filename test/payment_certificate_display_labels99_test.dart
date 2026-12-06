import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:sk_works/domain/payment_certificate_display_labels99.dart';
import 'package:sk_works/domain/contract_settlement.dart';

Map<String, dynamic> receipt({bool draft = true}) => {
  'version': 1,
  'contract': 'payment_certificate_display_labels99',
  'actor_id': 'actor',
  'company_id': 'company',
  'partner_id': 'partner',
  'month': '2026-10-01',
  'document_id': 'document',
  'document_revision': 4,
  'draft': draft,
  'label_mode': draft ? 'live' : 'original',
  'labels': draft
      ? <Map<String, dynamic>>[
          {
            'source_key': 'payroll_employer_social',
            'effective_from': '2026-10-01',
            'revision': 1,
            'label': '月次業務支援費精算',
          },
        ]
      : [],
};
PaymentCertificateDisplayLabels99 parse(Object? v) =>
    PaymentCertificateDisplayLabels99.fromReceipt(
      v,
      actorId: 'actor',
      companyId: 'company',
      partnerId: 'partner',
      month: '2026-10',
      documentId: 'document',
      documentRevision: 4,
    );
Map<String, dynamic> snapshot() => {
  'contract_settlement_v1': {
    'version': 1,
    'blocked': false,
    'company_id': 'company',
    'partner_id': 'partner',
    'month': '2026-10-01',
    'settings_revision': 1,
    'total_yen': 107,
    'lines': <Map<String, dynamic>>[
      {
        'name': '社会保険 本人負担',
        'reason': 'original personal reason',
        'source': 'payroll_social',
        'amount_yen': 3,
        'source_reference': {
          'statement_id': 'statement',
          'revision': 1,
          'detail_md5': 'a' * 32,
        },
      },
      {
        'name': '社会保険 会社負担',
        'reason': 'original company reason',
        'source': 'payroll_employer_social',
        'amount_yen': 4,
        'source_reference': {
          'statement_id': 'statement',
          'revision': 1,
          'detail_md5': 'b' * 32,
        },
      },
      {
        'name': 'SKB会費',
        'reason': 'original fee reason',
        'source': 'fixed',
        'amount_yen': 100,
        'source_reference': null,
      },
    ],
  },
};
void main() {
  test('only company source displays current arbitrary configured label; raw snapshot and money intact', () {
    final raw = snapshot(), before = jsonEncode(raw);
    final financial = ContractSettlement.parse(
      raw,
      companyId: 'company',
      partnerId: 'partner',
      month: '2026-10',
      deductionsYen: 107,
    )!;
    final labels = parse(receipt());
    expect(
      financial.lines
          .map((l) => labels.displayName(l.sourceKey, l.name))
          .toList(),
      ['社会保険 本人負担', '月次業務支援費精算', 'SKB会費'],
    );
    expect(financial.lines.map((l) => l.name).toList(), [
      '社会保険 本人負担',
      '社会保険 会社負担',
      'SKB会費',
    ]);
    expect(financial.totalYen, 107);
    expect(financial.lines.map((l) => l.amountYen).toList(), [3, 4, 100]);
    expect(jsonEncode(raw), before);
    final other = receipt();
    (other['labels'] as List)[0]['label'] = '別の契約表示';
    expect(
      parse(other).displayName('payroll_employer_social', 'saved'),
      '別の契約表示',
    );
  });
  test('all actor company partner month document revision and contract boundaries reject mismatches', () {
    for (final key in [
      'actor_id',
      'company_id',
      'partner_id',
      'month',
      'document_id',
      'document_revision',
      'contract',
      'version',
    ]) {
      final v = receipt();
      v[key] = key == 'document_revision'
          ? 5
          : key == 'version'
          ? 2
          : 'other';
      expect(() => parse(v), throwsFormatException, reason: key);
    }
    final v = receipt();
    v['extra'] = 'unverified';
    expect(() => parse(v), throwsFormatException);
  });
  test('future effective date duplicate source nonemployer invalid label and unsupported schema fail closed', () {
    for (final patch in [
      {'effective_from': '2026-11-01'},
      {'effective_from': '2026-02-31'},
      {'revision': 0},
      {'source_key': 'payroll_social'},
      {'source_key': 'fixed'},
      {'label': ''},
      {'label': 'x\nmodified'},
      {'label': 'a' * 81},
    ]) {
      final v = receipt();
      (v['labels'] as List)[0].addAll(patch);
      expect(() => parse(v), throwsFormatException);
    }
    final v = receipt();
    (v['labels'] as List).add(
      Map<String, dynamic>.from((v['labels'] as List).first),
    );
    expect(() => parse(v), throwsFormatException);
  });
  test('historical final receipts have no overlay; unknown keys preserve original labels', () {
    final labels = parse(receipt(draft: false));
    expect(
      labels.displayName('payroll_employer_social', 'original'),
      'original',
    );
    final v = receipt();
    v['draft'] = false;
    expect(() => parse(v), throwsFormatException);
    expect(
      parse(receipt()).displayName('payroll_custom_deduction:item', 'saved'),
      'saved',
    );
  });
  test('source is retained only for unambiguous employer rule; financial parse validation remains', () {
    final raw = snapshot();
    (raw['contract_settlement_v1']['lines'] as List).add(
      Map<String, dynamic>.from(raw['contract_settlement_v1']['lines'][1]),
    );
    expect(
      () => ContractSettlement.parse(
        raw,
        companyId: 'company',
        partnerId: 'partner',
        month: '2026-10',
        deductionsYen: 107,
      ),
      throwsFormatException,
    );
  });
  test(
    'frozen final labels survive while historical originals keep raw names',
    () {
      final frozen = receipt();
      frozen['draft'] = false;
      frozen['label_mode'] = 'frozen';
      expect(
        parse(frozen).displayName('payroll_employer_social', 'original'),
        '月次業務支援費精算',
      );
      expect(
        parse(receipt(draft: false))
            .displayName('payroll_employer_social', 'original'),
        'original',
      );
      final invalid = receipt();
      invalid['label_mode'] = 'frozen';
      expect(() => parse(invalid), throwsFormatException);
      final other = receipt();
      other['draft'] = false;
      other['label_mode'] = 'unknown';
      expect(() => parse(other), throwsFormatException);
    },
  );
  test(
    'metadata revision/effective date changes invalidate render fingerprint',
    () {
      final old = parse(receipt());
      final v = receipt();
      v['labels'][0]['revision'] = 2;
      expect(parse(v).fingerprint, isNot(old.fingerprint));
    },
  );
}

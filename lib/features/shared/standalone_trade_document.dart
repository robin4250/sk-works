import '../../domain/company_document_contact.dart';
import 'trade_document_attachment.dart';
import '../../domain/trade_document_terms_snapshot.dart';
import '../../domain/partner_company_bank_account.dart';

/// Builds only an ephemeral PDF payload; never a financial/source record.
TradeDocumentAttachment standaloneTradeDocument({
  required Map<String, dynamic> context,
  required Map<String, String> fields,
  bool allowFlexiblePeriod = false,
  String? fallbackMonth,
}) {
  final acceptance = context['acceptance'] == true;
  final allowBlankFields = fallbackMonth != null;
  String inputText(String key, int max) {
    final value = fields[key]?.trim() ?? '';
    if ((!allowBlankFields && value.isEmpty) || value.runes.length > max) {
      throw StateError('必須項目・文字数を確認してください。');
    }
    return value;
  }

  String date(String key) {
    final value = inputText(key, 10);
    if (allowBlankFields && value.isEmpty) return value;
    final parsed = DateTime.tryParse(value);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ||
        parsed == null ||
        parsed.toIso8601String().substring(0, 10) != value) {
      throw StateError('日付はYYYY-MM-DDで入力してください。');
    }
    return value;
  }

  final issue = date('issue_date');
  final order = date('order_date');
  final payload = <String, dynamic>{
    'version': 1,
    'kind': acceptance ? 'acceptance' : 'order',
    'month': issue.isEmpty ? fallbackMonth : issue.substring(0, 7),
    'issue_date': issue,
    'order_date': order,
    'work_name': inputText('work_name', 240),
    'work_address': inputText('work_address', 240),
    'company_seal_snapshot': context['company_seal_snapshot'],
    'company_seal_enabled': context['company_seal_enabled'] == true,
  };
  for (final party in ['issuer', 'counterparty']) {
    final original = Map<String, dynamic>.from(context[party] as Map);
    if ((original['name'] as String? ?? '').trim().isEmpty) {
      throw StateError('会社名を登録してください。');
    }
    final values = <String, dynamic>{
      'name': original['name'],
      if (party == 'issuer' && original.containsKey('document_contacts'))
        'document_contacts': CompanyDocumentContact.parse(
          original['document_contacts'],
        ).map((e) => e.toJson()).toList(),
      for (final key in ['phone', 'fax'])
        if (original[key] is String) key: original[key],
    };
    for (final key in ['address', 'corporate_number', 'representative_name']) {
      final value =
          fields['$party.$key']?.trim() ??
          original[key]?.toString().trim() ??
          '';
      if (value.runes.length >
              (key == 'address'
                  ? 240
                  : key == 'representative_name'
                  ? 80
                  : 13) ||
          (key == 'corporate_number' &&
              value.isNotEmpty &&
              !RegExp(r'^[0-9]{13}$').hasMatch(value))) {
        throw StateError('会社情報の文字数・法人番号を確認してください。');
      }
      if (!allowBlankFields && key != 'corporate_number' && value.isEmpty) {
        throw StateError('住所・代表者名の不足情報を入力してください。');
      }
      values[key] = value;
    }
    payload[party] = values;
  }
  for (final key in [
    'intro_text',
    'payment_conditions',
    'notes',
    'acceptance_text',
  ]) {
    final value = fields[key]?.trim() ?? '';
    if (value.runes.length > (key == 'notes' ? 600 : 400)) {
      throw StateError('文面の文字数を確認してください。');
    }
    payload[key] = value.replaceAll('{order_date}', order);
  }
  if (!acceptance || allowFlexiblePeriod) {
    if (context['counterparty_bank'] != null) {
      // Frozen repository context only; editable fields cannot replace a bank.
      final company = context['company_id'],
          partner = context['partner_company_id'];
      if (company is! String || partner is! String) {
        throw StateError('振込先の登録会社を確認できません。');
      }
      payload['counterparty_bank'] = PartnerCompanyBankAccount.fromJson(
        context['counterparty_bank'],
        companyId: company,
        partnerCompanyId: partner,
      ).toJson();
    }
    final start = date('period_start');
    payload['period_start'] = start;
    final end = fields['period_end']?.trim() ?? '';
    final periodEnd =
        allowFlexiblePeriod && const ['完成まで', '〜'].contains(end)
        ? end
        : date('period_end');
    payload['period_end'] = periodEnd;
    if (start.isNotEmpty &&
        periodEnd.isNotEmpty &&
        !const ['完成まで', '〜'].contains(periodEnd) &&
        start.compareTo(periodEnd) > 0) {
      throw StateError('工期を確認してください。');
    }
    for (final key in ['total_amount_yen', 'tax_amount_yen']) {
      if ((allowBlankFields || allowFlexiblePeriod) &&
          (fields[key]?.trim() ?? '').isEmpty) {
        continue;
      }
      final input = inputText(key, 12);
      if (!RegExp(r'^\d+$').hasMatch(input)) {
        throw StateError('請負代金・消費税額を整数で入力してください。');
      }
      final value = int.parse(input);
      if (value > 2147483647) throw StateError('金額が帳票の上限を超えています。');
      payload[key] = value;
    }
    final tax = payload['tax_amount_yen'] as int?;
    final total = payload['total_amount_yen'] as int?;
    if (tax != null && (total == null ? !allowBlankFields : tax > total)) {
      throw StateError('消費税額が請負代金を超えています。');
    }
  }
  return TradeDocumentAttachment.fromJson({
    'version': 1,
    'payload': TradeDocumentTermsSnapshot.initialize(payload),
  });
}

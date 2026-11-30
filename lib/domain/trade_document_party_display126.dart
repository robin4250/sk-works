/// Printable overrides never replace the registered party identity.
const tradePartyDisplayLimits126 = <String, int>{
  'name': 200,
  'address': 400,
  'postal_code': 32,
  'representative_name': 200,
  'representative_title': 32,
  'phone': 40,
  'fax': 40,
  'corporate_number': 40,
};
Map<String, dynamic> tradePartyDisplay126(
  Map<String, dynamic> payload,
  String party,
) {
  if (!const ['issuer', 'counterparty'].contains(party)) {
    throw ArgumentError.value(party);
  }
  final result = Map<String, dynamic>.from(payload[party] as Map);
  final fields = payload['form_fields'];
  if (fields is Map) {
    if (party == 'issuer' &&
        !fields.containsKey('issuer_display_representative_title') &&
        fields['issuer_representative_title'] is String &&
        (fields['issuer_representative_title'] as String).isNotEmpty) {
      result['representative_title'] = fields['issuer_representative_title'];
    }
    for (final entry in tradePartyDisplayLimits126.entries) {
      final key = '${party}_display_${entry.key}';
      if (!fields.containsKey(key)) continue;
      final value = fields[key];
      if (value is! String ||
          value.runes.length > entry.value ||
          RegExp(r'[\x00-\x1f\x7f]').hasMatch(value)) {
        throw const FormatException('会社情報は各項目の文字数以内の1行で入力してください。');
      }
      result[entry.key] = value;
    }
  }
  return result;
}

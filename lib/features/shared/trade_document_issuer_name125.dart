/// The paper's display name is separate from the authorized issuer identity.
String tradeDocumentIssuerName125(Map<String, dynamic> payload) {
  final fields = payload['form_fields'];
  if (fields is Map && fields.containsKey('issuer_display_name')) {
    final value = fields['issuer_display_name'];
    if (value is! String ||
        value.runes.length > 200 ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(value)) {
      throw const FormatException('会社名は200文字以内の1行で入力してください。');
    }
    return value;
  }
  return (payload['issuer'] as Map)['name']?.toString() ?? '';
}

import 'dart:convert';

/// Verified display metadata only. Never changes a financial snapshot or amount.
class PaymentCertificateDisplayLabels99 {
  PaymentCertificateDisplayLabels99._(this._labels, this.fingerprint);
  final Map<String, String> _labels;
  final String fingerprint;
  String displayName(String sourceKey, String original) =>
      _labels[sourceKey] ?? original;

  factory PaymentCertificateDisplayLabels99.fromReceipt(
    Object? raw, {
    required String actorId,
    required String companyId,
    required String partnerId,
    required String month,
    required String documentId,
    required int documentRevision,
  }) {
    const keys = {
      'version',
      'contract',
      'actor_id',
      'company_id',
      'partner_id',
      'month',
      'document_id',
      'document_revision',
      'draft',
      'labels',
      'label_mode',
    };
    void invalid() => throw const FormatException('帳票の表示名と対象・版を確認できません。');
    if (actorId.isEmpty ||
        companyId.isEmpty ||
        partnerId.isEmpty ||
        documentId.isEmpty ||
        documentRevision < 1 ||
        raw is! Map ||
        raw.length != keys.length ||
        !raw.keys.every(keys.contains) ||
        raw['version'] != 1 ||
        raw['contract'] != 'payment_certificate_display_labels99' ||
        raw['actor_id'] != actorId ||
        raw['company_id'] != companyId ||
        raw['partner_id'] != partnerId ||
        raw['month'] != '$month-01' ||
        raw['document_id'] != documentId ||
        raw['document_revision'] != documentRevision ||
        raw['draft'] is! bool ||
        raw['labels'] is! List) {
      invalid();
    }
    final value = raw as Map;
    final labels = <String, String>{};
    final entries = value['labels'] as List;
    if (!const {'live', 'frozen', 'original'}.contains(value['label_mode']) ||
        (value['draft'] == true && value['label_mode'] != 'live') ||
        (value['draft'] == false && value['label_mode'] == 'live') ||
        (value['label_mode'] == 'original' && entries.isNotEmpty)) {
      invalid();
    }
    for (final item in entries) {
      if (item is! Map ||
          item.length != 4 ||
          !item.keys.every(
            {'source_key', 'effective_from', 'revision', 'label'}.contains,
          ) ||
          item['source_key'] != 'payroll_employer_social' ||
          item['revision'] is! int ||
          (item['revision'] as int) < 1 ||
          item['label'] is! String ||
          (item['label'] as String).trim().isEmpty ||
          (item['label'] as String).runes.length > 80 ||
          RegExp(r'[\x00-\x1f\x7f]').hasMatch(item['label'] as String) ||
          item['effective_from'] is! String) {
        invalid();
      }
      final start = item['effective_from'] as String;
      final date = DateTime.tryParse(start);
      if (!RegExp(r'^\d{4}-\d{2}-01$').hasMatch(start) ||
          date == null ||
          date.toIso8601String().substring(0, 10) != start ||
          start.compareTo('$month-01') > 0 ||
          labels.containsKey(item['source_key'])) {
        invalid();
      }
      labels[item['source_key'] as String] = item['label'] as String;
    }
    // Receipt includes the effective date and revision as well as visible labels.
    return PaymentCertificateDisplayLabels99._(
      Map.unmodifiable(labels),
      jsonEncode(value),
    );
  }
}

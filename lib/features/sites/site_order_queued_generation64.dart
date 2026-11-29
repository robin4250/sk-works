import 'dart:convert';

/// New authorization to generate an acceptance; never an approval or delivery.
/// Existing approval/job identities are read-only lineage, not reused consent.
Map<String, dynamic> siteOrderQueuedPreview64(
  Object? raw, {
  required String packageId,
  required String companyId,
}) {
  const keys = {
    'kind',
    'package_id',
    'preview_id',
    'expected_prior_job_id',
    'body_hash',
    'source_hash',
    'render_hash',
    'seal_hash',
    'body',
    'own_seal',
  };
  final uuid = RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$');
  final hash = RegExp(r'^[a-f0-9]{64}$');
  bool id(Object? v) =>
      v is String &&
      uuid.hasMatch(v) &&
      v != '00000000-0000-0000-0000-000000000000';
  if (raw is! Map ||
      raw.length != keys.length ||
      !raw.keys.every(keys.contains) ||
      raw['kind'] != 'queued_generation' ||
      raw['package_id'] != packageId ||
      !id(packageId) ||
      !id(companyId) ||
      !id(raw['preview_id']) ||
      !id(raw['expected_prior_job_id']) ||
      ![
        'body_hash',
        'source_hash',
        'render_hash',
        'seal_hash',
      ].every((k) => raw[k] is String && hash.hasMatch(raw[k] as String))) {
    throw StateError('請書の作成再開情報を確認できません。');
  }
  final body = raw['body'], seal = raw['own_seal'];
  const bodyKeys = {
    'version',
    'kind',
    'month',
    'issue_date',
    'order_date',
    'issuer_company_id',
    'counterparty_company_id',
    'transaction_id',
    'issuer',
    'counterparty',
    'work_name',
    'work_address',
    'period_start',
    'period_end',
    'total_amount_yen',
    'tax_amount_yen',
    'payment_conditions',
    'notes',
    'intro_text',
    'acceptance_text',
    'contract_terms',
    'form_fields',
  };
  if (body is! Map ||
      body.length != bodyKeys.length ||
      !body.keys.every(bodyKeys.contains) ||
      body['version'] is! int ||
      body['version'] != 1 ||
      body['kind'] != 'acceptance' ||
      body['issuer_company_id'] != companyId ||
      !id(body['transaction_id']) ||
      !id(body['counterparty_company_id']) ||
      body['counterparty_company_id'] == companyId ||
      body['issuer'] is! Map ||
      body['counterparty'] is! Map ||
      body['total_amount_yen'] is! int ||
      body['tax_amount_yen'] is! int ||
      body['contract_terms'] is! Map ||
      body['form_fields'] is! Map ||
      seal is! Map ||
      seal.length != 2 ||
      !seal.keys.every(const {'snapshot', 'seal_hash'}.contains) ||
      seal['snapshot'] is! Map ||
      seal['seal_hash'] != raw['seal_hash']) {
    throw StateError('請書の内容と自社印を確認できません。');
  }
  return Map<String, dynamic>.from(jsonDecode(jsonEncode(raw)) as Map);
}

Map<String, dynamic> siteOrderQueuedOutcome64(Object? raw, String packageId) {
  final uuid = RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$');
  bool id(Object? v) =>
      v is String &&
      uuid.hasMatch(v) &&
      v != '00000000-0000-0000-0000-000000000000';
  if (raw is! Map || raw['result'] is! Map) {
    throw StateError('請書の保存結果を確認できません。');
  }
  final result = raw['result'] as Map;
  final terminal = result['status'] == 'recipient_stored';
  final envelopeKeys = terminal
      ? const {'result'}
      : const {'result', 'reply_processing', 'retry_automatically'};
  final resultKeys = terminal
      ? const {'package_id', 'status', 'original_receipt_id'}
      : const {'package_id', 'status', 'job_id'};
  if (raw.length != envelopeKeys.length ||
      !raw.keys.every(envelopeKeys.contains) ||
      result.length != resultKeys.length ||
      !result.keys.every(resultKeys.contains) ||
      result['package_id'] != packageId ||
      !id(packageId) ||
      (terminal
          ? !id(result['original_receipt_id'])
          : result['status'] != 'approved_reply_queued' ||
                !id(result['job_id']) ||
                !const {
                  'pending',
                  'result_unknown',
                }.contains(raw['reply_processing']) ||
                raw['retry_automatically'] != false)) {
    throw StateError('請書の保存結果を確認できません。');
  }
  return Map<String, dynamic>.from(jsonDecode(jsonEncode(raw)) as Map);
}

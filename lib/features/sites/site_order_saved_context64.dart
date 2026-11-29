import 'dart:convert';

class SiteOrderSavedContext64 {
  SiteOrderSavedContext64._(this._value);
  final Map<String, dynamic> _value;
  String get orderId => _value['order_id'] as String;
  String get siteId => _value['site_id'] as String;
  String get tradeId => _value['trade_company_id'] as String;
  String get documentId => _value['document_id'] as String;
  String get operationId => _value['operation_id'] as String;
  String get companyId => _value['company_id'] as String;
  int get revision => _value['expected_revision'] as int;
  bool get shared => _value['sharing_state'] == 'recipient_stored';
  bool get canEdit => _value['can_edit'] as bool;
  bool get canDelete => _value['can_delete'] as bool;
  Map<String, dynamic> get body =>
      Map<String, dynamic>.from(jsonDecode(jsonEncode(_value['body'])) as Map);

  factory SiteOrderSavedContext64.decode(
    Object? raw, {
    required String companyId,
    String? orderId,
  }) {
    const keys = {
      'contract_version',
      'order_id',
      'company_id',
      'expected_revision',
      'document_id',
      'operation_id',
      'original_receipt_id',
      'sharing_state',
      'predecessor_order_id',
      'deleted_for_issuer',
      'body',
      'can_edit',
      'can_delete',
      'requires_fresh_consent',
      'site_id',
      'trade_company_id',
    };
    final id = RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$');
    bool uuid(Object? v) => v is String && id.hasMatch(v);
    if (raw is! Map ||
        raw.length != keys.length ||
        !raw.keys.every(keys.contains) ||
        raw['contract_version'] != 1 ||
        raw['contract_version'] is! int ||
        raw['company_id'] != companyId ||
        (orderId != null && raw['order_id'] != orderId) ||
        !const [
          'order_id',
          'company_id',
          'document_id',
          'operation_id',
          'original_receipt_id',
          'site_id',
          'trade_company_id',
        ].every((k) => uuid(raw[k])) ||
        raw['original_receipt_id'] != raw['order_id'] ||
        (raw['predecessor_order_id'] != null &&
            !uuid(raw['predecessor_order_id'])) ||
        raw['expected_revision'] is! int ||
        (raw['expected_revision'] as int) < 1 ||
        !const {
          'not_observed',
          'recipient_stored',
        }.contains(raw['sharing_state']) ||
        !const [
          'deleted_for_issuer',
          'can_edit',
          'can_delete',
        ].every((k) => raw[k] is bool) ||
        raw['requires_fresh_consent'] != true ||
        (raw['deleted_for_issuer'] == true &&
            (raw['can_edit'] == true || raw['can_delete'] == true))) {
      throw StateError('保存した注文書の変更状態を確認できません。');
    }
    final body = raw['body'];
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
        body['version'] != 1 ||
        body['kind'] != 'order' ||
        body['transaction_id'] != raw['document_id'] ||
        body['issuer_company_id'] != companyId ||
        !uuid(body['counterparty_company_id']) ||
        body['counterparty_company_id'] == companyId ||
        body['issuer'] is! Map ||
        body['counterparty'] is! Map ||
        body['contract_terms'] is! Map ||
        body['form_fields'] is! Map ||
        (body['form_fields'] as Map)['rows'] is! List ||
        ((body['form_fields'] as Map)['rows'] as List).length != 9 ||
        !((body['form_fields'] as Map)['rows'] as List).every(
          (r) => r is Map,
        ) ||
        body['total_amount_yen'] is! int ||
        body['tax_amount_yen'] is! int) {
      throw StateError('保存した注文書の内容を確認できません。');
    }
    return SiteOrderSavedContext64._(
      Map<String, dynamic>.from(jsonDecode(jsonEncode(raw)) as Map),
    );
  }
}

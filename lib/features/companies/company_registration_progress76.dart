/// Company-invitation facts only. Never accepts invitation secrets or personal/financial data.
class CompanyRegistrationProgress76 {
  const CompanyRegistrationProgress76({
    required this.id,
    required this.tradeCompanyId,
    required this.companyName,
    required this.path,
    required this.relationshipRole,
    required this.state,
    required this.issued,
    required this.received,
    required this.linked,
    required this.initialSetupComplete,
    required this.initialSetupReason,
    this.expiresAt,
    this.deadlineState = 'unknown',
    this.preparedCodeAvailable = false,
    this.preparedCodeState,
  });
  final String id, tradeCompanyId, companyName, path, relationshipRole, state;
  final bool issued, received, linked;
  final bool? initialSetupComplete;
  final String initialSetupReason;
  final DateTime? expiresAt;
  final String deadlineState;
  final bool preparedCodeAvailable;
  final String? preparedCodeState;
  bool get isComplete =>
      issued && received && linked && initialSetupComplete == true;
  bool get needsReview => state == 'needs_review';
  static bool isUuid(Object? value) =>
      value is String &&
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      ).hasMatch(value);
  factory CompanyRegistrationProgress76.fromJson(Object? raw) {
    Never invalid() =>
        throw const FormatException('Invalid company invitation progress.');
    if (raw is! Map ||
        raw.keys.any(
          (k) => !{
            'id',
            'trade_company_id',
            'company_name',
            'path',
            'relationship_role',
            'state',
            'issued',
            'received',
            'linked',
            'initial_setup',
            'expires_at',
            'deadline_state',
            'prepared_code_available132',
            'prepared_code_state132',
          }.contains(k),
        ) ||
        !isUuid(raw['id']) ||
        !isUuid(raw['trade_company_id']) ||
        raw['company_name'] is! String ||
        (raw['company_name'] as String).trim().isEmpty ||
        !{'prepared', 'ordinary'}.contains(raw['path']) ||
        !{
          'customer',
          'subcontractor',
          'both',
        }.contains(raw['relationship_role']) ||
        !{
          'reserved',
          'prepared',
          'test_offered',
          'testing',
          'awaiting_owner',
          'claimed',
          'cancelled',
          'pending',
          'expired',
          'accepted',
          'disconnected',
          'needs_review',
        }.contains(raw['state']) ||
        raw['issued'] is! bool ||
        raw['received'] is! bool ||
        raw['linked'] is! bool) {
      invalid();
    }
    if ((raw['prepared_code_available132'] != null &&
            raw['prepared_code_available132'] is! bool) ||
        (raw['prepared_code_state132'] != null &&
            !const {
              'pending_registration',
              'pending_approval',
              'approved',
              'rejected',
              'expired',
            }.contains(raw['prepared_code_state132']))) {
      invalid();
    }
    final expiry = raw['expires_at'];
    if (expiry != null &&
        (expiry is! String || DateTime.tryParse(expiry) == null)) {
      invalid();
    }
    final deadline = raw['deadline_state'] ?? 'unknown';
    if (!{'known', 'used', 'unissued', 'unknown'}.contains(deadline) ||
        (deadline == 'known' && expiry == null)) {
      invalid();
    }
    final setup = raw['initial_setup'];
    if (setup is! Map ||
        !setup.containsKey('complete') ||
        setup.keys.any((k) => !{'complete', 'reason'}.contains(k)) ||
        (setup['complete'] != null && setup['complete'] is! bool) ||
        setup['reason'] is! String ||
        !{
          '',
          'recipient_not_received',
          'recipient_unavailable',
          'guide_unavailable',
          'guide_incomplete',
          'binding_changed',
        }.contains(setup['reason'])) {
      invalid();
    }
    final issued = raw['issued'] as bool,
        received = raw['received'] as bool,
        linked = raw['linked'] as bool;
    if ((!issued && received) ||
        (setup['complete'] == true && (!received || !linked)) ||
        (setup['complete'] == true && setup['reason'] != '') ||
        (setup['complete'] != true && setup['reason'] == '') ||
        (raw['state'] == 'awaiting_owner' && received)) {
      invalid();
    }
    return CompanyRegistrationProgress76(
      id: raw['id'] as String,
      tradeCompanyId: raw['trade_company_id'] as String,
      companyName: raw['company_name'] as String,
      path: raw['path'] as String,
      relationshipRole: raw['relationship_role'] as String,
      state: raw['state'] as String,
      issued: issued,
      received: received,
      linked: linked,
      initialSetupComplete: setup['complete'] as bool?,
      initialSetupReason: setup['reason'] as String,
      expiresAt: expiry == null ? null : DateTime.parse(expiry as String),
      deadlineState: deadline as String,
      preparedCodeAvailable: raw['prepared_code_available132'] == true,
      preparedCodeState: raw['prepared_code_state132'] as String?,
    );
  }
}

class CompanyRegistrationWorkspace76 {
  CompanyRegistrationWorkspace76._(
    this.companyId,
    this.actorId,
    this.rows,
    this.truncated,
  );
  final String companyId, actorId;
  final List<CompanyRegistrationProgress76> rows;
  final bool truncated;
  factory CompanyRegistrationWorkspace76.fromJson(
    Object? raw, {
    required String expectedCompany,
    required String expectedActor,
  }) {
    if (raw is! Map ||
        raw.keys.any(
          (k) => !{
            'contract_version',
            'company_id',
            'actor_id',
            'items',
            'truncated',
          }.contains(k),
        ) ||
        raw['contract_version'] != 1 ||
        raw['company_id'] != expectedCompany ||
        raw['actor_id'] != expectedActor ||
        !CompanyRegistrationProgress76.isUuid(expectedCompany) ||
        !CompanyRegistrationProgress76.isUuid(expectedActor) ||
        raw['items'] is! List ||
        raw['truncated'] is! bool) {
      throw const FormatException('Company invitation receipt changed.');
    }
    final rows = (raw['items'] as List)
        .map(CompanyRegistrationProgress76.fromJson)
        .toList(growable: false);
    if (rows.map((r) => r.id).toSet().length != rows.length ||
        rows.map((r) => r.tradeCompanyId).toSet().length != rows.length) {
      throw const FormatException('Duplicate company invitation progress.');
    }
    return CompanyRegistrationWorkspace76._(
      expectedCompany,
      expectedActor,
      List.unmodifiable(rows),
      raw['truncated'] as bool,
    );
  }
}

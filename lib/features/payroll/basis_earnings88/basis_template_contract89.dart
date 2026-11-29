import 'company_basis_contract88.dart';

class TemplatePolicy89 {
  TemplatePolicy89.fromJson(Object? raw) {
    final m = basisMap88(raw, {
      'configured',
      'starts_on',
      'revision',
      'enabled',
      'catalog_ids',
      'excluded_worker_ids',
    });
    configured = basisBool88(m['configured']);
    startsOn = m['starts_on'] == null ? null : basisMonth88(m['starts_on']);
    revision = basisCount88(m['revision']);
    enabled = basisBool88(m['enabled']);
    catalogIds = _ids89(m['catalog_ids']);
    excludedWorkerIds = _ids89(m['excluded_worker_ids']);
    if (configured
        ? startsOn == null || revision < 1
        : startsOn != null ||
              revision != 0 ||
              enabled ||
              catalogIds.isNotEmpty ||
              excludedWorkerIds.isNotEmpty) {
      basisWireError88();
    }
  }
  late final bool configured, enabled;
  late final String? startsOn;
  late final int revision;
  late final List<String> catalogIds, excludedWorkerIds;
}

class TemplateCatalog89 {
  TemplateCatalog89.fromJson(Object? raw) {
    final m = basisMap88(raw, {'id', 'name', 'unit', 'active'});
    id = basisUuid88(m['id']);
    name = basisText88(m['name']);
    unit = _unit89(m['unit']);
    active = basisBool88(m['active']);
  }
  late final String id, name, unit;
  late final bool active;
}

class TemplateWorker89 {
  TemplateWorker89.fromJson(Object? raw) {
    final m = basisMap88(raw, {
      'id',
      'name',
      'eligible',
      'exclusion_reason',
      'pay_type',
      'excluded_by_policy',
      'required_count',
      'existing_count',
      'missing_count',
    });
    id = basisUuid88(m['id']);
    name = basisText88(m['name']);
    eligible = basisBool88(m['eligible']);
    exclusionReason = _reason89(m['exclusion_reason'], eligible);
    if (m['pay_type'] != null &&
        !{'daily', 'hourly', 'monthly'}.contains(m['pay_type'])) {
      basisWireError88();
    }
    payType = m['pay_type'] as String?;
    excludedByPolicy = basisBool88(m['excluded_by_policy']);
    requiredCount = basisCount88(m['required_count']);
    existingCount = basisCount88(m['existing_count']);
    missingCount = basisCount88(m['missing_count']);
    if (eligible && excludedByPolicy) basisWireError88();
  }
  late final String id, name;
  late final String? exclusionReason, payType;
  late final bool eligible, excludedByPolicy;
  late final int requiredCount, existingCount, missingCount;
}

class TemplateWorkspace89 {
  TemplateWorkspace89.fromJson(
    Object? raw, {
    required String companyId,
    required String actorId,
    required String sessionId,
    required String month,
  }) {
    final m = basisMap88(raw, {
      'contract_version',
      'company_id',
      'company_name',
      'actor_id',
      'session_id',
      'month',
      'source_token',
      'can_edit',
      'policy',
      'catalog',
      'workers',
    });
    _identity89(m, companyId, actorId, sessionId);
    this.companyId = companyId;
    this.actorId = actorId;
    this.sessionId = sessionId;
    this.month = basisMonth88(m['month']);
    if (this.month != basisMonth88(month)) basisWireError88();
    companyName = basisText88(m['company_name']);
    sourceToken = _token89(m['source_token']);
    canEdit = basisBool88(m['can_edit']);
    policy = TemplatePolicy89.fromJson(m['policy']);
    catalog = List.unmodifiable(
      _list89(m['catalog']).map(TemplateCatalog89.fromJson),
    );
    workers = List.unmodifiable(
      _list89(m['workers']).map(TemplateWorker89.fromJson),
    );
    if (catalog.map((v) => v.id).toSet().length != catalog.length ||
        workers.map((v) => v.id).toSet().length != workers.length ||
        (policy.startsOn != null &&
            policy.startsOn!.compareTo(this.month) > 0)) {
      basisWireError88();
    }
  }
  late final String companyId,
      companyName,
      actorId,
      sessionId,
      month,
      sourceToken;
  late final bool canEdit;
  late final TemplatePolicy89 policy;
  late final List<TemplateCatalog89> catalog;
  late final List<TemplateWorker89> workers;
}

class TemplateMissingItem89 {
  TemplateMissingItem89.fromJson(Object? raw) {
    final m = basisMap88(raw, {'catalog_id', 'name', 'unit'});
    catalogId = basisUuid88(m['catalog_id']);
    name = basisText88(m['name']);
    unit = _unit89(m['unit']);
  }
  late final String catalogId, name, unit;
}

class TemplatePreviewRow89 {
  TemplatePreviewRow89.fromJson(Object? raw) {
    final m = basisMap88(raw, {
      'month',
      'worker_id',
      'worker_name',
      'eligible',
      'exclusion_reason',
      'existing_count',
      'missing_count',
      'missing_items',
      'blocked_reasons',
    });
    month = basisMonth88(m['month']);
    workerId = basisUuid88(m['worker_id']);
    workerName = basisText88(m['worker_name']);
    eligible = basisBool88(m['eligible']);
    exclusionReason = _reason89(m['exclusion_reason'], eligible);
    existingCount = basisCount88(m['existing_count']);
    missingCount = basisCount88(m['missing_count']);
    missingItems = List.unmodifiable(
      _list89(m['missing_items']).map(TemplateMissingItem89.fromJson),
    );
    blockedReasons = _texts89(m['blocked_reasons']);
    if (missingItems.length != missingCount ||
        missingItems.map((i) => i.catalogId).toSet().length !=
            missingItems.length) {
      basisWireError88();
    }
  }
  late final String month, workerId, workerName;
  late final bool eligible;
  late final String? exclusionReason;
  late final int existingCount, missingCount;
  late final List<TemplateMissingItem89> missingItems;
  late final List<String> blockedReasons;
}

class TemplatePreview89 {
  TemplatePreview89.fromJson(
    Object? raw, {
    required String companyId,
    required String actorId,
    required String sessionId,
    required List<String> expectedMonths,
    required List<String> expectedWorkerIds,
  }) {
    final m = basisMap88(raw, {
      'contract_version',
      'company_id',
      'company_name',
      'actor_id',
      'session_id',
      'months',
      'worker_ids',
      'source_token',
      'can_apply',
      'rows',
      'summary',
      'blocking_reasons',
      'will_create_payroll',
      'will_change_existing_amounts',
      'writes_performed',
    });
    _identity89(m, companyId, actorId, sessionId);
    this.companyId = companyId;
    this.actorId = actorId;
    this.sessionId = sessionId;
    companyName = basisText88(m['company_name']);
    sourceToken = _token89(m['source_token']);
    months = _months89(m['months']);
    workerIds = _ids89(m['worker_ids']);
    _sameSet89(months, expectedMonths);
    _sameSet89(workerIds, expectedWorkerIds);
    if (months.isEmpty || workerIds.isEmpty) basisWireError88();
    serverCanApply = basisBool88(m['can_apply']);
    willCreatePayroll = basisBool88(m['will_create_payroll']);
    willChangeExistingAmounts = basisBool88(m['will_change_existing_amounts']);
    writesPerformed = basisBool88(m['writes_performed']);
    rows = List.unmodifiable(
      _list89(m['rows']).map(TemplatePreviewRow89.fromJson),
    );
    if (rows.any(
          (r) => !months.contains(r.month) || !workerIds.contains(r.workerId),
        ) ||
        rows.map((r) => '${r.month}/${r.workerId}').toSet().length !=
            rows.length ||
        rows.length != months.length * workerIds.length) {
      basisWireError88();
    }
    final s = basisMap88(m['summary'], {
      'eligible_workers',
      'excluded_workers',
      'missing_origins',
      'missing_origin_months',
      'protected_months',
    });
    summary = Map.unmodifiable(s.map((k, v) => MapEntry(k, basisCount88(v))));
    blockingReasons = _texts89(m['blocking_reasons']);
    final eligible = rows
        .where((r) => r.eligible)
        .map((r) => r.workerId)
        .toSet();
    final origins = {
      for (final r in rows.where((r) => r.eligible))
        for (final i in r.missingItems) '${r.workerId}/${i.catalogId}',
    };
    if (summary['eligible_workers'] != eligible.length ||
        summary['excluded_workers'] != workerIds.length - eligible.length ||
        summary['missing_origins'] != origins.length ||
        summary['missing_origin_months'] !=
            rows
                .where((r) => r.eligible)
                .fold<int>(0, (n, r) => n + r.missingCount)) {
      basisWireError88();
    }
  }
  late final String companyId, companyName, actorId, sessionId, sourceToken;
  late final bool serverCanApply,
      willCreatePayroll,
      willChangeExistingAmounts,
      writesPerformed;
  late final List<String> months, workerIds, blockingReasons;
  late final List<TemplatePreviewRow89> rows;
  late final Map<String, int> summary;
  bool get canApply =>
      serverCanApply &&
      blockingReasons.isEmpty &&
      rows.every((r) => r.blockedReasons.isEmpty) &&
      !willCreatePayroll &&
      !willChangeExistingAmounts &&
      !writesPerformed;
}

class TemplateSaveReceipt89 {
  TemplateSaveReceipt89.fromJson(
    Object? raw, {
    required TemplateWorkspace89 before,
    required String operationId,
  }) {
    final m = basisMap88(raw, {
      'contract_version',
      'company_id',
      'actor_id',
      'session_id',
      'month',
      'operation_id',
      'workspace',
      'existing_workers_changed',
      'payroll_created',
    });
    _identity89(m, before.companyId, before.actorId, before.sessionId);
    if (basisMonth88(m['month']) != before.month ||
        basisUuid88(m['operation_id']) != basisUuid88(operationId)) {
      basisWireError88();
    }
    existingWorkersChanged = basisCount88(m['existing_workers_changed']);
    payrollCreated = basisCount88(m['payroll_created']);
    if (existingWorkersChanged != 0 || payrollCreated != 0) basisWireError88();
    this.operationId = operationId;
    workspace = TemplateWorkspace89.fromJson(
      m['workspace'],
      companyId: before.companyId,
      actorId: before.actorId,
      sessionId: before.sessionId,
      month: before.month,
    );
  }
  late final String operationId;
  late final int existingWorkersChanged, payrollCreated;
  late final TemplateWorkspace89 workspace;
  String get companyId => workspace.companyId;
  String get actorId => workspace.actorId;
  String get sessionId => workspace.sessionId;
  String get sourceToken => workspace.sourceToken;
  String get month => workspace.month;
}

class TemplateApplyReceipt89 {
  TemplateApplyReceipt89.fromJson(
    Object? raw, {
    required TemplatePreview89 before,
    required String operationId,
  }) {
    final m = basisMap88(raw, {
      'contract_version',
      'company_id',
      'actor_id',
      'session_id',
      'months',
      'worker_ids',
      'operation_id',
      'applied',
      'source_token',
      'created_origins',
      'added_item_rows',
      'conditions_updated',
      'existing_amounts_changed',
      'payroll_created',
      'attendance_created',
      'recalculated',
      'protected_months',
      'postcheck',
    });
    _identity89(m, before.companyId, before.actorId, before.sessionId);
    if (!before.canApply ||
        basisUuid88(m['operation_id']) != basisUuid88(operationId) ||
        m['applied'] != true) {
      basisWireError88();
    }
    companyId = before.companyId;
    actorId = before.actorId;
    sessionId = before.sessionId;
    this.operationId = operationId;
    sourceToken = _token89(m['source_token']);
    months = _months89(m['months']);
    workerIds = _ids89(m['worker_ids']);
    _sameSet89(months, before.months);
    _sameSet89(workerIds, before.workerIds);
    createdOrigins = basisCount88(m['created_origins']);
    addedItemRows = basisCount88(m['added_item_rows']);
    conditionsUpdated = basisCount88(m['conditions_updated']);
    protectedMonths = basisCount88(m['protected_months']);
    existingAmountsChanged = basisCount88(m['existing_amounts_changed']);
    payrollCreated = basisCount88(m['payroll_created']);
    attendanceCreated = basisCount88(m['attendance_created']);
    recalculated = basisCount88(m['recalculated']);
    final p = basisMap88(m['postcheck'], {
      'unchanged',
      'checked_statement_count',
    });
    unchanged = basisBool88(p['unchanged']);
    checkedStatementCount = basisCount88(p['checked_statement_count']);
    if (!unchanged ||
        existingAmountsChanged != 0 ||
        payrollCreated != 0 ||
        attendanceCreated != 0 ||
        recalculated != 0 ||
        createdOrigins > before.summary['missing_origins']! ||
        createdOrigins > addedItemRows) {
      basisWireError88();
    }
  }
  late final String companyId, actorId, sessionId, operationId, sourceToken;
  late final List<String> months, workerIds;
  late final int createdOrigins,
      addedItemRows,
      conditionsUpdated,
      existingAmountsChanged,
      payrollCreated,
      attendanceCreated,
      recalculated,
      protectedMonths,
      checkedStatementCount;
  late final bool unchanged;
  bool get applied => true;
}

void _identity89(Map<String, dynamic> m, String cid, String uid, String sid) {
  if (m['contract_version'] != 1 ||
      basisUuid88(m['company_id']) != basisUuid88(cid) ||
      basisUuid88(m['actor_id']) != basisUuid88(uid) ||
      basisUuid88(m['session_id']) != basisUuid88(sid)) {
    basisWireError88();
  }
}

List<dynamic> _list89(Object? raw) {
  if (raw is! List || raw.length > 10000) basisWireError88();
  return raw;
}

List<String> _ids89(Object? raw) {
  final ids = _list89(raw).map(basisUuid88).toList();
  if (ids.toSet().length != ids.length) basisWireError88();
  return List.unmodifiable(ids);
}

List<String> _months89(Object? raw) {
  final values = _list89(raw).map(basisMonth88).toList();
  if (values.toSet().length != values.length) basisWireError88();
  return List.unmodifiable(values);
}

List<String> _texts89(Object? raw) =>
    List.unmodifiable(_list89(raw).map((v) => basisText88(v, max: 240)));
void _sameSet89(List<String> a, List<String> b) {
  if (a.length != b.length ||
      a.toSet().length != a.length ||
      b.toSet().length != b.length ||
      a.toSet().difference(b.toSet()).isNotEmpty) {
    basisWireError88();
  }
}

String _unit89(Object? raw) {
  if (!{'hour', 'day', 'month'}.contains(raw)) basisWireError88();
  return raw as String;
}

String _token89(Object? raw) {
  final t = basisText88(raw);
  if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(t)) basisWireError88();
  return t;
}

String? _reason89(Object? value, bool eligible) {
  if (eligible) {
    if (value != null) basisWireError88();
    return null;
  }
  return basisText88(value, max: 240);
}

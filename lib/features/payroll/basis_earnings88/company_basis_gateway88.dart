import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';
import '../common_allowance_entry_access.dart';
import 'company_basis_contract88.dart';
import 'worker_basis_contract88.dart';
import 'basis_adoption_contract88.dart';
import 'basis_template_contract89.dart';
import 'basis_template_gateway89.dart';

abstract interface class BasisCompanyGateway88 {
  String get companyId;
  bool currentFor(BasisCompanyWorkspace88 value);
  Future<BasisCompanyWorkspace88> load(String month);
  Future<BasisCompanySaveReceipt88> save(
    BasisCompanyWorkspace88 current,
    Map<String, dynamic> operation,
  );
}

abstract interface class BasisWorkerGateway88 {
  String get companyId;
  bool currentForWorker(BasisWorkerWorkspace88 value);
  Future<BasisWorkerWorkspace88> loadWorker(String workerId, String month);
  Future<BasisWorkerSaveReceipt88> saveWorker(
    BasisWorkerWorkspace88 current,
    List<Map<String, dynamic>> items,
  );
}

abstract interface class BasisAdoptionGateway88 {
  bool currentForAdoption(BasisAdoptionPreview88 value);
  Future<BasisAdoptionPreview88> previewAdoption(
    List<String> months,
    List<BasisAdoptionOrigin88> origins,
  );
  Future<void> adopt(BasisAdoptionPreview88 preview);
}

class BasisPermittedEmployee88 {
  const BasisPermittedEmployee88(this.id, this.name);
  final String id, name;
}

class BasisPeopleWorkspace88 {
  const BasisPeopleWorkspace88(this.companyId, this.month, this.people);
  final String companyId, month;
  final List<BasisPermittedEmployee88> people;
}

abstract interface class BasisPeopleGateway88 implements BasisWorkerGateway88 {
  Future<BasisPeopleWorkspace88> loadPeople(String month);
  bool currentForPeople(BasisPeopleWorkspace88 value);
}

class SupabaseBasisCompanyGateway88
    implements
        BasisCompanyGateway88,
        BasisWorkerGateway88,
        BasisAdoptionGateway88,
        BasisPeopleGateway88,
        BasisTemplateGateway89 {
  SupabaseBasisCompanyGateway88(this.client, this.entry);
  final SupabaseClient client;
  final CommonAllowanceEntryAccess entry;
  final Expando<_BasisRequestIdentity88> _bindings = Expando();
  @override
  String get companyId => entry.companyId;
  _BasisRequestIdentity88 _identity() {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || !entry.isOpen) {
      throw StateError('Reopen the payroll page');
    }
    final parts = session.accessToken.split('.');
    if (parts.length != 3) basisWireError88();
    final raw = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (raw is! Map || raw['sub'] != session.user.id) basisWireError88();
    return _BasisRequestIdentity88(
      companyId,
      session.user.id,
      basisUuid88(raw['session_id']),
      session.accessToken,
      entry.access,
    );
  }

  bool _same(_BasisRequestIdentity88 before) {
    try {
      return before == _identity();
    } catch (_) {
      return false;
    }
  }

  @override
  bool currentForTemplate(TemplateWorkspace89 value) {
    final bound = _bindings[value];
    return bound != null &&
        _same(bound) &&
        value.companyId == bound.company &&
        value.actorId == bound.actor &&
        value.sessionId == bound.sid;
  }

  @override
  bool currentForTemplatePreview(TemplatePreview89 value) {
    final bound = _bindings[value];
    return bound != null &&
        _same(bound) &&
        value.companyId == bound.company &&
        value.actorId == bound.actor &&
        value.sessionId == bound.sid;
  }

  @override
  Future<TemplateWorkspace89> loadTemplate(String month) async {
    basisMonth88(month);
    final i = _identity();
    final raw = await _call('payroll_basis_template_workspace89', {
      'p_company_id': i.company,
      'p_month': month,
      'p_access': i.proof,
    }, i);
    final value = TemplateWorkspace89.fromJson(
      raw,
      companyId: i.company,
      actorId: i.actor,
      sessionId: i.sid,
      month: month,
    );
    _bindings[value] = i;
    return value;
  }

  @override
  Future<TemplateSaveReceipt89> saveTemplate(
    TemplateWorkspace89 current, {
    required bool enabled,
    required List<String> catalogIds,
    required List<String> excludedWorkerIds,
  }) async {
    if (!current.canEdit || !currentForTemplate(current)) {
      throw StateError('Reopen the payroll page');
    }
    for (final id in [...catalogIds, ...excludedWorkerIds]) {
      basisUuid88(id);
    }
    if (catalogIds.toSet().length != catalogIds.length ||
        excludedWorkerIds.toSet().length != excludedWorkerIds.length) {
      throw ArgumentError('Duplicate selections');
    }
    final i = _bindings[current]!, op = _operationId();
    final raw = await _call('save_payroll_basis_template89', {
      'p_company_id': i.company,
      'p_month': current.month,
      'p_expected_source': current.sourceToken,
      'p_value': {
        'enabled': enabled,
        'catalog_ids': catalogIds,
        'excluded_worker_ids': excludedWorkerIds,
      },
      'p_operation_id': op,
      'p_access': i.proof,
    }, i);
    final receipt = TemplateSaveReceipt89.fromJson(
      raw,
      before: current,
      operationId: op,
    );
    final policy = receipt.workspace.policy;
    if (policy.enabled != enabled || policy.catalogIds.length != catalogIds.length || !policy.catalogIds.toSet().containsAll(catalogIds) || policy.excludedWorkerIds.length != excludedWorkerIds.length || !policy.excludedWorkerIds.toSet().containsAll(excludedWorkerIds)) {
      basisWireError88();
    }
    _bindings[receipt.workspace] = i;
    return receipt;
  }

  @override
  Future<TemplatePreview89> previewTemplate(
    List<String> months,
    List<String> workerIds,
  ) async {
    if (months.isEmpty ||
        workerIds.isEmpty ||
        months.toSet().length != months.length ||
        workerIds.toSet().length != workerIds.length) {
      throw ArgumentError('Select unique months and employees');
    }
    for (final m in months) {
      basisMonth88(m);
    }
    for (final w in workerIds) {
      basisUuid88(w);
    }
    final i = _identity();
    final raw = await _call('preview_payroll_basis_template89', {
      'p_company_id': i.company,
      'p_months': months,
      'p_worker_ids': workerIds,
      'p_access': i.proof,
    }, i);
    final value = TemplatePreview89.fromJson(
      raw,
      companyId: i.company,
      actorId: i.actor,
      sessionId: i.sid,
      expectedMonths: months,
      expectedWorkerIds: workerIds,
    );
    _bindings[value] = i;
    return value;
  }

  @override
  Future<TemplateApplyReceipt89> applyTemplate(
    TemplatePreview89 preview,
  ) async {
    if (!preview.canApply || !currentForTemplatePreview(preview)) {
      throw StateError('Reopen the payroll page');
    }
    final i = _bindings[preview]!, op = _operationId();
    final raw = await _call('apply_payroll_basis_template89', {
      'p_company_id': i.company,
      'p_months': preview.months,
      'p_worker_ids': preview.workerIds,
      'p_expected_source': preview.sourceToken,
      'p_operation_id': op,
      'p_access': i.proof,
    }, i);
    return TemplateApplyReceipt89.fromJson(
      raw,
      before: preview,
      operationId: op,
    );
  }

  @override
  bool currentFor(BasisCompanyWorkspace88 value) {
    final bound = _bindings[value];
    return bound != null &&
        _same(bound) &&
        value.companyId == bound.company &&
        value.actorId == bound.actor &&
        value.sessionId == bound.sid;
  }

  Future<dynamic> _call(
    String name,
    Map<String, dynamic> params,
    _BasisRequestIdentity88 identity,
  ) async {
    if (!_same(identity)) throw StateError('Reopen the payroll page');
    final raw = await client
        .rpc(name, params: params)
        .setHeader('Authorization', 'Bearer ${identity.jwt}')
        .timeout(const Duration(seconds: 25));
    if (!_same(identity)) throw StateError('Reopen the payroll page');
    return raw;
  }

  @override
  Future<BasisCompanyWorkspace88> load(String month) async {
    basisMonth88(month);
    final i = _identity();
    final raw = await _call('payroll_basis_catalog_workspace88', {
      'p_company_id': i.company,
      'p_month': month,
      'p_access': i.proof,
    }, i);
    final value = BasisCompanyWorkspace88.fromJson(
      raw,
      companyId: i.company,
      actorId: i.actor,
      sessionId: i.sid,
      month: month,
    );
    _bindings[value] = i;
    return value;
  }

  @override
  Future<BasisCompanySaveReceipt88> save(
    BasisCompanyWorkspace88 current,
    Map<String, dynamic> operation,
  ) async {
    if (!current.canEdit || !currentFor(current)) {
      throw StateError('Reopen the payroll page');
    }
    final i = _bindings[current]!, id = _operationId();
    final raw = await _call('save_payroll_basis_catalog88', {
      'p_company_id': i.company,
      'p_month': current.month,
      'p_expected_source': current.sourceToken,
      'p_payload': operation,
      'p_operation_id': id,
      'p_access': i.proof,
    }, i);
    final receipt = BasisCompanySaveReceipt88.fromJson(
      raw,
      before: current,
      operationId: id,
    );
    _bindings[receipt.workspace] = i;
    return receipt;
  }

  @override
  bool currentForWorker(BasisWorkerWorkspace88 value) {
    final bound = _bindings[value];
    return bound != null &&
        _same(bound) &&
        value.companyId == bound.company &&
        value.actorId == bound.actor &&
        value.sessionId == bound.sid;
  }

  @override
  Future<BasisWorkerWorkspace88> loadWorker(
    String workerId,
    String month,
  ) async {
    basisUuid88(workerId);
    basisMonth88(month);
    final i = _identity();
    final raw = await _call('payroll_basis_worker_workspace88', {
      'p_company_id': i.company,
      'p_worker_id': workerId,
      'p_month': month,
      'p_access': i.proof,
    }, i);
    final v = BasisWorkerWorkspace88.fromJson(
      raw,
      companyId: i.company,
      workerId: workerId,
      actorId: i.actor,
      sessionId: i.sid,
      month: month,
    );
    _bindings[v] = i;
    return v;
  }

  @override
  Future<BasisWorkerSaveReceipt88> saveWorker(
    BasisWorkerWorkspace88 current,
    List<Map<String, dynamic>> items,
  ) async {
    if (!current.canEdit || !currentForWorker(current)) {
      throw StateError('Reopen the payroll page');
    }
    final i = _bindings[current]!, op = _operationId();
    final raw = await _call('save_payroll_basis_worker88', {
      'p_company_id': i.company,
      'p_worker_id': current.workerId,
      'p_month': current.month,
      'p_expected_version': current.version,
      'p_expected_source': current.sourceToken,
      'p_items': items,
      'p_operation_id': op,
      'p_access': i.proof,
    }, i);
    final receipt = BasisWorkerSaveReceipt88.fromJson(
      raw,
      before: current,
      operationId: op,
    );
    _bindings[receipt.workspace] = i;
    return receipt;
  }

  @override
  bool currentForAdoption(BasisAdoptionPreview88 value) {
    final bound = _bindings[value];
    return bound != null &&
        _same(bound) &&
        value.companyId == bound.company &&
        value.actorId == bound.actor &&
        value.sessionId == bound.sid;
  }

  @override
  Future<BasisAdoptionPreview88> previewAdoption(
    List<String> months,
    List<BasisAdoptionOrigin88> origins,
  ) async {
    if (months.isEmpty || origins.isEmpty) {
      throw ArgumentError('Select months and existing items');
    }
    for (final m in months) {
      basisMonth88(m);
    }
    final i = _identity();
    final raw = await _call('preview_payroll_basis_adoption88', {
      'p_company_id': i.company,
      'p_months': months,
      'p_origins': origins.map((o) => o.toJson()).toList(),
      'p_access': i.proof,
    }, i);
    final value = BasisAdoptionPreview88.fromJson(
      raw,
      companyId: i.company,
      actorId: i.actor,
      sessionId: i.sid,
      expectedMonths: months,
      expectedOrigins: origins,
    );
    _bindings[value] = i;
    return value;
  }

  @override
  Future<void> adopt(BasisAdoptionPreview88 preview) async {
    if (!preview.canAdopt || !currentForAdoption(preview)) {
      throw StateError('Review the current calculation');
    }
    final i = _bindings[preview]!, op = _operationId();
    final raw = await _call('adopt_payroll_basis_items88', {
      'p_company_id': i.company,
      'p_expected_source': preview.sourceToken,
      'p_months': preview.months,
      'p_origins': preview.origins.map((o) => o.toJson()).toList(),
      'p_operation_id': op,
      'p_access': i.proof,
    }, i);
    BasisAdoptionApplied88.fromJson(raw, preview: preview, operationId: op);
  }

  @override
  bool currentForPeople(BasisPeopleWorkspace88 value) {
    final bound = _bindings[value];
    return bound != null && _same(bound) && value.companyId == bound.company;
  }

  @override
  Future<BasisPeopleWorkspace88> loadPeople(String month) async {
    basisMonth88(month);
    final i = _identity();
    // Reuse the current authorised individual-payroll list; never enumerate raw
    // workers or merge names across companies. This old RPC has no month input.
    final raw = await _call('individual_payroll_settings_workspace', {}, i);
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['company_id'] != i.company ||
        raw['permissions'] is! Map ||
        raw['permissions']['view'] != true ||
        raw['workers'] is! List) {
      basisWireError88();
    }
    final people = <BasisPermittedEmployee88>[];
    final seen = <String>{};
    for (final row in raw['workers'] as List) {
      if (row is! Map) basisWireError88();
      final id = basisUuid88(row['id']);
      final name = basisText88(row['name']);
      if (!seen.add(id)) basisWireError88();
      people.add(BasisPermittedEmployee88(id, name));
    }
    final v = BasisPeopleWorkspace88(
      i.company,
      month,
      List.unmodifiable(people),
    );
    _bindings[v] = i;
    return v;
  }
}

class _BasisRequestIdentity88 {
  const _BasisRequestIdentity88(
    this.company,
    this.actor,
    this.sid,
    this.jwt,
    this.proof,
  );
  final String company, actor, sid, jwt, proof;
  @override
  bool operator ==(Object other) =>
      other is _BasisRequestIdentity88 &&
      company == other.company &&
      actor == other.actor &&
      sid == other.sid &&
      jwt == other.jwt &&
      proof == other.proof;
  @override
  int get hashCode => Object.hash(company, actor, sid, jwt, proof);
}

String _operationId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final h = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

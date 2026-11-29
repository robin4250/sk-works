import '../payroll_unit_item_editor.dart';
import 'company_basis_contract88.dart';

Map<String, bool> basisFlags88(Object? raw) {
  final m = basisMap88(raw, {
    'include_paid_leave',
    'include_in_overtime_base',
    'include_in_night_daily_base',
  });
  return Map.unmodifiable(m.map((k, v) => MapEntry(k, basisBool88(v))));
}

num? basisQuantity88(Object? v) {
  if (v == null) return null;
  if (v is! num || !v.isFinite || v < 0) basisWireError88();
  return v;
}

class BasisWorkerItem88 {
  BasisWorkerItem88.fromJson(
    Object? raw, {
    required String companyId,
    required String workerId,
  }) {
    final m = basisMap88(raw, {
      'origin',
      'name',
      'section',
      'unit',
      'rate_yen',
      'quantity',
      'manual_quantity',
      'amount_yen',
      'quantity_source',
      'group',
      'catalog_id',
      'catalog_name',
      'classification_starts_on',
      'classification_revision',
      'calculation_contract',
      'legacy_flags',
      'effective_flags',
      'basis_projection',
      'missing_configuration',
    });
    final o = basisMap88(m['origin'], {
      'company_id',
      'worker_id',
      'source',
      'item_id',
    });
    if (basisUuid88(o['company_id']) != companyId ||
        basisUuid88(o['worker_id']) != workerId ||
        o['source'] != 'individual_unit') {
      basisWireError88();
    }
    origin = Map.unmodifiable(o);
    id = basisUuid88(o['item_id']);
    name = basisText88(m['name']);
    section =
        PayrollItemSection.values
            .where((v) => v.name == m['section'])
            .firstOrNull ??
        basisWireError88();
    unit =
        PayrollItemUnit.values.where((v) => v.name == m['unit']).firstOrNull ??
        basisWireError88();
    rate = basisCount88(m['rate_yen']);
    quantity = basisQuantity88(m['quantity']);
    manualQuantity = basisQuantity88(m['manual_quantity']);
    amount = m['amount_yen'] == null ? null : basisCount88(m['amount_yen']);
    source = basisText88(m['quantity_source']);
    if (!sources.contains(source)) basisWireError88();
    if (unit == PayrollItemUnit.day && source != 'attendance_days' ||
        unit == PayrollItemUnit.month && source != 'monthly_fixed' ||
        source != 'manual_hours' && manualQuantity != null) {
      basisWireError88();
    }
    group = m['group'] as String?;
    if (section == PayrollItemSection.deduction
        ? group != null
        : !['basic_pay', 'separate_allowance'].contains(group)) {
      basisWireError88();
    }
    catalogId = m['catalog_id'] == null ? null : basisUuid88(m['catalog_id']);
    catalogName = m['catalog_name'] == null
        ? null
        : basisText88(m['catalog_name']);
    contract = m['calculation_contract'] as String?;
    if (contract != null &&
        !['preserve_existing85', 'explicit_basic_pay'].contains(contract)) {
      basisWireError88();
    }
    if (group == 'basic_pay' && (catalogId == null || contract == null)) {
      basisWireError88();
    }
    classificationStarts = m['classification_starts_on'] == null
        ? null
        : basisMonth88(m['classification_starts_on']);
    classificationRevision = basisCount88(m['classification_revision']);
    legacyFlags = basisFlags88(m['legacy_flags']);
    effectiveFlags = basisFlags88(m['effective_flags']);
    final p = basisMap88(m['basis_projection'], {
      'hourly_yen',
      'day_yen',
      'night_additional_yen',
      'known',
    });
    basisBool88(p['known']);
    for (final key in ['hourly_yen', 'day_yen', 'night_additional_yen']) {
      if (p[key] != null &&
          (p[key] is! String || !RegExp(r'^\d+(\.\d+)?$').hasMatch(p[key]))) {
        basisWireError88();
      }
    }
    projection = Map.unmodifiable(p);
    if (m['missing_configuration'] is! List) basisWireError88();
    missing = List.unmodifiable(
      (m['missing_configuration'] as List).map((v) => basisText88(v)),
    );
  }
  static const sources = {
    'attendance_days',
    'monthly_fixed',
    'manual_hours',
    'regular_hours',
    'overtime_hours',
    'early_hours',
    'night_hours',
  };
  late final Map<String, dynamic> origin, projection;
  late final Map<String, bool> legacyFlags, effectiveFlags;
  late final String id, name, source;
  late final String? group,
      catalogId,
      catalogName,
      contract,
      classificationStarts;
  late final PayrollItemSection section;
  late final PayrollItemUnit unit;
  late final int rate, classificationRevision;
  late final int? amount;
  late final num? quantity, manualQuantity;
  late final List<String> missing;
  PayrollUnitItemDraft get draft => PayrollUnitItemDraft(
    id: id,
    section: section,
    unit: unit,
    name: name,
    rate: '$rate',
    source: source,
    quantity: manualQuantity?.toString() ?? '',
    includePaidLeave: legacyFlags['include_paid_leave']!,
    includeInOvertimeBase: legacyFlags['include_in_overtime_base']!,
    includeInNightDailyBase: legacyFlags['include_in_night_daily_base']!,
  );
  Map<String, dynamic> saveValue([PayrollUnitItemDraft? edit]) {
    final v = edit ?? draft;
    if (v.id != id || v.section != section || v.unit != unit) {
      throw ArgumentError('Referenced payroll item identity changed');
    }
    final r = int.tryParse(v.rate);
    if (r == null || r < 0) {
      throw const FormatException('Invalid payroll amount');
    }
    final q = v.source == 'manual_hours' ? num.tryParse(v.quantity) : null;
    if (v.source == 'manual_hours' && (q == null || !q.isFinite || q < 0)) {
      throw const FormatException('Explicit hours required');
    }
    return {
      'origin': origin,
      'name': v.name,
      'section': section.name,
      'unit': unit.name,
      'rate_yen': r,
      'quantity_source': v.source,
      'manual_quantity': q,
      'group': group,
      'catalog_id': catalogId,
      'calculation_contract': contract,
    };
  }
}

class BasisWorkerWorkspace88 {
  BasisWorkerWorkspace88.fromJson(
    Object? raw, {
    required String companyId,
    required String actorId,
    required String sessionId,
    required String workerId,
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
      'worker_id',
      'worker_name',
      'can_edit',
      'unit_version',
      'items',
      'catalog_unassigned',
      'conversion_policy',
      'calculation_blocked',
      'missing_configuration',
    });
    if (m['contract_version'] != 1 ||
        basisUuid88(m['company_id']) != companyId ||
        basisUuid88(m['actor_id']) != actorId ||
        basisUuid88(m['session_id']) != sessionId ||
        basisUuid88(m['worker_id']) != workerId ||
        basisMonth88(m['month']) != month) {
      basisWireError88();
    }
    this.companyId = companyId;
    this.actorId = actorId;
    this.sessionId = sessionId;
    this.workerId = workerId;
    this.month = month;
    companyName = basisText88(m['company_name']);
    workerName = basisText88(m['worker_name']);
    sourceToken = basisText88(m['source_token']);
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(sourceToken)) basisWireError88();
    canEdit = basisBool88(m['can_edit']);
    blocked = basisBool88(m['calculation_blocked']);
    version = basisCount88(m['unit_version']);
    if (m['items'] is! List ||
        m['catalog_unassigned'] is! List ||
        m['missing_configuration'] is! List) {
      basisWireError88();
    }
    items = List.unmodifiable(
      (m['items'] as List).map(
        (v) => BasisWorkerItem88.fromJson(
          v,
          companyId: companyId,
          workerId: workerId,
        ),
      ),
    );
    if (items.map((i) => i.id).toSet().length != items.length) {
      basisWireError88();
    }
    catalog = List.unmodifiable(
      (m['catalog_unassigned'] as List).map(BasisCompanyItem88.fromJson),
    );
    conversion = BasisConversion88.fromJson(m['conversion_policy']);
    missing = List.unmodifiable(
      (m['missing_configuration'] as List).map((v) => basisText88(v)),
    );
  }
  late final String companyId,
      actorId,
      sessionId,
      workerId,
      companyName,
      workerName,
      month,
      sourceToken;
  late final bool canEdit, blocked;
  late final int version;
  late final List<BasisWorkerItem88> items;
  late final List<BasisCompanyItem88> catalog;
  late final BasisConversion88 conversion;
  late final List<String> missing;

  /// A filtered editor can update only its own existing rows. Every hidden item
  /// and its classification metadata remain in the canonical save snapshot.
  List<Map<String, dynamic>> mergeGroup(
    String group,
    List<PayrollUnitItemDraft> drafts,
  ) {
    final visible = items.where((i) => i.group == group).toList();
    final edits = {for (final v in drafts) v.id: v};
    if (edits.length != drafts.length ||
        drafts.length != visible.length ||
        !visible.every((i) => edits.containsKey(i.id))) {
      throw ArgumentError('Use explicit archive/add for item identity changes');
    }
    return [
      for (final item in items)
        item.saveValue(item.group == group ? edits[item.id] : null),
    ];
  }
}

class BasisWorkerSaveReceipt88 {
  BasisWorkerSaveReceipt88.fromJson(
    Object? raw, {
    required BasisWorkerWorkspace88 before,
    required String operationId,
  }) {
    final m = basisMap88(raw, {
      'contract_version',
      'company_id',
      'worker_id',
      'actor_id',
      'session_id',
      'month',
      'operation_id',
      'workspace',
      'recalculation',
    });
    if (m['contract_version'] != 1 ||
        m['company_id'] != before.companyId ||
        m['worker_id'] != before.workerId ||
        m['actor_id'] != before.actorId ||
        m['session_id'] != before.sessionId ||
        m['month'] != before.month ||
        basisUuid88(m['operation_id']) != operationId) {
      basisWireError88();
    }
    workspace = BasisWorkerWorkspace88.fromJson(
      m['workspace'],
      companyId: before.companyId,
      workerId: before.workerId,
      actorId: before.actorId,
      sessionId: before.sessionId,
      month: before.month,
    );
    counts = basisRecalculationCounts88(m['recalculation']);
  }
  late final BasisWorkerWorkspace88 workspace;
  late final Map<String, int> counts;
}

Map<String, int> basisRecalculationCounts88(Object? raw) {
  final keys = BasisCompanySaveReceipt88.countKeys;
  final r = basisMap88(raw, {
    ...keys,
    'months',
    'generated_payroll_count',
    'generated_attendance_count',
  });
  if (r['generated_payroll_count'] != 0 ||
      r['generated_attendance_count'] != 0 ||
      r['months'] is! List) {
    basisWireError88();
  }
  final totals = {for (final k in keys) k: basisCount88(r[k])};
  final sums = {for (final k in keys) k: 0};
  final seen = <String>{};
  for (final row in r['months'] as List) {
    final m = basisMap88(row, {'month', ...keys});
    if (!seen.add(basisMonth88(m['month']))) basisWireError88();
    for (final k in keys) {
      sums[k] = sums[k]! + basisCount88(m[k]);
    }
  }
  if (keys.any((k) => totals[k] != sums[k])) basisWireError88();
  return Map.unmodifiable(totals);
}

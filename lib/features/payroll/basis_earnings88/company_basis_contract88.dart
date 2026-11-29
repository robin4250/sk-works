import 'basis_earnings_model88.dart';

Never basisWireError88() =>
    throw const FormatException('Payroll basis response unavailable');
Map<String, dynamic> basisMap88(Object? raw, Set<String> keys) {
  if (raw is! Map ||
      raw.keys.any((k) => k is! String) ||
      raw.length != keys.length ||
      !keys.every(raw.containsKey)) {
    basisWireError88();
  }
  return Map<String, dynamic>.from(raw);
}

String basisText88(Object? v, {int max = 100}) {
  if (v is! String || v.trim().isEmpty || v.length > max) basisWireError88();
  return v;
}

String basisUuid88(Object? v) {
  final value = basisText88(v);
  if (!RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(value)) {
    basisWireError88();
  }
  return value;
}

String basisMonth88(Object? v) {
  final value = basisText88(v);
  final d = DateTime.tryParse(value);
  if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])-01$').hasMatch(value) ||
      d == null ||
      d.year < 1 ||
      d.day != 1) {
    basisWireError88();
  }
  return value;
}

int basisCount88(Object? v) {
  if (v is! int || v < 0) basisWireError88();
  return v;
}

bool basisBool88(Object? v) {
  if (v is! bool) basisWireError88();
  return v;
}

class BasisCompanyItem88 {
  BasisCompanyItem88.fromJson(Object? raw) {
    final m = basisMap88(raw, {
      'id',
      'name',
      'unit',
      'starts_on',
      'revision',
      'active',
    });
    id = basisUuid88(m['id']);
    name = basisText88(m['name']);
    unit =
        BasisEarningUnit88.values
            .where((u) => u.name == m['unit'])
            .firstOrNull ??
        basisWireError88();
    startsOn = basisMonth88(m['starts_on']);
    revision = basisCount88(m['revision']);
    if (revision < 1) basisWireError88();
    active = basisBool88(m['active']);
  }
  late final String id, name, startsOn;
  late final int revision;
  late final bool active;
  late final BasisEarningUnit88 unit;
}

class BasisConversion88 {
  BasisConversion88.fromJson(Object? raw) {
    final m = basisMap88(raw, {
      'configured',
      'starts_on',
      'revision',
      ...editableKeys,
    });
    configured = basisBool88(m['configured']);
    revision = basisCount88(m['revision']);
    startsOn = m['starts_on'] == null ? null : basisMonth88(m['starts_on']);
    if (configured
        ? startsOn == null || revision < 1
        : startsOn != null ||
              revision != 0 ||
              editableKeys.any((k) => m[k] != null)) {
      basisWireError88();
    }
    for (final k in ['day_hours', 'month_average_hours', 'night_shift_hours']) {
      final v = m[k];
      if (v != null && (v is! num || !v.isFinite || v <= 0 || v > 10000)) {
        basisWireError88();
      }
    }
    final year = m['calendar_year'];
    if (year != null && (year is! int || year < 1 || year > 9999)) {
      basisWireError88();
    }
    for (final e in enums.entries) {
      if (m[e.key] != null && !e.value.contains(m[e.key])) basisWireError88();
    }
    if (m['source_reference'] != null) {
      basisText88(m['source_reference'], max: 500);
    }
    values = Map.unmodifiable({for (final key in editableKeys) key: m[key]});
  }
  static const editableKeys = {
    'calendar_year',
    'day_hours_source',
    'day_hours',
    'month_average_hours',
    'night_shift_hours',
    'hour_quantity_source',
    'hour_quantity_scope',
    'month_night_coverage',
    'source_reference',
  };
  static const enums = {
    'day_hours_source': ['existing_formula', 'explicit'],
    'hour_quantity_source': ['manual_hours', 'regular_hours'],
    'hour_quantity_scope': ['day_only', 'all_regular', 'all_paid'],
    'month_night_coverage': ['regular_inclusive', 'additional_shift'],
  };
  late final bool configured;
  late final String? startsOn;
  late final int revision;
  late final Map<String, dynamic> values;
}

class BasisCompanyWorkspace88 {
  BasisCompanyWorkspace88.fromJson(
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
      'can_edit_company',
      'catalog',
      'conversion_policy',
      'supported_units',
      'supported_contracts',
      'missing_configuration',
    });
    if (m['contract_version'] != 1 ||
        basisUuid88(m['company_id']) != companyId ||
        basisUuid88(m['actor_id']) != actorId ||
        basisUuid88(m['session_id']) != sessionId ||
        basisMonth88(m['month']) != month) {
      basisWireError88();
    }
    this.companyId = companyId;
    this.actorId = actorId;
    this.sessionId = sessionId;
    this.month = month;
    companyName = basisText88(m['company_name']);
    sourceToken = basisText88(m['source_token']);
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(sourceToken)) basisWireError88();
    canEdit = basisBool88(m['can_edit_company']);
    void exactList(Object? v, Set<String> values) {
      if (v is! List ||
          v.length != values.length ||
          v.toSet().length != values.length ||
          !v.every(values.contains)) {
        basisWireError88();
      }
    }

    exactList(m['supported_units'], {'hour', 'day', 'month'});
    exactList(m['supported_contracts'], {
      'preserve_existing85',
      'explicit_basic_pay',
    });
    if (m['catalog'] is! List || m['missing_configuration'] is! List) {
      basisWireError88();
    }
    catalog = List.unmodifiable(
      (m['catalog'] as List).map(BasisCompanyItem88.fromJson),
    );
    if (catalog.map((x) => x.id).toSet().length != catalog.length) {
      basisWireError88();
    }
    missing = List.unmodifiable(
      (m['missing_configuration'] as List).map((v) {
        final t = basisText88(v);
        if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(t)) basisWireError88();
        return t;
      }),
    );
    conversion = BasisConversion88.fromJson(m['conversion_policy']);
  }
  late final String companyId,
      actorId,
      sessionId,
      month,
      companyName,
      sourceToken;
  late final bool canEdit;
  late final List<BasisCompanyItem88> catalog;
  late final List<String> missing;
  late final BasisConversion88 conversion;
}

class BasisCompanySaveReceipt88 {
  BasisCompanySaveReceipt88.fromJson(
    Object? raw, {
    required BasisCompanyWorkspace88 before,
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
      'recalculation',
    });
    if (m['contract_version'] != 1 ||
        m['company_id'] != before.companyId ||
        m['actor_id'] != before.actorId ||
        m['session_id'] != before.sessionId ||
        m['month'] != before.month ||
        basisUuid88(m['operation_id']) != operationId) {
      basisWireError88();
    }
    workspace = BasisCompanyWorkspace88.fromJson(
      m['workspace'],
      companyId: before.companyId,
      actorId: before.actorId,
      sessionId: before.sessionId,
      month: before.month,
    );
    final r = basisMap88(m['recalculation'], {
      ...countKeys,
      'months',
      'generated_payroll_count',
      'generated_attendance_count',
    });
    if (r['generated_payroll_count'] != 0 ||
        r['generated_attendance_count'] != 0 ||
        r['months'] is! List) {
      basisWireError88();
    }
    final totals = {for (final k in countKeys) k: basisCount88(r[k])};
    final sums = {for (final k in countKeys) k: 0};
    final seen = <String>{};
    for (final row in r['months'] as List) {
      final mm = basisMap88(row, {'month', ...countKeys});
      if (!seen.add(basisMonth88(mm['month']))) basisWireError88();
      for (final k in countKeys) {
        sums[k] = sums[k]! + basisCount88(mm[k]);
      }
    }
    if (countKeys.any((k) => totals[k] != sums[k])) basisWireError88();
    counts = Map.unmodifiable(totals);
  }
  static const countKeys = {
    'recalculated',
    'protected',
    'manual',
    'blocked',
    'future_not_generated',
  };
  late final BasisCompanyWorkspace88 workspace;
  late final Map<String, int> counts;
}

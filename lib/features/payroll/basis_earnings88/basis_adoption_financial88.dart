import 'dart:convert';

/// A summary total is not proof: each tax, insurance, quantity and source line
/// must be present and unchanged before an adoption can be enabled.
class BasisAdoptionFinancial88 {
  BasisAdoptionFinancial88.fromJson(dynamic raw) {
    final m = _object(raw, {
      'worker_id',
      'month',
      'before',
      'after',
      'preserved',
    });
    workerId = _uuid(m['worker_id']);
    month = _month(m['month']);
    before = BasisFinancialSnapshot88.fromJson(m['before']);
    after = BasisFinancialSnapshot88.fromJson(m['after']);
    serverPreserved = _boolean(m['preserved']);
  }

  late final String workerId, month;
  late final BasisFinancialSnapshot88 before, after;
  late final bool serverPreserved;
  bool get preserved =>
      serverPreserved &&
      before.complete &&
      after.complete &&
      before.fingerprint == after.fingerprint;
}

class BasisFinancialSnapshot88 {
  BasisFinancialSnapshot88.fromJson(dynamic raw) {
    final m = _object(raw, {
      'known',
      'totals',
      'components',
      'quantities',
      'line_items',
      'blocked_reasons',
    });
    known = _boolean(m['known']);
    totals = _numbers(m['totals'], totalKeys, integer: true);
    components = _numbers(m['components'], componentKeys, integer: true);
    quantities = _numbers(m['quantities'], quantityKeys, nonnegative: true);
    final reasons = m['blocked_reasons'];
    if (reasons is! List || reasons.any((v) => v is! String || v.isEmpty)) {
      _bad();
    }
    blockedReasons = List<String>.unmodifiable(reasons);
    final lines = m['line_items'];
    if (lines is! List || lines.length > 2000) _bad();
    final parsed = <Map<String, dynamic>>[];
    for (final raw in lines) {
      final l = _object(raw, {
        'source',
        'item_id',
        'name',
        'section',
        'unit',
        'rate_yen',
        'quantity',
        'amount_yen',
      });
      if (l['source'] is! String ||
          (l['source'] as String).isEmpty ||
          l['name'] is! String ||
          (l['name'] as String).isEmpty ||
          !{'earning', 'deduction'}.contains(l['section']) ||
          !{null, 'hour', 'day', 'month'}.contains(l['unit'])) {
        _bad();
      }
      if (l['item_id'] != null) _uuid(l['item_id']);
      for (final key in ['rate_yen', 'quantity']) {
        _number(l[key], nonnegative: true);
      }
      _number(l['amount_yen'], integer: true);
      parsed.add(Map<String, dynamic>.unmodifiable(l));
    }
    lineItems = List.unmodifiable(parsed);
  }

  static const totalKeys = {
    'earnings',
    'base',
    'overtime',
    'night',
    'tax',
    'insurance',
    'adjustments',
    'deductions',
    'net',
  };
  static const componentKeys = {
    'core_gross',
    'core_deductions',
    'core_net',
    'workspace_gross',
    'workspace_deductions',
    'workspace_net',
    'tax_gross_with_adjustments',
    'income_tax_base',
    'income_tax',
    'resident_tax',
    'health_insurance',
    'nursing_insurance',
    'pension_insurance',
    'employment_insurance',
    'child_support',
    'skb_fee',
    'adjustment_additions',
    'adjustment_deductions',
  };
  static const quantityKeys = {
    'attendance_days',
    'paid_leave_days',
    'paid_leave_rate_yen',
    'paid_leave_amount_yen',
    'overtime_hours',
    'early_hours',
    'night_days',
    'night_overtime_hours',
    'holiday_days',
  };
  late final bool known;
  late final Map<String, num?> totals, components, quantities;
  late final List<Map<String, dynamic>> lineItems;
  late final List<String> blockedReasons;

  bool get complete =>
      known &&
      blockedReasons.isEmpty &&
      [
        ...totals.values,
        ...components.values,
        ...quantities.values,
      ].every((v) => v != null) &&
      lineItems.isNotEmpty &&
      lineItems.every((v) => v['amount_yen'] != null);

  // Server line ordering is presentation only. Preserve the full multiset,
  // including duplicate rows: removing or adding a line changes the proof.
  String get fingerprint {
    final lines = lineItems.map(_canonical).toList()..sort();
    return _canonical({
      'totals': totals,
      'components': components,
      'quantities': quantities,
      'line_items': lines,
    });
  }
}

Map<String, dynamic> _object(dynamic raw, Set<String> keys) {
  if (raw is! Map ||
      raw.keys.any((k) => k is! String) ||
      raw.length != keys.length ||
      !keys.every(raw.containsKey)) {
    _bad();
  }
  return Map<String, dynamic>.from(raw);
}

Map<String, num?> _numbers(
  dynamic raw,
  Set<String> keys, {
  bool integer = false,
  bool nonnegative = false,
}) {
  final m = _object(raw, keys);
  return Map.unmodifiable(
    m.map(
      (k, v) =>
          MapEntry(k, _number(v, integer: integer, nonnegative: nonnegative)),
    ),
  );
}

num? _number(dynamic v, {bool integer = false, bool nonnegative = false}) {
  if (v == null) return null;
  if (v is! num ||
      !v.isFinite ||
      (integer && v != v.roundToDouble()) ||
      (nonnegative && v < 0)) {
    _bad();
  }
  return v;
}

bool _boolean(dynamic v) {
  if (v is! bool) _bad();
  return v;
}

String _uuid(dynamic v) {
  if (v is! String ||
      !RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(v)) {
    _bad();
  }
  return v.toLowerCase();
}

String _month(dynamic v) {
  if (v is! String || !RegExp(r'^\d{4}-(0[1-9]|1[0-2])-01$').hasMatch(v)) {
    _bad();
  }
  return v;
}

String _canonical(dynamic v) {
  dynamic sort(dynamic x) {
    if (x is Map) {
      final keys = x.keys.cast<String>().toList()..sort();
      return {for (final k in keys) k: sort(x[k])};
    }
    if (x is List) return x.map(sort).toList();
    if (x is num && x.isFinite && x == x.roundToDouble()) return x.toInt();
    return x;
  }

  return jsonEncode(sort(v));
}

Never _bad() => throw const FormatException('Invalid financial comparison');

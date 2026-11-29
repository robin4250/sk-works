import 'dart:convert';

import '../../domain/trade_document_form_draft.dart';
import 'trade_document_attachment.dart';

Never _bad99() =>
    throw const FormatException('Invalid monthly document receipt');
Map<String, dynamic> monthlyMap99(Object? value, Set<String> keys) {
  if (value is! Map ||
      value.length != keys.length ||
      !keys.every(value.containsKey)) {
    _bad99();
  }
  return Map<String, dynamic>.from(value);
}

String monthlyText99(Object? value, {int max = 1600, bool empty = true}) {
  if (value is! String ||
      value.length > max ||
      (!empty && value.trim().isEmpty)) {
    _bad99();
  }
  return value;
}

String monthlyUuid99(Object? value) {
  final s = monthlyText99(value, max: 36, empty: false);
  if (!RegExp(
    r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
  ).hasMatch(s)) {
    _bad99();
  }
  return s;
}

String monthlyDate99(Object? value, {bool month = false}) {
  final s = monthlyText99(value, max: 10, empty: false),
      d = DateTime.tryParse(value as String);
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) ||
      d == null ||
      d.toIso8601String().substring(0, 10) != s ||
      (month && d.day != 1)) {
    _bad99();
  }
  return s;
}

int monthlyInt99(Object? value, {int min = 0}) {
  if (value is! int || value < min || value > 2147483647) _bad99();
  return value;
}

String monthlyHash99(Object? value) {
  if (value is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(value)) _bad99();
  return value;
}

String monthlyCanonical99(Object? value) {
  Object? sorted(Object? v) => v is Map
      ? {
          for (final k in (v.keys.cast<String>().toList()..sort()))
            k: sorted(v[k]),
        }
      : v is List
      ? v.map(sorted).toList()
      : v;
  return jsonEncode(sorted(value));
}

const monthlyValueKeys99 = {
  'mode',
  'start_month',
  'end_month',
  'enabled',
  'unit_price_yen',
  'notes',
  'work_name',
  'work_address',
  'payment_conditions',
};

class MonthlyTradeValues99 {
  MonthlyTradeValues99.fromJson(Object? raw)
    : json = Map.unmodifiable(_validate(raw));
  final Map<String, dynamic> json;
  static Map<String, dynamic> _validate(Object? raw) {
    final v = monthlyMap99(raw, monthlyValueKeys99);
    if (!const {
          'attendance_months',
          'active_until_contract_end',
        }.contains(v['mode']) ||
        v['enabled'] is! bool) {
      _bad99();
    }
    final start = monthlyDate99(v['start_month'], month: true);
    if (v['end_month'] != null &&
        monthlyDate99(v['end_month'], month: true).compareTo(start) < 0) {
      _bad99();
    }
    monthlyInt99(v['unit_price_yen'], min: 1);
    monthlyText99(v['notes']);
    monthlyText99(v['work_name'], max: 240, empty: false);
    monthlyText99(v['work_address'], max: 240, empty: false);
    monthlyText99(v['payment_conditions'], max: 400, empty: false);
    return v;
  }
}

class MonthlyTradePlan99 {
  MonthlyTradePlan99._(this.revision, this.values);
  final int revision;
  final MonthlyTradeValues99 values;
  factory MonthlyTradePlan99.fromJson(Object? raw) {
    final m = monthlyMap99(raw, {
      ...monthlyValueKeys99,
      'revision',
      'issue_day',
      'terms_version',
    });
    final revision = monthlyInt99(m['revision'], min: 1);
    if (m['issue_day'] != 15 || m['terms_version'] != 1) _bad99();
    return MonthlyTradePlan99._(
      revision,
      MonthlyTradeValues99.fromJson({
        for (final k in monthlyValueKeys99) k: m[k],
      }),
    );
  }
}

class MonthlyTradeSaved99 {
  MonthlyTradeSaved99._(this.json);
  final Map<String, dynamic> json;
  String get id => json['id'] as String;
  String get pairId => json['pair_id'] as String;
  String get kind => json['kind'] as String;
  String get month => json['month'] as String;
  String get issueDate => json['issue_date'] as String;
  String get hash => json['hash'] as String;
  factory MonthlyTradeSaved99.fromJson(Object? raw) {
    final m = monthlyMap99(raw, {
      'id',
      'pair_id',
      'kind',
      'month',
      'issue_date',
      'hash',
      'created_at',
      'status',
    });
    monthlyUuid99(m['id']);
    monthlyUuid99(m['pair_id']);
    monthlyHash99(m['hash']);
    final month = monthlyDate99(m['month'], month: true),
        d = DateTime.parse(month);
    if (!const {'order', 'acceptance'}.contains(m['kind']) ||
        m['issue_date'] !=
            DateTime(
              d.year,
              d.month - 1,
              15,
            ).toIso8601String().substring(0, 10)) {
      _bad99();
    }
    monthlyText99(m['status'], max: 80, empty: false);
    if (m['created_at'] is! String ||
        DateTime.tryParse(m['created_at'] as String) == null) {
      _bad99();
    }
    return MonthlyTradeSaved99._(Map.unmodifiable(m));
  }
}

class MonthlyTradeWorkspace99 {
  MonthlyTradeWorkspace99._(this.json, this.plan, this.saved, this.defaults);
  final Map<String, dynamic> json, defaults;
  final MonthlyTradePlan99? plan;
  final List<MonthlyTradeSaved99> saved;
  bool get canEdit => json['can_edit'] as bool;
  bool get hasMore => json['has_more'] as bool;
  String? get nextBeforeMonth => json['next_before_month'] as String?;
  int get revision => plan?.revision ?? 0;
  factory MonthlyTradeWorkspace99.fromJson(
    Object? raw, {
    required String companyId,
    required String tradeCompanyId,
    required String actorId,
    required String sessionId,
    bool saving = false,
  }) {
    final m = monthlyMap99(raw, {
      'contract_version',
      'company_id',
      'trade_company_id',
      'actor_id',
      'session_id',
      'authorization',
      'can_edit',
      'plan',
      'defaults',
      'saved',
      'has_more',
      'next_before_month',
      if (saving) ...['save_completed', 'operation_id', 'generated_count'],
    });
    monthlyIdentity99(m, companyId, tradeCompanyId, actorId, sessionId);
    if (m['can_edit'] is! bool ||
        m['has_more'] is! bool ||
        m['can_edit'] != (m['authorization'] as Map)['can_edit']) {
      _bad99();
    }
    final defaults = monthlyMap99(m['defaults'], {
      'work_name',
      'work_address',
      'payment_conditions',
      'notes',
      'intro_text',
      'acceptance_text',
      'registered_unit_price_yen',
    });
    for (final k in defaults.keys.where(
      (k) => k != 'registered_unit_price_yen',
    )) {
      monthlyText99(defaults[k], max: 4000);
    }
    if (defaults['registered_unit_price_yen'] != null) {
      monthlyInt99(defaults['registered_unit_price_yen']);
    }
    final rawSaved = m['saved'];
    if (rawSaved is! List || rawSaved.length > 60) _bad99();
    final saved = (rawSaved)
        .map(MonthlyTradeSaved99.fromJson)
        .toList(growable: false);
    if (saved.map((r) => r.id).toSet().length != saved.length ||
        saved.map((r) => '${r.month}/${r.kind}').toSet().length !=
            saved.length) {
      _bad99();
    }
    for (final pair in saved.map((r) => r.pairId).toSet()) {
      final rows = saved.where((r) => r.pairId == pair).toList();
      if (rows.length != 2 ||
          rows.map((r) => r.kind).toSet().length != 2 ||
          rows.first.month != rows.last.month) {
        _bad99();
      }
    }
    if ((m['has_more'] == true) != (m['next_before_month'] != null)) _bad99();
    if (m['next_before_month'] != null) {
      final cursor = monthlyDate99(m['next_before_month'], month: true);
      if (saved.isEmpty || saved.any((r) => r.month.compareTo(cursor) < 0)) {
        _bad99();
      }
    }
    if (saving &&
        (m['save_completed'] != true ||
            monthlyInt99(m['generated_count']) % 2 != 0)) {
      _bad99();
    }
    return MonthlyTradeWorkspace99._(
      Map.unmodifiable(m),
      m['plan'] == null ? null : MonthlyTradePlan99.fromJson(m['plan']),
      List.unmodifiable(saved),
      Map.unmodifiable(defaults),
    );
  }
}

void monthlyIdentity99(
  Map<String, dynamic> m,
  String company,
  String trade,
  String actor,
  String sid,
) {
  if (m['contract_version'] != 1 ||
      m['company_id'] != company ||
      m['trade_company_id'] != trade ||
      m['actor_id'] != actor ||
      m['session_id'] != sid) {
    _bad99();
  }
  final a = monthlyMap99(m['authorization'], {
    'contract_version',
    'actor_id',
    'session_id',
    'company_id',
    'card',
    'role',
    'access',
    'can_edit',
    'can_administer',
  });
  if (a['contract_version'] != 2 ||
      a['actor_id'] != actor ||
      a['session_id'] != sid ||
      a['company_id'] != company ||
      a['card'] != 'trade_documents' ||
      !const {'owner', 'admin', 'manager', 'viewer'}.contains(a['role']) ||
      !const {'read', 'edit'}.contains(a['access']) ||
      a['can_edit'] != (a['access'] == 'edit') ||
      a['can_administer'] != const {'owner', 'admin'}.contains(a['role'])) {
    _bad99();
  }
}

class MonthlyTradeCopy99 {
  MonthlyTradeCopy99._(this.snapshot, this.payload, this.hash);
  final MonthlyTradeSaved99 snapshot;
  final Map<String, dynamic> payload;
  final String hash;
  factory MonthlyTradeCopy99.fromJson(
    Object? raw, {
    required String companyId,
    required String tradeCompanyId,
    required String actorId,
    required String sessionId,
    required MonthlyTradeSaved99 expected,
  }) {
    final m = monthlyMap99(raw, {
      'contract_version',
      'company_id',
      'trade_company_id',
      'actor_id',
      'session_id',
      'authorization',
      'snapshot',
      'payload',
      'hash',
    });
    monthlyIdentity99(m, companyId, tradeCompanyId, actorId, sessionId);
    final snapshot = MonthlyTradeSaved99.fromJson(m['snapshot']);
    if (monthlyCanonical99(snapshot.json) !=
            monthlyCanonical99(expected.json) ||
        m['hash'] != expected.hash) {
      _bad99();
    }
    if (m['payload'] is! Map) _bad99();
    final payload = Map<String, dynamic>.from(
      jsonDecode(jsonEncode(m['payload'])) as Map,
    );
    final date = DateTime.parse(expected.month);
    if (payload['pricing_mode'] != 'unit_price_agreement' ||
        payload['kind'] != expected.kind ||
        payload['month'] != expected.month.substring(0, 7) ||
        payload['issue_date'] != expected.issueDate ||
        payload['order_date'] != expected.issueDate ||
        payload['period_start'] != expected.month ||
        payload['period_end'] !=
            DateTime(
              date.year,
              date.month + 1,
              0,
            ).toIso8601String().substring(0, 10) ||
        payload['total_amount_yen'] != null ||
        payload['tax_amount_yen'] != null ||
        !payload.containsKey('total_amount_yen') ||
        !payload.containsKey('tax_amount_yen') ||
        payload['company_seal_snapshot'] != null ||
        payload['company_seal_enabled'] != false ||
        payload['signature_status'] != 'unsigned') {
      _bad99();
    }
    TradeDocumentAttachment.fromJson({'version': 1, 'payload': payload});
    TradeDocumentFormFields.fromJson(payload['form_fields']);
    final fields = payload['form_fields'];
    if (fields is! Map || fields['schema'] != 2 || fields['rows'] is! List) {
      _bad99();
    }
    final rows = fields['rows'] as List;
    if (rows.length != 9) _bad99();
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      if (r is! Map ||
          r['quantity'] != '' ||
          r['amount_yen'] != null ||
          !r.containsKey('amount_yen') ||
          (i == 0 && r['unit_price_yen'] == null)) {
        _bad99();
      }
      if (i == 0) {
        monthlyInt99(r['unit_price_yen'], min: 1);
      } else if (r['unit_price_yen'] != null) {
        _bad99();
      }
    }
    return MonthlyTradeCopy99._(
      snapshot,
      Map.unmodifiable(payload),
      expected.hash,
    );
  }
}

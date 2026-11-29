import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

typedef PayrollFormulaRpc85 =
    Future<dynamic> Function(String, Map<String, dynamic>);

/// Reads the session identity already authenticated by Supabase. This is only a
/// response/session binding check; decoding a claim does not authenticate it.
String? payrollFormulaSessionId85(String? accessToken) {
  try {
    if (accessToken == null || accessToken.split('.').length != 3) return null;
    final raw = jsonDecode(
      utf8.decode(
        base64Url.decode(base64Url.normalize(accessToken.split('.')[1])),
      ),
    );
    final sid = raw is Map ? raw['session_id'] : null;
    return sid is String && sid.isNotEmpty ? sid : null;
  } catch (_) {
    return null;
  }
}

/// Classifies stable backend codes without displaying SQL, identities or secrets.
/// An unsupported forecast is a calculation limitation, not a sign-in failure.
String payrollFormulaErrorMessage85(Object error, {bool forecast = false}) {
  if (error is StateError) return error.message.toString();
  if (error is PostgrestException) {
    final message = switch (error.message) {
      'forecast_legacy_custom_earnings_unsupported' ||
      'forecast_company_common_quantities_unsupported' ||
      'forecast_checkout_allowance_quantities_unsupported' ||
      'hour_item_forecast_quantity_unavailable' =>
        'この通常日勤の予定試算では、別の支給項目の数量が必要です。未対応項目を省いた金額は表示しません。',
      'forecast_duplicate_family_source' =>
        '家族手当が複数の設定元にあります。重複がないか保存済みの支給項目を確認してください。',
      'selected_daily_premium_non_day_unsupported' =>
        '選択日額手当を含むこの夜勤・休日の割増区分は未対応です。通常の夜勤日給とは分けて確認してください。',
      'normal_daily_forecast_only' ||
      'daily_overtime_basis_requires_daily_pay' =>
        'この予定試算は通常の日給勤務が対象です。給与形態と対象の明細を確認してください。',
      'unsupported_forecast_quantity' ||
      'invalid_forecast_quantity' ||
      'forecast_hours_exceed_calendar_month' ||
      'forecast_days_overlap_or_exceed_month' =>
        '予定の数量が対象月の日数・時間の範囲を超えているか、未対応の数量です。入力を確認してください。',
      'forecast_gross_exceeds_range' => '予定の金額が計算可能な範囲を超えています。単価と数量を確認してください。',
      'formula_policy_source_changed' =>
        '計算条件が更新されています。保存済みの状態を再読み込みして確認してください。',
      'finalized_manual_unchanged' =>
        '確定済みまたは手動計算の給与は、この設定から変更できません。対象月と明細を確認してください。',
      'formula85_card_entry_required' => '第2パスワードで給与設定を開き直してください',
      _ => null,
    };
    if (message != null) return message;
    if (['42501', '401', 'PGRST301', 'PGRST302'].contains(error.code)) {
      return '設定を読み込めませんでした。認証と権限を確認して再読み込みしてください。';
    }
  }
  return forecast
      ? '予定試算を完了できません。入力内容と保存済み条件を確認してください。'
      : '計算設定を確認できません。保存済みの状態を再読み込みしてください。';
}

/// Reads forecasts and saves only explicit month-scoped calculation conditions.
/// Neither reading a month nor forecasting creates attendance or payroll rows.
class PayrollFormulaRepository85 {
  PayrollFormulaRepository85({
    required this.rpc,
    required this.actor,
    required this.sessionId,
  });
  final PayrollFormulaRpc85 rpc;
  final String? Function() actor;
  final String? Function() sessionId;

  Future<PayrollFormulaWorkspace85> load(
    String company,
    String worker,
    String month,
  ) async {
    final identity = actor();
    final sid = sessionId();
    if (identity == null || sid == null || sid.isEmpty) {
      throw StateError('ログイン状態を確認できません');
    }
    final raw = await rpc('payroll_formula_workspace85', {
      'p_company_id': company,
      'p_worker_id': worker,
      'p_month': month,
    });
    if (actor() != identity || sessionId() != sid) {
      throw StateError('ログイン情報が変更されました');
    }
    return PayrollFormulaWorkspace85.parse(
      raw,
      company,
      worker,
      month,
      identity,
      sid,
    );
  }

  Future<PayrollFormulaWorkspace85> save(
    PayrollFormulaWorkspace85 current, {
    required double hoursPerDay,
    required bool companyScope,
    required bool inheritCompany,
  }) async {
    if (!current.canEdit ||
        (companyScope && !current.canEditCompany) ||
        actor() != current.actor ||
        sessionId() != current.sessionId ||
        !hoursPerDay.isFinite ||
        hoursPerDay <= 0 ||
        hoursPerDay > 24) {
      throw StateError('勤務月別の計算設定を保存できません');
    }
    final raw = await rpc('save_payroll_formula85', {
      'p_company_id': current.company,
      'p_worker_id': current.worker,
      'p_month': current.month,
      'p_expected_source': current.sourceToken,
      'p_scope': companyScope ? 'company' : 'worker',
      'p_hours_per_day': hoursPerDay,
      'p_inherit_company': inheritCompany,
    });
    if (actor() != current.actor || sessionId() != current.sessionId) {
      throw StateError('ログイン情報が変更されました');
    }
    final policy = raw is Map
        ? raw[companyScope ? 'company_policy' : 'worker_policy']
        : null;
    if (policy is! Map ||
        policy['company_id'] != current.company ||
        policy['starts_on'] != current.month ||
        policy['worker_id'] != (companyScope ? null : current.worker) ||
        policy['hours_per_day'] != hoursPerDay ||
        policy['inherit_company'] != inheritCompany) {
      throw StateError('勤務月別の計算設定を確認できません');
    }
    return PayrollFormulaWorkspace85.parse(
      raw,
      current.company,
      current.worker,
      current.month,
      current.actor,
      current.sessionId,
    );
  }

  Future<PayrollFormulaForecast85> preview(
    PayrollFormulaWorkspace85 current,
    Map<String, num> quantities,
  ) async {
    if (actor() != current.actor ||
        sessionId() != current.sessionId ||
        quantities.isEmpty ||
        quantities.keys.any(
          (key) => !current.supportedQuantities.contains(key),
        ) ||
        quantities.values.any(
          (value) => !value.isFinite || value < 0 || value > 99999999,
        )) {
      throw StateError('予定の数量を確認してください');
    }
    final raw = await rpc('payroll_formula_preview85', {
      'p_company_id': current.company,
      'p_worker_id': current.worker,
      'p_month': current.month,
      'p_quantities': quantities,
    });
    if (actor() != current.actor || sessionId() != current.sessionId) {
      throw StateError('ログイン情報が変更されました');
    }
    return PayrollFormulaForecast85.parse(raw, current);
  }
}

@immutable
class PayrollFormulaWorkspace85 {
  const PayrollFormulaWorkspace85({
    required this.company,
    required this.worker,
    required this.month,
    required this.actor,
    required this.sessionId,
    required this.sourceToken,
    required this.canEdit,
    required this.canEditCompany,
    required this.hoursPerDay,
    required this.scope,
    required this.startsOn,
    required this.supportedQuantities,
  });
  final String company, worker, month, actor, sessionId, sourceToken, scope;
  final String? startsOn;
  final bool canEdit, canEditCompany;
  final double hoursPerDay;
  final List<String> supportedQuantities;
  static const quantityLabels = <String, String>{
    'attendance_days': '予定の実出勤日数',
    'paid_leave_days': '予定の有給日数',
    'overtime_hours': '予定の残業時間',
    'early_hours': '予定の早出時間',
  };
  factory PayrollFormulaWorkspace85.parse(
    dynamic raw,
    String company,
    String worker,
    String month,
    String actor,
    String sessionId,
  ) {
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['company_id'] != company ||
        raw['worker_id'] != worker ||
        raw['month'] != month ||
        raw['actor_id'] != actor ||
        raw['session_id'] != sessionId ||
        sessionId.isEmpty ||
        raw['can_edit'] is! bool ||
        raw['can_edit_company'] is! bool ||
        raw['source_token'] is! String ||
        (raw['source_token'] as String).isEmpty ||
        raw['effective'] is! Map ||
        raw['supported_quantities'] is! List) {
      throw StateError('勤務月別の計算設定を確認できません');
    }
    final effective = raw['effective'] as Map;
    final hours = effective['hours_per_day'];
    final supported = raw['supported_quantities'] as List;
    if (hours is! num ||
        !hours.isFinite ||
        hours <= 0 ||
        hours > 24 ||
        !['legacy', 'company', 'worker'].contains(effective['scope']) ||
        effective['rounding'] != 'final_yen' ||
        effective['premium_scope'] != 'normal_day_only' ||
        (effective['starts_on'] != null && effective['starts_on'] is! String) ||
        supported.isEmpty ||
        supported.any((x) => x is! String || !quantityLabels.containsKey(x)) ||
        supported.toSet().length != supported.length) {
      throw StateError('勤務月別の計算設定を確認できません');
    }
    return PayrollFormulaWorkspace85(
      company: company,
      worker: worker,
      month: month,
      actor: actor,
      sessionId: sessionId,
      sourceToken: raw['source_token'],
      canEdit: raw['can_edit'],
      canEditCompany: raw['can_edit_company'],
      hoursPerDay: hours.toDouble(),
      scope: effective['scope'],
      startsOn: effective['starts_on'] as String?,
      supportedQuantities: List<String>.unmodifiable(supported),
    );
  }
}

@immutable
class PayrollFormulaForecast85 {
  const PayrollFormulaForecast85({
    required this.gross,
    required this.deductions,
    required this.net,
    required this.taxCalculated,
    required this.warnings,
    required this.items,
  });
  final int gross;
  final int? deductions, net;
  final bool taxCalculated;
  final List<String> warnings;
  final List<({String name, int amount})> items;
  factory PayrollFormulaForecast85.parse(
    dynamic raw,
    PayrollFormulaWorkspace85 current,
  ) {
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['company_id'] != current.company ||
        raw['worker_id'] != current.worker ||
        raw['month'] != current.month ||
        raw['actor_id'] != current.actor ||
        raw['session_id'] != current.sessionId ||
        raw['source_token'] != current.sourceToken ||
        raw['forecast'] != true ||
        raw['writes_performed'] != false ||
        raw['gross_pay'] is! int ||
        !['calculated', 'unavailable'].contains(raw['tax_status']) ||
        raw['warnings'] is! List ||
        raw['items'] is! List) {
      throw StateError('予定の試算結果を確認できません');
    }
    final calculated = raw['tax_status'] == 'calculated';
    if (calculated && (raw['deductions'] is! int || raw['net_pay'] is! int) ||
        !calculated && (raw['deductions'] != null || raw['net_pay'] != null)) {
      throw StateError('予定の控除条件を確認できません');
    }
    final warnings = raw['warnings'] as List;
    if (warnings.any((value) => value is! String)) {
      throw StateError('予定の注意事項を確認できません');
    }
    final items = <({String name, int amount})>[];
    for (final value in raw['items'] as List) {
      if (value is! Map ||
          value['name'] is! String ||
          value['amount_yen'] is! int) {
        throw StateError('予定の内訳を確認できません');
      }
      items.add((
        name: value['name'] as String,
        amount: value['amount_yen'] as int,
      ));
    }
    return PayrollFormulaForecast85(
      gross: raw['gross_pay'],
      deductions: raw['deductions'],
      net: raw['net_pay'],
      taxCalculated: calculated,
      warnings: List<String>.unmodifiable(warnings),
      items: List.unmodifiable(items),
    );
  }
}

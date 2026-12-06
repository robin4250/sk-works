import 'common_allowance_entry_access.dart';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

import 'payroll_unit_item_editor.dart';
import 'company_common_calculation_resolution.dart';
import 'common_allowance_override_repository.dart';

class PayrollUnitConditions {
  const PayrollUnitConditions({
    required this.version,
    required this.month,
    required this.canEdit,
    required this.items,
    this.supportsDayBasis = false,
    this.supportsNightDailyBasis = false,
    this.companyCommonItems = const [],
    this.companyCommonSourceJson,
    this.companyCommonHistoryMissing = false,
    this.companyCommonFrozen = false,
    this.companyCommonResolution,
  });
  final bool supportsDayBasis;
  final bool supportsNightDailyBasis;
  final int version;
  final String month;
  final bool canEdit;
  final List<PayrollUnitItemDraft> items;
  final List<Map<String, dynamic>> companyCommonItems;
  final String? companyCommonSourceJson;
  final bool companyCommonHistoryMissing;
  final bool companyCommonFrozen;
  final CompanyCommonCalculationResolution? companyCommonResolution;
  factory PayrollUnitConditions.fromJson(Object? raw) {
    if (raw is! Map ||
        raw['version'] is! int ||
        raw['month'] is! String ||
        raw['items'] is! List) {
      throw StateError('Payroll unit response unavailable');
    }
    final items = <PayrollUnitItemDraft>[];
    for (final value in raw['items'] as List) {
      if (value is! Map ||
          value['id'] is! String ||
          value['name'] is! String ||
          value['rate_yen'] is! num) {
        throw StateError('Payroll unit response unavailable');
      }
      final section = PayrollItemSection.values
          .where((x) => x.name == value['section'])
          .firstOrNull;
      final unit = PayrollItemUnit.values
          .where((x) => x.name == value['unit'])
          .firstOrNull;
      if (section == null || unit == null) {
        throw StateError('Payroll unit response unavailable');
      }
      final rate = value['rate_yen'] as num;
      if (!rate.isFinite ||
          rate < 0 ||
          rate > 2147483647 ||
          rate != rate.round()) {
        throw StateError('Payroll unit response unavailable');
      }
      for (final key in [
        'include_paid_leave',
        'include_in_overtime_base',
        'include_in_night_daily_base',
      ]) {
        if (value.containsKey(key) && value[key] is! bool) {
          throw StateError('Payroll day basis unavailable');
        }
        if (value[key] == true &&
            (unit != PayrollItemUnit.day ||
                section != PayrollItemSection.earning)) {
          throw StateError('Payroll day basis scope unavailable');
        }
      }
      items.add(
        PayrollUnitItemDraft(
          id: value['id'] as String,
          section: section,
          unit: unit,
          name: value['name'] as String,
          rate: (value['rate_yen'] as num).toStringAsFixed(0),
          source: value['source']?.toString() ?? 'manual_hours',
          quantity: value['quantity']?.toString() ?? '',
          includePaidLeave: value['include_paid_leave'] == true,
          includeInOvertimeBase: value['include_in_overtime_base'] == true,
          includeInNightDailyBase: value['include_in_night_daily_base'] == true,
        ),
      );
    }
    final common = raw['company_common'];
    final commonItems = <Map<String, dynamic>>[];
    String? commonSource;
    if (common != null) {
      if (common is! Map ||
          common['contract_version'] != 1 ||
          common['source'] is! Map ||
          common['items'] is! List ||
          common['history_missing'] != null &&
              common['history_missing'] is! bool ||
          common['frozen'] != null && common['frozen'] is! bool) {
        throw StateError('Company common response unavailable');
      }
      final ids = <String>{};
      for (final entry in common['items'] as List) {
        if (entry is! Map ||
            entry['id'] is! String ||
            !ids.add(entry['id'] as String) ||
            entry['name'] is! String ||
            !['earning', 'deduction'].contains(entry['section']) ||
            !['hour', 'day', 'month'].contains(entry['unit']) ||
            entry['rate_yen'] is! int ||
            (entry['rate_yen'] as int) < 0 ||
            entry['quantity'] != null &&
                (entry['quantity'] is! num ||
                    !(entry['quantity'] as num).isFinite ||
                    (entry['quantity'] as num) < 0) ||
            entry['amount_yen'] != null &&
                (entry['amount_yen'] is! int ||
                    (entry['amount_yen'] as int) < 0) ||
            !_commonItemMonthMatches(entry, raw['month'] as String)) {
          throw StateError('Company common item unavailable');
        }
        commonItems.add(Map.unmodifiable(Map<String, dynamic>.from(entry)));
      }
      commonSource = jsonEncode(common['source']);
    }
    return PayrollUnitConditions(
      supportsDayBasis: raw['day_basis_contract_version'] == 1,
      supportsNightDailyBasis: raw['night_daily_basis_contract_version'] == 1,
      version: raw['version'] as int,
      month: raw['month'] as String,
      canEdit: raw['can_edit'] == true,
      items: List.unmodifiable(items),
      companyCommonItems: List.unmodifiable(commonItems),
      companyCommonSourceJson: commonSource,
      companyCommonHistoryMissing:
          common is Map && common['history_missing'] == true,
      companyCommonFrozen: common is Map && common['frozen'] == true,
      companyCommonResolution: common is Map && common['resolution'] != null
          ? CompanyCommonCalculationResolution.parse(common['resolution'])
          : null,
    );
  }

  // The confirmed checkout aggregate predates quantity_month. Its immutable
  // work dates already bind each receipt to the requested month. Accept only
  // that exact legacy shape; keep the original source JSON for save CAS.
  static bool _commonItemMonthMatches(Map entry, String month) {
    if (entry.containsKey('quantity_month')) {
      return entry['quantity_month'] == month;
    }
    if (entry['origin'] != 'company_common' ||
        entry['source'] != 'confirmed_checkout_receipt' ||
        !['day', 'hour'].contains(entry['unit']) ||
        entry['registration_version'] is! int ||
        (entry['registration_version'] as int) < 1 ||
        !RegExp(r'^[0-9]{4}-(0[1-9]|1[0-2])-01$').hasMatch(month) ||
        month.startsWith('0000-')) {
      return false;
    }
    final dates = entry['work_dates'];
    if (dates is! List || dates.isEmpty || dates.length > 31) {
      return false;
    }
    final seen = <String>{};
    for (final date in dates) {
      if (date is! String ||
          !seen.add(date) ||
          !RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(date) ||
          !date.startsWith(month.substring(0, 8))) {
        return false;
      }
      final parsed = DateTime.tryParse(date);
      if (parsed == null ||
          parsed.year != int.parse(date.substring(0, 4)) ||
          parsed.month != int.parse(date.substring(5, 7)) ||
          parsed.day != int.parse(date.substring(8, 10))) {
        return false;
      }
    }
    return true;
  }
}

class PayrollUnitConditionsRepository {
  PayrollUnitConditionsRepository(
    SupabaseClient client, {
    Future<dynamic> Function(String, Map<String, dynamic>)? rpc,
  }) : _rpc = rpc,
       _client = client,
       _actor = (() => client.auth.currentUser?.id);
  @visibleForTesting
  PayrollUnitConditionsRepository.forTesting(this._client, this._actor)
    : _rpc = null;
  final Future<dynamic> Function(String, Map<String, dynamic>)? _rpc;
  final SupabaseClient _client;
  final Expando<CommonAllowanceOverrideGateway> _proofGateways = Expando();
  CommonAllowanceOverrideGateway commonOverridesWithAccess(
    CommonAllowanceEntryAccess access,
  ) => _proofGateways[access] ??= SupabaseCommonAllowanceOverrideRepository(
    _client,
    entryAccess: access,
  );

  final String? Function() _actor;
  Future<bool> available() async {
    try {
      return await _client.rpc('payroll_unit_conditions_contract_version') == 1;
    } catch (_) {
      return false;
    }
  }

  Future<PayrollUnitConditions> load(
    String companyId,
    String workerId,
    String month,
  ) async {
    final actor = _actor();
    if (actor == null) throw StateError('Session unavailable');
    final raw = await _client.rpc(
      'payroll_unit_conditions',
      params: {
        'p_company_id': companyId,
        'p_worker_id': workerId,
        'p_month': month,
      },
    );
    if (_actor() != actor) {
      throw StateError('Session changed');
    }
    final value = PayrollUnitConditions.fromJson(raw);
    if (value.month != month) throw StateError('Payroll month changed');
    return value;
  }

  Future<PayrollUnitConditions> saveCommonHours(
    String companyId,
    String workerId,
    PayrollUnitConditions current,
    Map<String, String> hours,
  ) async {
    final actor = _actor();
    if (actor == null ||
        !current.canEdit ||
        current.companyCommonSourceJson == null ||
        hours.isEmpty) {
      throw StateError('Company common edit unavailable');
    }
    final known = current.companyCommonItems
        .where((x) => x['unit'] == 'hour')
        .map((x) => x['id'])
        .toSet();
    for (final entry in hours.entries) {
      if (!known.contains(entry.key) ||
          !RegExp(r'^\d+(\.\d{1,4})?$').hasMatch(entry.value) ||
          num.parse(entry.value) > 99999999) {
        throw const FormatException('時間数を0以上の数値で入力してください');
      }
    }
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) throw StateError('Session unavailable');
    var revoked = false;
    final subscription = _client.auth.onAuthStateChange.listen(
      (event) {
        if (event.session?.accessToken != token ||
            event.session?.user.id != actor) {
          revoked = true;
        }
      },
      onError: (Object _) {
        revoked = true;
      },
    );
    try {
      final parameters = <String, dynamic>{
        'p_company_id': companyId,
        'p_worker_id': workerId,
        'p_month': current.month,
        'p_expected_source': jsonDecode(current.companyCommonSourceJson!),
        'p_hours': [
          for (final entry in hours.entries)
            {'id': entry.key, 'quantity': entry.value},
        ],
      };
      final raw = _rpc == null
          ? await _client
                .rpc('save_payroll_common_hours', params: parameters)
                .setHeader('Authorization', 'Bearer $token')
          : await _rpc('save_payroll_common_hours', parameters);
      if (revoked ||
          _actor() != actor ||
          _client.auth.currentSession?.accessToken != token) {
        throw StateError('Session changed');
      }
      final value = PayrollUnitConditions.fromJson(raw);
      if (value.month != current.month) {
        throw StateError('Payroll month changed');
      }
      return value;
    } finally {
      await subscription.cancel();
    }
  }

  Future<PayrollUnitConditions> save(
    String companyId,
    String workerId,
    PayrollUnitConditions current,
    List<PayrollUnitItemDraft> items,
  ) async {
    final actor = _actor();
    if (actor == null || !current.canEdit) {
      throw StateError('Payroll edit unavailable');
    }
    if (!current.supportsDayBasis &&
        items.any(
          (item) => item.includePaidLeave || item.includeInOvertimeBase,
        )) {
      throw StateError('日額手当の計算設定は更新後に利用できます');
    }
    if (!current.supportsNightDailyBasis &&
        items.any((item) => item.includeInNightDailyBase)) {
      throw StateError('夜勤日給の計算設定は更新後に利用できます');
    }
    final parameters = <String, dynamic>{
      'p_company_id': companyId,
      'p_worker_id': workerId,
      'p_month': current.month,
      'p_expected_version': current.version,
      'p_items': [
        for (final item in items)
          {
            'id': item.id.startsWith('new-unit-item-') ? null : item.id,
            'section': item.section.name,
            'unit': item.unit.name,
            'name': item.name,
            'rate_yen': int.parse(item.rate),
            'source': item.source,
            if (current.supportsDayBasis &&
                item.unit == PayrollItemUnit.day &&
                item.section == PayrollItemSection.earning)
              'include_paid_leave': item.includePaidLeave,
            if (current.supportsDayBasis &&
                item.unit == PayrollItemUnit.day &&
                item.section == PayrollItemSection.earning)
              'include_in_overtime_base': item.includeInOvertimeBase,
            if (current.supportsNightDailyBasis &&
                item.unit == PayrollItemUnit.day &&
                item.section == PayrollItemSection.earning)
              'include_in_night_daily_base': item.includeInNightDailyBase,
            'quantity': item.quantity.isEmpty ? null : item.quantity,
          },
      ],
    };
    final raw = _rpc == null
        ? await _client.rpc('save_payroll_unit_conditions', params: parameters)
        : await _rpc('save_payroll_unit_conditions', parameters);
    if (_actor() != actor) {
      throw StateError('Session changed');
    }
    final value = PayrollUnitConditions.fromJson(raw);
    if (value.month != current.month) throw StateError('Payroll month changed');
    if (current.supportsDayBasis || current.supportsNightDailyBasis) {
      if (current.supportsDayBasis && !value.supportsDayBasis) {
        throw StateError('日額手当の保存結果を確認できません');
      }
      if (current.supportsNightDailyBasis && !value.supportsNightDailyBasis) {
        throw StateError('夜勤日給の保存結果を確認できません');
      }
      for (final item in items) {
        final saved = value.items
            .where(
              (row) =>
                  row.name == item.name &&
                  row.unit == item.unit &&
                  row.section == item.section,
            )
            .toList();
        if (saved.length != 1 ||
            saved.single.includePaidLeave != item.includePaidLeave ||
            saved.single.includeInOvertimeBase != item.includeInOvertimeBase ||
            (current.supportsNightDailyBasis &&
                saved.single.includeInNightDailyBase !=
                    item.includeInNightDailyBase)) {
          throw StateError('日額手当の保存結果を確認できません');
        }
      }
    }
    return value;
  }
}

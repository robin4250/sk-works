import 'payroll_formula_repository85.dart';
import 'resident_tax_capability.dart';
import 'resident_tax_repository.dart';
import 'payroll_unit_conditions_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';

class IndividualPayrollWorker {
  const IndividualPayrollWorker({required this.id, required this.name});
  final String id;
  final String name;
}

class IndividualPayrollWorkspace {
  const IndividualPayrollWorkspace({
    required this.canView,
    required this.canEdit,
    required this.isAdmin,
    required this.workers,
    this.companyId,
  });

  final bool canView;
  final bool canEdit;
  final bool isAdmin;
  final List<IndividualPayrollWorker> workers;
  final String? companyId;
}

class IndividualPayrollSetting {
  const IndividualPayrollSetting({
    required this.workerId,
    required this.values,
    this.updatedAt,
  });

  final String workerId;
  final Map<String, dynamic> values;
  final DateTime? updatedAt;

  num amount(String key) => (values[key] as num?) ?? 0;
  String text(String key) => values[key]?.toString() ?? '';
}

class IndividualPayrollSettingsRepository {
  IndividualPayrollSettingsRepository._(this._client);

  IndividualPayrollSettingsRepository.forTesting(this._client);

  final SupabaseClient _client;
  bool _usesCardGrantContract = false;
  String Function()? _entryAccess;
  final _settingBaselines = <String, (bool, String?)>{};

  void bindSecondaryEntry(String Function() access) => _entryAccess = access;

  // Keep the page's proof-bound gateways stable across draft/footer rebuilds.
  // Recreating this repository makes the embedded allowance panel reload and
  // discard its input even though the employee, month and session are unchanged.
  late final PayrollUnitConditionsRepository _unitConditions =
      PayrollUnitConditionsRepository(_client, rpc: conditionRpc);
  PayrollUnitConditionsRepository get unitConditions => _unitConditions;

  // The deduction panel rebuilds when resident-tax busy state changes.
  // Keep its reader stable so that rebuild does not start another load and
  // toggle the insurance entry between enabled and disabled indefinitely.
  late final ResidentTaxRepository _residentTax = SupabaseResidentTaxRepository(
    rpc: conditionRpc,
    resolveCompany: (worker) async {
      final company = await _resolveWorkerCompany(worker);
      if (company == null) throw StateError('会社情報を確認できません');
      return company;
    },
  );

  ResidentTaxRepository get residentTax => _residentTax;

  late final PayrollFormulaRepository85 formula85 = PayrollFormulaRepository85(
    rpc: conditionRpc,
    actor: () => _client.auth.currentUser?.id,
    sessionId: () {
      final session = _client.auth.currentSession;
      return session == null || session.isExpired
          ? null
          : payrollFormulaSessionId85(session.accessToken);
    },
  );

  Future<dynamic> conditionRpc(String name, Map<String, dynamic> params) async {
    // New month-policy writes always require the proof-bound card dispatcher,
    // including owners. Never downgrade them to the historical direct RPC.
    if (name == 'save_payroll_formula85' && !_usesCardGrantContract) {
      throw StateError('第2パスワードで給与設定を開き直してください');
    }
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) throw StateError('ログイン状態を確認できません');
    final operation = const {
      'save_worker_payroll_tax_conditions': 'tax',
      'save_payroll_unit_conditions': 'unit',
      'save_payroll_formula85': 'formula85',
      'save_worker_resident_tax_schedule': 'resident',
    }[name];
    Object? result;
    if (_usesCardGrantContract && name == 'save_payroll_common_hours') {
      final access = _entryAccess?.call();
      if (access == null || access.isEmpty) {
        throw StateError('第2パスワードで給与設定を開き直してください');
      }
      result = await _client.rpc(
        'save_individual_payroll_common_hours_with_access',
        params: {...params, 'p_access': access},
      );
    } else if (_usesCardGrantContract && operation != null) {
      final access = _entryAccess?.call();
      if (access == null || access.isEmpty) {
        throw StateError('第2パスワードで給与設定を開き直してください');
      }
      result = await _client.rpc(
        'save_individual_payroll_condition_with_access',
        params: {
          'p_company_id': params['p_company_id'],
          'p_worker_id': params['p_worker_id'],
          'p_operation': operation,
          'p_values': {...params}
            ..remove('p_company_id')
            ..remove('p_worker_id'),
          'p_access': access,
        },
      );
    } else {
      result = await _client.rpc(name, params: params);
    }
    if (_client.auth.currentSession?.accessToken != token) {
      throw StateError('Session changed');
    }
    return result;
  }

  static IndividualPayrollSettingsRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return IndividualPayrollSettingsRepository._(client);
  }

  Future<ResidentTaxCapability> residentTaxCapability() =>
      readResidentTaxCapability(
        () => _client.rpc('resident_tax_schedule_contract_version'),
      );

  Future<bool> supportsPaidLeaveWages() async {
    try {
      return await _client.rpc('paid_leave_wage_contract_version') == 1;
    } catch (_) {
      // Older servers and failed reads must never be presented as active.
      return false;
    }
  }

  Future<IndividualPayrollWorkspace> loadWorkspace() async {
    final session = _client.auth.currentSession;
    Object? raw;
    try {
      raw = await _client.rpc('individual_payroll_settings_workspace');
      if (raw is! Map || raw['contract_version'] != 2) {
        throw StateError('給与設定の利用権限を確認できません');
      }
      _usesCardGrantContract = true;
    } on PostgrestException catch (error) {
      // Legacy servers keep their existing payroll authorization. Never fall
      // back on denied access, connectivity failures, or malformed responses.
      if (error.code != 'PGRST202' && error.code != '42883') rethrow;
      _usesCardGrantContract = false;
      raw = await _client.rpc('payroll_workspace');
    }
    if (_client.auth.currentSession?.accessToken != session?.accessToken) {
      throw StateError('ログイン状態が変わりました。画面を開き直してください');
    }
    final value = raw is Map
        ? Map<String, dynamic>.from(raw)
        : const <String, dynamic>{};
    final permissions = value['permissions'] is Map
        ? Map<String, dynamic>.from(value['permissions'] as Map)
        : const <String, dynamic>{};
    final workersRaw = value['workers'] is List
        ? value['workers'] as List<dynamic>
        : const <dynamic>[];

    return IndividualPayrollWorkspace(
      canView: permissions['view'] == true,
      canEdit: permissions['edit'] == true,
      isAdmin: permissions['admin'] == true,
      companyId: value['company_id'] is String
          ? value['company_id'] as String
          : null,
      workers: [
        for (final rawWorker in workersRaw)
          if (rawWorker is Map)
            IndividualPayrollWorker(
              id: rawWorker['id']?.toString() ?? '',
              name: rawWorker['name']?.toString() ?? '',
            ),
      ].where((item) => item.id.isNotEmpty).toList(growable: false),
    );
  }

  Future<IndividualPayrollSetting> loadSetting(String workerId) async {
    final rows = await _client
        .from('worker_payroll_settings')
        .select()
        .eq('worker_id', workerId)
        .limit(1);
    if (rows.isEmpty) {
      _settingBaselines[workerId] = (false, null);
      // Older payroll_workspace responses do not include company_id. Resolve
      // the selected worker through the existing RLS-protected worker table,
      // including workers whose salary settings have not been saved yet.
      final companyId = await _resolveWorkerCompany(workerId);
      return IndividualPayrollSetting(
        workerId: workerId,
        values: {if (companyId != null) 'company_id': companyId},
      );
    }
    final row = Map<String, dynamic>.from(rows.first);
    _settingBaselines[workerId] = (true, row['updated_at'] as String?);
    return IndividualPayrollSetting(
      workerId: workerId,
      values: row,
      updatedAt: DateTime.tryParse(
        row['updated_at']?.toString() ?? '',
      )?.toLocal(),
    );
  }

  Future<Map<String, dynamic>?> loadMonthlyDeductionStatement(
    String companyId,
    String workerId,
    String month,
  ) async {
    final actor = _client.auth.currentUser?.id;
    if (actor == null) return null;
    if (_usesCardGrantContract) {
      final token = _client.auth.currentSession?.accessToken;
      final raw = await _client.rpc(
        'individual_payroll_setting_deductions',
        params: {
          'p_company_id': companyId,
          'p_worker_id': workerId,
          'p_month': month,
        },
      );
      if (_client.auth.currentSession?.accessToken != token) {
        throw StateError('Session changed');
      }
      if (raw == null) return null;
      if (raw is! Map ||
          raw['contract_version'] != 2 ||
          raw['company_id'] != companyId ||
          raw['worker_id'] != workerId ||
          raw['period_start'] != month ||
          raw['detail'] is! Map) {
        throw StateError('給与控除の対象が一致しません');
      }
      return Map<String, dynamic>.from(raw);
    }
    final rows = await _client
        .from('payroll_statements')
        .select('company_id,worker_id,period_start,detail,calculation_blocked')
        .eq('company_id', companyId)
        .eq('worker_id', workerId)
        .eq('period_start', month)
        .limit(2);
    if (_client.auth.currentUser?.id != actor) {
      throw StateError('Session changed');
    }
    if (rows.isEmpty) return null;
    if (rows.length != 1 ||
        rows.first['company_id'] != companyId ||
        rows.first['worker_id'] != workerId ||
        rows.first['period_start'] != month) {
      throw StateError('給与明細の対象が一致しません');
    }
    return Map<String, dynamic>.from(rows.first);
  }

  Future<String?> _resolveWorkerCompany(String workerId) async {
    if (_usesCardGrantContract) {
      final raw = await _client.rpc(
        'individual_payroll_setting_target_company',
        params: {'p_worker_id': workerId},
      );
      if (raw is! String || raw.isEmpty) {
        throw StateError('会社情報を確認できません');
      }
      return raw;
    }
    final worker = await _client
        .from('workers')
        .select('company_id')
        .eq('id', workerId)
        .maybeSingle();
    return worker?['company_id'] as String?;
  }

  Future<void> saveSetting({
    required String workerId,
    required Map<String, dynamic> values,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('ログインが必要です');

    final actor = user.id;
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) throw StateError('ログインが必要です');
    final companyId = await _resolveWorkerCompany(workerId);
    if (_client.auth.currentUser?.id != actor ||
        _client.auth.currentSession?.accessToken != token) {
      throw StateError('ログイン状態が変わりました。画面を開き直してください');
    }
    if (companyId == null || companyId.isEmpty) {
      throw StateError('会社情報を確認できません');
    }

    if (_usesCardGrantContract) {
      final baseline = _settingBaselines[workerId];
      final entry = _entryAccess;
      if (baseline == null || entry == null) {
        throw StateError('設定と第2認証を確認するため画面を開き直してください');
      }
      // The opaque page proof is sent only to its scoped backend writer. It is
      // never stored in worker values or downgraded to a direct table write.
      final result = await _client
          .rpc(
            'save_individual_payroll_setting_with_access',
            params: {
              'p_company_id': companyId,
              'p_worker_id': workerId,
              'p_values': values,
              'p_expected_exists': baseline.$1,
              'p_expected_updated_at': baseline.$2,
              'p_access': entry(),
            },
          )
          .setHeader('Authorization', 'Bearer $token');
      if (_client.auth.currentSession?.accessToken != token ||
          !individualPayrollSettingWriteReceiptMatches(
            result,
            companyId: companyId,
            workerId: workerId,
            actorId: actor,
            values: values,
          )) {
        throw StateError('保存結果を確認できません。再読み込みしてください');
      }
      final saved = (result as Map)['setting'] as Map;
      _settingBaselines[workerId] = (true, saved['updated_at'] as String);
      return;
    }
    await _client
        .from('worker_payroll_settings')
        .upsert({
          ...values,
          'worker_id': workerId,
          'company_id': companyId,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'worker_id')
        .setHeader('Authorization', 'Bearer $token');
    if (_client.auth.currentSession?.accessToken != token) {
      throw StateError('保存後にログイン状態が変わりました。再読み込みしてください');
    }
  }
}

/// A successful response must bind the exact target and values; a mere HTTP 200
/// or a receipt from another worker never clears the unsaved form.
bool individualPayrollSettingWriteReceiptMatches(
  Object? raw, {
  required String companyId,
  required String workerId,
  required String actorId,
  required Map<String, dynamic> values,
}) {
  if (raw is! Map ||
      raw['contract_version'] != 2 ||
      raw['company_id'] != companyId ||
      raw['worker_id'] != workerId ||
      raw['actor_id'] != actorId ||
      raw['setting'] is! Map) {
    return false;
  }
  final setting = raw['setting'] as Map;
  final stamp = setting['updated_at'];
  return setting['company_id'] == companyId &&
      setting['worker_id'] == workerId &&
      stamp is String &&
      DateTime.tryParse(stamp) != null &&
      values.entries.every((e) => _sameSettingValue(setting[e.key], e.value));
}

bool _sameSettingValue(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        b.keys.every(
          (key) => a.containsKey(key) && _sameSettingValue(a[key], b[key]),
        );
  }
  if (a is List && b is List) {
    return a.length == b.length &&
        List.generate(
          a.length,
          (i) => _sameSettingValue(a[i], b[i]),
        ).every((v) => v);
  }
  return a == b;
}

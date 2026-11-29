import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import 'product_modules.dart';

class CompanyModuleSettingsRepository {
  CompanyModuleSettingsRepository._(this._client);
  CompanyModuleSettingsRepository.forClient(this._client);

  final SupabaseClient _client;

  static CompanyModuleSettingsRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return CompanyModuleSettingsRepository._(client);
  }

  Future<({String companyId, String role})> _membership() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('SKOへのログインが必要です。');

    final rows = await _client
        .from('company_members')
        .select('company_id, role')
        .eq('user_id', user.id)
        .limit(1);
    if (rows.isEmpty) throw StateError('会社情報が見つかりません。');

    return (
      companyId: rows.first['company_id'] as String,
      role: rows.first['role']?.toString() ?? 'viewer',
    );
  }

  /// One fresh snapshot for both home sections; no cross-session grant cache.
  Future<({Map<String, bool> optional, Map<String, bool> subAdmin})>
  loadHomeStates() async {
    final session = _client.auth.currentSession;
    final membership = await _membership();
    if (session == null ||
        _client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('ログイン状態が変わりました。開き直してください。');
    }
    final rows = await _client
        .from('company_module_settings')
        .select('module_key, is_enabled')
        .eq('company_id', membership.companyId)
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('ログイン状態が変わりました。開き直してください。');
    }
    final values = List<Map<String, dynamic>>.from(rows);
    return (
      optional: _optionalStates(values),
      subAdmin: _subAdminStates(values),
    );
  }

  Future<Map<String, bool>> loadOptionalModuleStates() async =>
      (await loadHomeStates()).optional;

  static Map<String, bool> _optionalStates(List<Map<String, dynamic>> rows) {
    final states = <String, bool>{
      for (final module in ProductModules.optional) module.key: true,
    };

    for (final row in rows) {
      final key = row['module_key']?.toString();
      if (key != null && states.containsKey(key)) {
        states[key] = row['is_enabled'] == true;
      }
    }
    return states;
  }

  static const subAdminHomeKeys = <String>{
    'people',
    'company_deliveries',
    'vehicle_routes',
    'employee_register',
    'approvals',
    'documents',
    'employee_qualifications',
    'signatures',
  };

  static String _subAdminKey(String key) => 'subadmin_home:$key';

  Future<Map<String, bool>> loadSubAdminHomeStates() async =>
      (await loadHomeStates()).subAdmin;

  static Map<String, bool> _subAdminStates(List<Map<String, dynamic>> rows) {
    final states = <String, bool>{
      for (final key in subAdminHomeKeys) key: false,
    };

    for (final row in rows) {
      final rawKey = row['module_key']?.toString() ?? '';
      if (!rawKey.startsWith('subadmin_home:')) continue;
      final key = rawKey.substring('subadmin_home:'.length);
      if (states.containsKey(key)) {
        states[key] = row['is_enabled'] == true;
      }
    }
    return states;
  }

  Future<void> setSubAdminHomeEnabled(String key, bool enabled) async {
    if (!subAdminHomeKeys.contains(key)) {
      throw ArgumentError.value(key, 'key', 'Unknown sub-admin home action');
    }

    final membership = await _membership();
    if (membership.role != 'owner' && membership.role != 'admin') {
      throw StateError('サブ管理者の表示設定は管理者のみ変更できます。');
    }
    final user = _client.auth.currentUser!;

    await _client.from('company_module_settings').upsert({
      'company_id': membership.companyId,
      'module_key': _subAdminKey(key),
      'is_enabled': enabled,
      'updated_by': user.id,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<bool> canManage() async {
    final membership = await _membership();
    return membership.role == 'owner' || membership.role == 'admin';
  }

  Future<void> setEnabled(String moduleKey, bool enabled) async {
    if (!ProductModules.optional.any((module) => module.key == moduleKey)) {
      throw ArgumentError.value(
        moduleKey,
        'moduleKey',
        'Unknown optional module',
      );
    }

    final membership = await _membership();
    if (membership.role != 'owner' && membership.role != 'admin') {
      throw StateError('モジュール設定はオーナーまたは管理者のみ変更できます。');
    }
    final user = _client.auth.currentUser!;

    await _client.from('company_module_settings').upsert({
      'company_id': membership.companyId,
      'module_key': moduleKey,
      'is_enabled': enabled,
      'updated_by': user.id,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}

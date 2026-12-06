import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import 'member_card_permission.dart';

export 'member_card_permission.dart';

class MemberPermissionRecord {
  const MemberPermissionRecord({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.permissions,
    this.taxRates = MemberCardAccess.none,
    this.cardGrantSnapshot,
    this.cardGrants = const {},
  });

  final String userId;
  final String displayName;
  final String role;
  final Map<String, bool> permissions;
  final MemberCardAccess taxRates;
  final MemberCardGrantSnapshot? cardGrantSnapshot;
  final Map<String, MemberCardAccess> cardGrants;

  MemberPermissionRecord copyWith({
    String? role,
    Map<String, bool>? permissions,
    MemberCardAccess? taxRates,
    MemberCardGrantSnapshot? cardGrantSnapshot,
    Map<String, MemberCardAccess>? cardGrants,
  }) {
    return MemberPermissionRecord(
      userId: userId,
      displayName: displayName,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      taxRates: taxRates ?? this.taxRates,
      cardGrantSnapshot: cardGrantSnapshot ?? this.cardGrantSnapshot,
      cardGrants: Map.unmodifiable(cardGrants ?? this.cardGrants),
    );
  }
}

class ApprovalAssigneeRecord {
  const ApprovalAssigneeRecord({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.isAssignee,
  });

  final String userId;
  final String displayName;
  final String role;
  final bool isAssignee;
}

class MemberPermissionRepository {
  MemberPermissionRepository._(this._client);

  MemberPermissionRepository.forTesting(this._client);

  final SupabaseClient _client;

  static MemberPermissionRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return MemberPermissionRepository._(client);
  }

  Future<List<MemberPermissionRecord>> loadAll() async {
    final values = await Future.wait([
      _client.rpc('company_member_permission_rows'),
      _client.rpc('company_payroll_adjustment_permission_rows'),
      _client.rpc('company_member_vehicle_route_permission_rows'),
    ]);

    final rows = values[0] as List<dynamic>;
    final adjustmentRows = values[1] as List<dynamic>;
    final vehicleRouteRows = values[2] as List<dynamic>;
    final adjustmentsByUser = <String, Map<String, dynamic>>{
      for (final raw in adjustmentRows)
        if ((raw as Map)['user_id'] != null)
          raw['user_id'].toString(): Map<String, dynamic>.from(raw),
    };
    final vehicleRoutesByUser = <String, Map<String, dynamic>>{
      for (final raw in vehicleRouteRows)
        if ((raw as Map)['user_id'] != null)
          raw['user_id'].toString(): Map<String, dynamic>.from(raw),
    };

    final records = <MemberPermissionRecord>[];
    for (final raw in rows) {
      final row = Map<String, dynamic>.from(raw as Map);
      final userId = row['user_id']?.toString() ?? '';
      final adjustment = adjustmentsByUser[userId] ?? const <String, dynamic>{};
      final vehicleRoute =
          vehicleRoutesByUser[userId] ?? const <String, dynamic>{};

      records.add(
        MemberPermissionRecord(
          userId: userId,
          displayName:
              row['display_name']?.toString() ??
              SkoLanguageController.tr('SKOユーザー'),
          role: row['role']?.toString() == 'employee'
              ? 'worker'
              : row['role']?.toString() ?? 'viewer',
          permissions: {
            'can_approve_daily_report_edits':
                row['can_approve_daily_report_edits'] == true,
            'can_manage_attendance': row['can_manage_attendance'] == true,
            'can_manage_people': row['can_manage_people'] == true,
            'can_view_invoices': row['can_view_invoices'] == true,
            'can_manage_invoices': row['can_manage_invoices'] == true,
            'can_view_admin_site_data': row['can_view_admin_site_data'] == true,
            'can_manage_admin_site_data':
                row['can_manage_admin_site_data'] == true,
            'can_manage_payroll': row['can_manage_payroll'] == true,
            'can_manage_partner_chat': row['can_manage_partner_chat'] == true,
            'can_manage_vehicles': vehicleRoute['can_manage_vehicles'] == true,
            'can_manage_routes': vehicleRoute['can_manage_routes'] == true,
            'can_view_payroll_adjustments': adjustment['can_view'] == true,
            'can_manage_payroll_adjustments': adjustment['can_manage'] == true,
          },
        ),
      );
    }

    return records;
  }

  Future<List<ApprovalAssigneeRecord>> loadApprovalAssignees() async {
    final rows = await _client.rpc('company_approval_assignee_rows');
    return [
      for (final raw in (rows as List<dynamic>))
        ApprovalAssigneeRecord(
          userId: (raw as Map)['user_id']?.toString() ?? '',
          displayName:
              raw['display_name']?.toString() ??
              SkoLanguageController.tr('SKOユーザー'),
          role: raw['role']?.toString() ?? 'manager',
          isAssignee: raw['is_assignee'] == true,
        ),
    ];
  }

  Future<void> setApprovalAssignee({
    required String userId,
    required bool enabled,
  }) async {
    await _client.rpc(
      'set_company_approval_assignee',
      params: {'p_user_id': userId, 'p_enabled': enabled},
    );
  }

  Future<MemberCardAccess> readTaxRateCardAccess(String userId) async {
    final value = await _client.rpc(
      'read_member_tax_rate_card_access',
      params: {'p_user_id': userId},
    );
    return MemberCardAccess.values.byName(value as String);
  }

  Future<MemberCardGrantSnapshot> readCardGrants(String userId) async {
    final session = _client.auth.currentSession;
    if (session == null) throw StateError('ログインが必要です');
    final value = await _client
        .rpc('read_member_card_grants', params: {'p_user_id': userId})
        .setHeader('x-sko-card-contract', '142')
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('ログイン状態が変わりました。画面を開き直してください');
    }
    return MemberCardGrantSnapshot.fromJson(value, userId: userId);
  }

  Future<void> save(MemberPermissionRecord record) async {
    final snapshot = record.cardGrantSnapshot;
    if (snapshot != null) {
      final session = _client.auth.currentSession;
      if (session == null) throw StateError('ログインが必要です');
      if (record.userId != snapshot.userId ||
          record.cardGrants.keys
              .toSet()
              .difference(snapshot.cards.keys.toSet())
              .isNotEmpty ||
          snapshot.cards.keys
              .toSet()
              .difference(record.cardGrants.keys.toSet())
              .isNotEmpty ||
          (record.role == 'worker' &&
              record.cardGrants.values.any(
                (v) => v != MemberCardAccess.none,
              ))) {
        throw StateError('カードの権限が対象者と一致しません。');
      }
      final raw = await _client
          .rpc(
            'save_member_card_grants',
            params: {
              'p_company_id': snapshot.companyId,
              'p_user_id': record.userId,
              'p_role': record.role,
              'p_expected_role': snapshot.role,
              'p_expected_revision': snapshot.revision,
              'p_expected_cards': {
                for (final e in snapshot.cards.entries) e.key: e.value.name,
              },
              'p_cards': {
                for (final e in record.cardGrants.entries) e.key: e.value.name,
              },
            },
          )
          .setHeader('x-sko-card-contract', '142')
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
      if (_client.auth.currentSession?.accessToken != session.accessToken) {
        throw StateError('ログイン状態が変わりました。画面を開き直してください');
      }
      final result = MemberCardGrantSnapshot.fromJson(
        raw,
        userId: record.userId,
      );
      if (result.companyId != snapshot.companyId ||
          result.role != record.role ||
          result.revision != snapshot.revision + 1 ||
          result.cards.length != record.cardGrants.length ||
          record.cardGrants.entries.any(
            (e) => result.cards[e.key] != e.value,
          )) {
        throw StateError('保存結果を確認できません。再読み込みしてください。');
      }
      return;
    }

    final payrollAdjustments =
        record.permissions['can_manage_payroll_adjustments'] == true
        ? MemberCardAccess.edit
        : record.permissions['can_view_payroll_adjustments'] == true
        ? MemberCardAccess.read
        : MemberCardAccess.none;
    await _client.rpc(
      'save_member_card_access',
      params: {
        'p_user_id': record.userId,
        'p_role': record.role,
        'p_feature_permissions': record.permissions,
        'p_tax_rates': record.taxRates.name,
        'p_payroll_adjustments': payrollAdjustments.name,
      },
    );
  }
}

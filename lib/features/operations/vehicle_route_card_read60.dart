import 'package:supabase_flutter/supabase_flutter.dart';

/// Separates the ordinary selection/history DTO from management-only fields.
/// Missing endpoints are the only legacy fallback; denied reads never fallback.
class VehicleRouteCardRead60 {
  const VehicleRouteCardRead60(this.client, {this.companyId});
  final SupabaseClient client;
  final String? companyId;
  Future<String> _company(String actor, String token) async {
    final rows = await client
        .from('company_members')
        .select('company_id')
        .eq('user_id', actor)
        .isFilter('employment_ended_at', null)
        .limit(2)
        .setHeader('Authorization', 'Bearer $token');
    if (client.auth.currentSession?.accessToken != token ||
        rows.length != 1 ||
        rows.single['company_id'] is! String) {
      throw StateError('会社を1つ選択してください');
    }
    final current = rows.single['company_id'] as String;
    if (companyId != null && current != companyId) {
      throw StateError('選択中の会社が変わりました');
    }
    return current;
  }

  Future<Map<String, dynamic>?> workspace({required bool operational}) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください');
    }
    final company = await _company(session.user.id, session.accessToken);
    Object? raw;
    try {
      raw = await client
          .rpc(
            operational
                ? 'vehicle_route_operational_workspace61'
                : 'vehicle_route_management_workspace61',
            params: {'p_company_id': company},
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
    } on PostgrestException catch (error) {
      if (client.auth.currentSession?.accessToken != session.accessToken) {
        throw StateError('ログイン状態が変わりました');
      }
      if (error.code == 'PGRST202' || error.code == '42883') return null;
      rethrow;
    }
    if (client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('ログイン状態が変わりました');
    }
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['user_id'] != session.user.id ||
        raw['company_id'] != company ||
        raw['personal_selection'] != operational ||
        !['read', 'edit'].contains(raw['access']) ||
        raw['vehicles'] is! List ||
        raw['routes'] is! List) {
      throw StateError('車両・ルートの権限応答を確認できません');
    }
    if (operational) {
      for (final row in raw['vehicles'] as List) {
        if (row is! Map ||
            row.keys.any(
              (key) => ![
                'id',
                'display_name',
                'registration_number',
                'odometer_km',
                'is_active',
              ].contains(key),
            )) {
          throw StateError('通常車両の応答を確認できません');
        }
      }
      for (final row in raw['routes'] as List) {
        if (row is! Map ||
            row.keys.any(
              (key) => ![
                'id',
                'route_name',
                'is_active',
                'route_stops',
              ].contains(key),
            )) {
          throw StateError('通常ルートの応答を確認できません');
        }
      }
    }
    return Map<String, dynamic>.from(raw);
  }

  Future<Map<String, dynamic>?> selection() async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください');
    }
    final company = await _company(session.user.id, session.accessToken);
    Object? raw;
    try {
      raw = await client
          .rpc(
            'my_vehicle_route_selection61',
            params: {'p_company_id': company},
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
    } on PostgrestException catch (error) {
      if (client.auth.currentSession?.accessToken != session.accessToken) {
        throw StateError('ログイン状態が変わりました');
      }
      if (error.code == 'PGRST202' || error.code == '42883') return null;
      rethrow;
    }
    if (client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('ログイン状態が変わりました');
    }
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['user_id'] != session.user.id ||
        raw['company_id'] != company ||
        raw['selection'] is! Map) {
      throw StateError('選択中の車両・ルートを確認できません');
    }
    return Map<String, dynamic>.from(raw['selection'] as Map);
  }
}

import 'dart:convert';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'vehicle_route_card_read60.dart';

/// Keeps the exact rendered CAS baseline and an unresolved idempotent operation.
/// A permission refresh never silently replaces an open form's baseline.
class VehicleRouteCardWrite60 {
  VehicleRouteCardWrite60(this.client, {this.companyId});
  final SupabaseClient client;
  final String? companyId;
  final Map<String, Object?> _snapshots = {};
  String? _actorToken;
  Map<String, dynamic>? _pending;

  void capture(Map<String, dynamic> workspace, String kind) {
    _checkSession();
    final rows = workspace[kind == 'vehicle' ? 'vehicles' : 'routes'] as List;
    for (final row in rows) {
      if (row is! Map || row['id'] is! String || row['_snapshot'] is! Map) {
        throw StateError('編集前の車両・ルート情報を確認できません');
      }
      _snapshots['$kind:${row['id']}'] = jsonDecode(
        jsonEncode(row['_snapshot']),
      );
    }
  }

  String _checkSession() {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください');
    }
    if (_actorToken != null && _actorToken != session.accessToken) {
      _snapshots.clear();
      _pending = null;
    }
    return _actorToken = session.accessToken;
  }

  static String _id() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<String> save(
    String kind,
    String? id,
    Map<String, dynamic> values, {
    List<Map<String, Object?>>? stops,
  }) async {
    final token = _checkSession();
    final user = client.auth.currentUser!.id;
    final workspace = await VehicleRouteCardRead60(
      client,
      companyId: companyId,
    ).workspace(operational: false);
    if (workspace == null || workspace['access'] != 'edit') {
      throw StateError('車両・ルートの編集権限を確認してください');
    }
    if (_checkSession() != token) throw StateError('ログイン状態が変わりました');
    final key = '$kind:$id';
    if (id != null && !_snapshots.containsKey(key)) {
      throw StateError('一覧を再読み込みしてから編集してください');
    }
    final payload = <String, dynamic>{
      'p_company_id': workspace['company_id'],
      'p_kind': kind,
      'p_id': id,
      'p_values': values,
      'p_stops': stops,
      'p_expected_snapshot': id == null ? null : _snapshots[key],
    };
    if (_pending != null) {
      final previous = Map<String, dynamic>.from(_pending!)
        ..remove('p_operation_id');
      if (jsonEncode(previous) != jsonEncode(payload)) {
        throw StateError('前の保存結果が未確認です。同じ内容で保存結果を確認してください');
      }
    } else {
      _pending = {
        ...jsonDecode(jsonEncode(payload)) as Map<String, dynamic>,
        'p_operation_id': _id(),
      };
    }
    final params = Map<String, dynamic>.from(_pending!);
    Object? raw;
    try {
      raw = await client
          .rpc('save_vehicle_route_management61', params: params)
          .setHeader('Authorization', 'Bearer $token');
    } on PostgrestException catch (error) {
      // These are PostgreSQL transaction rejections, so no metadata committed.
      if ([
        '42501',
        '22023',
        '40001',
        'PT409',
        '23503',
        '23505',
        '23514',
      ].contains(error.code)) {
        _pending = null;
      }
      rethrow;
    }
    if (_checkSession() != token ||
        raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['company_id'] != workspace['company_id'] ||
        raw['actor_id'] != user ||
        raw['kind'] != kind ||
        raw['operation_id'] != params['p_operation_id'] ||
        raw['record_id'] is! String ||
        (id != null && raw['record_id'] != id) ||
        raw['snapshot'] is! Map ||
        (raw['snapshot'] as Map)['record'] is! Map ||
        ((raw['snapshot'] as Map)['record'] as Map)['id'] != raw['record_id'] ||
        ((raw['snapshot'] as Map)['record'] as Map)['company_id'] !=
            workspace['company_id']) {
      throw StateError('保存結果を確認できません。同じ内容で確認してください');
    }
    final record = raw['record_id'] as String;
    _snapshots['$kind:$record'] = jsonDecode(jsonEncode(raw['snapshot']));
    _pending = null;
    return record;
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/language_controller.dart';

/// Completes only missing ordinary display joins, never management/signed data.
/// The primary read and the purpose-scoped read share one captured auth token.
class VehicleRouteOperationalLabels61 {
  VehicleRouteOperationalLabels61(this.client, {this.companyId})
    : _actor = client.auth.currentUser?.id,
      _token = client.auth.currentSession?.accessToken;

  final SupabaseClient client;
  final String? companyId, _actor, _token;

  StateError _error(String japanese, String english) =>
      StateError(SkoLanguageController.isEnglish ? english : japanese);

  void _check() {
    if (_actor == null ||
        _token == null ||
        client.auth.currentSession?.isExpired != false ||
        client.auth.currentUser?.id != _actor ||
        client.auth.currentSession?.accessToken != _token) {
      throw _error(
        'ログイン状態が変わりました。画面を開き直してください。',
        'Account changed. Reopen this page.',
      );
    }
  }

  Future<List<Map<String, dynamic>>> list(
    Future<List<Map<String, dynamic>>> Function() read,
  ) async {
    _check();
    final rows = await read();
    _check();
    return complete(rows);
  }

  Future<Map<String, dynamic>?> one(
    Future<Map<String, dynamic>?> Function() read,
  ) async {
    _check();
    final row = await read();
    _check();
    if (row == null) return null;
    return (await complete([row])).single;
  }

  Future<Map<String, dynamic>> single(
    Future<Map<String, dynamic>> Function() read,
  ) async => (await one(read))!;

  static bool _uuid(Object? value) =>
      value is String &&
      RegExp(
        r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
        caseSensitive: false,
      ).hasMatch(value);

  static Object? _copy(Object? value) {
    if (value is Map) {
      return <String, dynamic>{
        for (final entry in value.entries)
          entry.key as String: _copy(entry.value),
      };
    }
    if (value is List) return [for (final item in value) _copy(item)];
    return value;
  }

  Future<String> _company() async {
    _check();
    if (companyId != null) {
      if (!_uuid(companyId)) {
        throw _error('会社を確認できません。', 'Company unavailable.');
      }
      return companyId!;
    }
    final rows = await client
        .from('company_members')
        .select('company_id')
        .eq('user_id', _actor!)
        .isFilter('employment_ended_at', null)
        .limit(2)
        .setHeader('Authorization', 'Bearer $_token');
    _check();
    if (rows.length != 1 || !_uuid(rows.single['company_id'])) {
      throw _error('操作する会社を1つ選択してください。', 'Select one company.');
    }
    return rows.single['company_id'] as String;
  }

  Future<List<Map<String, dynamic>>> complete(
    List<Map<String, dynamic>> rows,
  ) async {
    _check();
    final result = [for (final row in rows) _copy(row) as Map<String, dynamic>];
    final vehicleIds = <String>{}, routeIds = <String>{};
    void visit(Object? value, void Function(Map<String, dynamic>) apply) {
      if (value is Map<String, dynamic>) {
        apply(value);
        for (final entry in value.entries.toList()) {
          final key = entry.key;
          if (key.startsWith('_') ||
              key.contains('snapshot') ||
              key.contains('signature') ||
              key.startsWith('signed_') ||
              key.startsWith('sealed_')) {
            continue;
          }
          visit(entry.value, apply);
        }
      } else if (value is List) {
        for (final child in value) {
          visit(child, apply);
        }
      }
    }

    visit(result, (row) {
      final vehicleKey = row.containsKey('vehicle') ? 'vehicle' : 'vehicles';
      if (row.containsKey(vehicleKey) &&
          row[vehicleKey] == null &&
          _uuid(row['vehicle_id'])) {
        vehicleIds.add(row['vehicle_id'] as String);
      }
      if (row.containsKey('route_assignments') &&
          row['route_assignments'] == null &&
          _uuid(row['route_assignment_id'])) {
        routeIds.add(row['route_assignment_id'] as String);
      }
    });
    if (vehicleIds.isEmpty && routeIds.isEmpty) return result;
    final company = await _company();
    final vehicles = <String, Map<String, dynamic>>{};
    final routes = <String, Map<String, dynamic>>{};
    final vs = vehicleIds.toList(), rs = routeIds.toList();
    for (
      var offset = 0;
      offset < vs.length || offset < rs.length;
      offset += 200
    ) {
      List<String> part(List<String> values) => offset >= values.length
          ? []
          : values.sublist(
              offset,
              offset + 200 < values.length ? offset + 200 : values.length,
            );
      final requestedVehicles = part(vs), requestedRoutes = part(rs);
      Object? raw;
      try {
        raw = await client
            .rpc(
              'vehicle_route_operational_labels61',
              params: {
                'p_company_id': company,
                'p_vehicle_ids': requestedVehicles,
                'p_route_ids': requestedRoutes,
              },
            )
            .setHeader('Authorization', 'Bearer $_token');
      } on PostgrestException catch (error) {
        _check();
        // Released servers lack this read-only endpoint. Keep the completed
        // original read; do not retry it, bypass a denial, or mutate anything.
        if (error.code == 'PGRST202' || error.code == '42883') return result;
        rethrow;
      }
      _check();
      if (raw is! Map ||
          raw['contract_version'] != 1 ||
          raw['company_id'] != company ||
          raw['user_id'] != _actor ||
          raw['vehicles'] is! List ||
          raw['routes'] is! List) {
        throw _error(
          '車両・ルートの表示を確認できません。',
          'Vehicle or route display unavailable.',
        );
      }
      void consume(
        Object? data,
        Set<String> requested,
        Set<String> allowed,
        Map<String, Map<String, dynamic>> target,
      ) {
        for (final item in data as List) {
          if (item is! Map ||
              !_uuid(item['id']) ||
              !requested.contains(item['id']) ||
              item.keys.any((key) => !allowed.contains(key)) ||
              target.containsKey(item['id'])) {
            throw _error(
              '車両・ルートの表示を確認できません。',
              'Vehicle or route display unavailable.',
            );
          }
          target[item['id'] as String] = Map<String, dynamic>.from(item);
        }
      }

      consume(raw['vehicles'], requestedVehicles.toSet(), {
        'id',
        'display_name',
        'registration_number',
        'odometer_km',
        'is_active',
      }, vehicles);
      consume(raw['routes'], requestedRoutes.toSet(), {
        'id',
        'route_name',
        'is_active',
      }, routes);
    }
    visit(result, (row) {
      final vehicleKey = row.containsKey('vehicle') ? 'vehicle' : 'vehicles';
      if (row.containsKey(vehicleKey) && row[vehicleKey] == null) {
        row[vehicleKey] = vehicles[row['vehicle_id']];
      }
      if (row.containsKey('route_assignments') &&
          row['route_assignments'] == null) {
        row['route_assignments'] = routes[row['route_assignment_id']];
      }
    });
    _check();
    return result;
  }
}

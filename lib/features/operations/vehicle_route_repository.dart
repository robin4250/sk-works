// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:typed_data';

import 'vehicle_route_card_read60.dart';
import 'vehicle_route_card_write60.dart';
import 'legacy_vehicle_route_owner61.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../settings/master_feature_controls_repository.dart';

abstract class VehicleRouteSelectionAccess {
  String? get selectionActorId;
  Future<MasterFeatureAvailability> featureAvailability();
  Future<List<Map<String, dynamic>>> vehicles({bool activeOnly = false});
  Future<List<Map<String, dynamic>>> routes({bool activeOnly = false});
  Future<Map<String, dynamic>> loadTodaySelection();
  Future<void> saveTodayVehicleSelection(String? vehicleId);
  Future<void> saveTodayRouteSelection(String? routeId);
}

class VehicleRouteRepository implements VehicleRouteSelectionAccess {
  VehicleRouteRepository._(
    this._client, {
    this.companyId,
    this.legacyOwner = false,
  });

  VehicleRouteRepository.forTesting(
    this._client, {
    this.companyId,
    this.legacyOwner = false,
  });

  final SupabaseClient _client;
  final String? companyId;
  final bool legacyOwner;
  late final _legacy = legacyOwner
      ? LegacyVehicleRouteOwner61(_client, companyId: companyId ?? '')
      : null;
  late final _writer = VehicleRouteCardWrite60(
    _client,
    companyId: companyId,
  );

  @override
  String? get selectionActorId => _client.auth.currentUser?.id;
  static const _documentBucket = 'vehicle-documents';

  static VehicleRouteRepository? maybeCreate({
    String? companyId,
    bool legacyOwner = false,
  }) {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return VehicleRouteRepository._(
      client,
      companyId: companyId,
      legacyOwner: legacyOwner,
    );
  }

  @override
  Future<MasterFeatureAvailability> featureAvailability() =>
      MasterFeatureControlsRepository.loadForClient(_client);

  void _requireSelectionActor(String? actor) {
    if (actor == null || _client.auth.currentUser?.id != actor) {
      throw StateError('ログイン情報が変更されました。再読み込みしてください。');
    }
  }

  Future<void> _requireFeature({required bool vehicle}) async {
    final flags = await featureAvailability();
    if (vehicle ? !flags.vehicleManagement : !flags.routeAssignment) {
      throw StateError(vehicle ? '車両の新しい利用は一時停止中です。' : 'ルート・配車の新しい利用は一時停止中です。');
    }
  }

  Future<Map<String, dynamic>> permissions() async {
    final user = _client.auth.currentUser;
    if (user == null) return const {};
    final workspace = legacyOwner
        ? null
        : await VehicleRouteCardRead60(
            _client,
            companyId: companyId,
          ).workspace(operational: false);
    if (legacyOwner) await _legacy!.access.verify();
    MasterFeatureAvailability flags;
    try {
      flags = await featureAvailability();
    } catch (_) {
      flags = MasterFeatureAvailability.unavailable;
    }
    final canManage = legacyOwner || workspace?['access'] == 'edit';
    return {
      'can_manage_vehicles': canManage && flags.vehicleManagement,
      'can_manage_routes': canManage && flags.routeAssignment,
    };
  }

  @override
  Future<List<Map<String, dynamic>>> vehicles({bool activeOnly = false}) async {
    final workspace = legacyOwner && !activeOnly
        ? null
        : await VehicleRouteCardRead60(
            _client,
            companyId: companyId,
          ).workspace(operational: activeOnly);
    if (!activeOnly) {
      if (legacyOwner) {
        await _legacy!.access.verify();
      } else if (workspace == null) {
        throw StateError('車両・ルート機能の提供状態を確認してください');
      }
    }
    if (workspace != null) {
      if (!activeOnly) _writer.capture(workspace, 'vehicle');
      return [
        for (final row in workspace['vehicles'] as List)
          Map<String, dynamic>.from(row as Map),
      ];
    }
    var query = _client
        .from('vehicles')
        .select(
          activeOnly
              ? 'id,display_name,registration_number,odometer_km,is_active'
              : 'id,display_name,registration_number,odometer_km,storage_address,'
                    'registration_document_path,compulsory_insurance_path,'
                    'voluntary_insurance_path,notes,is_active,created_at,updated_at',
        );
    query = query.eq('company_id', await _membership());
    if (activeOnly) query = query.eq('is_active', true);
    final rows = await query
        .order('is_active', ascending: false)
        .order('display_name');
    if (legacyOwner) _legacy!.access.checkCurrent();
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  @override
  Future<List<Map<String, dynamic>>> routes({bool activeOnly = false}) async {
    final workspace = legacyOwner && !activeOnly
        ? null
        : await VehicleRouteCardRead60(
            _client,
            companyId: companyId,
          ).workspace(operational: activeOnly);
    if (!activeOnly) {
      if (legacyOwner) {
        await _legacy!.access.verify();
      } else if (workspace == null) {
        throw StateError('車両・ルート機能の提供状態を確認してください');
      }
    }
    if (workspace != null) {
      if (!activeOnly) _writer.capture(workspace, 'route');
      return [
        for (final row in workspace['routes'] as List)
          {
            ...Map<String, dynamic>.from(row as Map),
            'route_stops': _sortedStops(row['route_stops']),
          },
      ];
    }
    var query = _client
        .from('route_assignments')
        .select(
          'id,route_name,notes,responsible_name,responsible_phone,is_active,created_at,updated_at,'
          'route_stops(id,stop_order,site_id,address,source_kind,source_id,source_label,latitude,longitude,sites(name,address,latitude,longitude))',
        );
    query = query.eq('company_id', await _membership());
    if (activeOnly) query = query.eq('is_active', true);
    final rows = await query
        .order('is_active', ascending: false)
        .order('route_name');
    if (legacyOwner) _legacy!.access.checkCurrent();
    return [
      for (final raw in rows)
        {
          ...Map<String, dynamic>.from(raw),
          'route_stops': _sortedStops(raw['route_stops']),
        },
    ];
  }

  Future<List<Map<String, dynamic>>> sites() async {
    final rows = await _client
        .from('sites')
        .select('id,name,address,latitude,longitude,status')
        .neq('status', 'completed')
        .order('name');
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  Future<Map<String, List<Map<String, dynamic>>>>
  routeCompanyDirectories() async {
    final raw = await _client.rpc('site_map_workspace');
    final value = raw is Map
        ? Map<String, dynamic>.from(raw)
        : const <String, dynamic>{};

    List<Map<String, dynamic>> rows(String key) {
      final source = value[key];
      if (source is! List) return const [];
      return source
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList(growable: false);
    }

    return {'customers': rows('customers'), 'partners': rows('partners')};
  }

  Future<String> saveVehicle({
    String? id,
    required String name,
    required String registrationNumber,
    required double odometerKm,
    required String storageAddress,
  }) async {
    await _requireFeature(vehicle: true);
    final values = <String, dynamic>{
      'display_name': name.trim(),
      'registration_number': _nullable(registrationNumber),
      'odometer_km': odometerKm,
      'storage_address': _nullable(storageAddress),
    };
    if (legacyOwner) return _legacy!.vehicle(id, values);
    return _writer.save('vehicle', id, values);
  }

  Future<void> uploadVehicleDocument({
    required String vehicleId,
    required String kind,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    await _requireFeature(vehicle: true);
    final column = switch (kind) {
      'registration' => 'registration_document_path',
      'compulsory' => 'compulsory_insurance_path',
      'voluntary' => 'voluntary_insurance_path',
      _ => throw ArgumentError.value(kind, 'kind', 'unknown vehicle document'),
    };

    if (legacyOwner) {
      return _legacy!.upload(
        vehicleId: vehicleId,
        column: column,
        kind: kind,
        bytes: bytes,
        filename: filename,
        contentType: contentType,
      );
    }
    final companyId = await _membership();
    final safe = filename.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        companyId +
        '/' +
        vehicleId +
        '/' +
        kind +
        '/' +
        DateTime.now().microsecondsSinceEpoch.toString() +
        '_' +
        safe;

    await _client.storage
        .from(_documentBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );

    await _writer.save('vehicle', vehicleId, {column: path});
    // Prior files may still be referenced by a signed/report snapshot. Retain them.
  }

  Future<List<String>> notifyMissingVehicleDocuments(String vehicleId) async {
    final value = await _client.rpc(
      'notify_missing_vehicle_documents',
      params: {'p_vehicle_id': vehicleId},
    );
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList(growable: false);
  }

  Future<void> setVehicleActive(String id, bool active) async {
    await _requireFeature(vehicle: true);
    if (legacyOwner) {
      await _legacy!.update('vehicles', id, {'is_active': active});
      return;
    }
    await _writer.save('vehicle', id, {'is_active': active});
  }

  Future<String> saveRoute({
    String? id,
    required String name,
    required String notes,
    String? responsibleName,
    String? responsiblePhone,
    required List<Map<String, Object?>> stops,
  }) async {
    await _requireFeature(vehicle: false);
    final values = <String, dynamic>{
      'route_name': name.trim(),
      'service_date': null,
      'vehicle_id': null,
      'site_id': null,
      'driver_user_id': null,
      'notes': _nullable(notes),
      if (responsibleName != null)
        'responsible_name': _nullable(responsibleName),
      if (responsiblePhone != null)
        'responsible_phone': _nullable(responsiblePhone),
    };
    if (legacyOwner) return _legacy!.route(id, values, stops);
    return _writer.save('route', id, values, stops: stops);
  }

  Future<void> setRouteActive(String id, bool active) async {
    await _requireFeature(vehicle: false);
    if (legacyOwner) {
      await _legacy!.update('route_assignments', id, {'is_active': active});
      return;
    }
    await _writer.save('route', id, {'is_active': active});
  }

  @override
  Future<Map<String, dynamic>> loadTodaySelection() async {
    final current = await VehicleRouteCardRead60(
      _client,
      companyId: this.companyId,
    ).selection();
    if (current != null) return current;
    final companyId = await _membership();
    final workerValue = await _client.rpc('ensure_current_user_worker');
    final workerId = workerValue?.toString() ?? '';
    if (workerId.isEmpty) return const {};

    final row = await _client
        .from('work_vehicle_route_selections')
        .select(
          'vehicle_id,route_assignment_id,updated_at,'
          'vehicles(display_name,registration_number,odometer_km),'
          'route_assignments(route_name)',
        )
        .eq('company_id', companyId)
        .eq('worker_id', workerId)
        .eq('work_date', _date(DateTime.now()))
        .maybeSingle();
    return row == null ? const {} : Map<String, dynamic>.from(row);
  }

  Future<bool> _savePersonalSelection61({
    required String company,
    required String? vehicle,
    required String? route,
    required Map<String, dynamic> current,
  }) async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('Account unavailable.');
    }
    Object? raw;
    try {
      raw = await _client
          .rpc(
            'save_my_vehicle_route_selection61',
            params: {
              'p_company_id': company,
              'p_vehicle_id': vehicle,
              'p_route_assignment_id': route,
              'p_expected_snapshot': current['_snapshot'],
            },
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
    } on PostgrestException catch (error) {
      if (_client.auth.currentSession?.accessToken != session.accessToken) {
        throw StateError('Account changed. Reopen this page.');
      }
      if (error.code == 'PGRST202' || error.code == '42883') return false;
      rethrow;
    }
    if (_client.auth.currentSession?.accessToken != session.accessToken ||
        raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['company_id'] != company ||
        raw['user_id'] != session.user.id ||
        raw['selection'] is! Map ||
        (raw['selection'] as Map)['vehicle_id'] != vehicle ||
        (raw['selection'] as Map)['route_assignment_id'] != route) {
      throw StateError('Selection result unavailable. Reload this page.');
    }
    return true;
  }

  @override
  Future<void> saveTodayVehicleSelection(String? vehicleId) async {
    final actor = selectionActorId;
    if (vehicleId != null && vehicleId.trim().isNotEmpty) {
      await _requireFeature(vehicle: true);
    }
    final companyId = await _membership();
    final workerValue = await _client.rpc('ensure_current_user_worker');
    final workerId = workerValue?.toString() ?? '';
    if (workerId.isEmpty) throw StateError('社員情報を確認できません。');
    final workDate = _date(DateTime.now());

    final current = await loadTodaySelection();
    _requireSelectionActor(actor);
    if (await _savePersonalSelection61(
      company: companyId,
      vehicle: _nullable(vehicleId) as String?,
      route: current['route_assignment_id'] as String?,
      current: current,
    )) {
      return;
    }
    await _client.from('work_vehicle_route_selections').upsert({
      'company_id': companyId,
      'worker_id': workerId,
      'work_date': workDate,
      'vehicle_id': _nullable(vehicleId),
      'route_assignment_id': current['route_assignment_id'],
      'updated_by': _client.auth.currentUser?.id,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'company_id,worker_id,work_date');
  }

  @override
  Future<void> saveTodayRouteSelection(String? routeId) async {
    final actor = selectionActorId;
    if (routeId == null || routeId.trim().isEmpty) {
      _requireSelectionActor(actor);
      final workDate = _date(
        DateTime.now().toUtc().add(const Duration(hours: 9)),
      );
      final result = await _client.rpc('clear_my_route_attendance_selection');
      _requireSelectionActor(actor);
      final responseDate = _date(
        DateTime.now().toUtc().add(const Duration(hours: 9)),
      );
      if (result is! Map ||
          result['cleared'] != true ||
          !result.containsKey('route_assignment_id') ||
          result['route_assignment_id'] != null ||
          (result['work_date'] != workDate &&
              result['work_date'] != responseDate)) {
        throw StateError('ルート選択の解除を確認できません。再読み込みしてください。');
      }
      return;
    }
    if (routeId.trim().isNotEmpty) {
      await _requireFeature(vehicle: false);
    }
    final companyId = await _membership();
    final workerValue = await _client.rpc('ensure_current_user_worker');
    final workerId = workerValue?.toString() ?? '';
    if (workerId.isEmpty) throw StateError('社員情報を確認できません。');
    final workDate = _date(DateTime.now());

    final current = await loadTodaySelection();
    _requireSelectionActor(actor);
    if (await _savePersonalSelection61(
      company: companyId,
      vehicle: current['vehicle_id'] as String?,
      route: _nullable(routeId) as String?,
      current: current,
    )) {
      return;
    }
    await _client.from('work_vehicle_route_selections').upsert({
      'company_id': companyId,
      'worker_id': workerId,
      'work_date': workDate,
      'vehicle_id': current['vehicle_id'],
      'route_assignment_id': _nullable(routeId),
      'updated_by': _client.auth.currentUser?.id,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'company_id,worker_id,work_date');

    if (routeId.trim().isNotEmpty) {
      final currentAttendance = await _client
          .from('work_attendance_selections')
          .select('verification_mode')
          .eq('company_id', companyId)
          .eq('worker_id', workerId)
          .eq('work_date', workDate)
          .maybeSingle();
      final mode =
          currentAttendance?['verification_mode']?.toString() ?? 'manual';
      _requireSelectionActor(actor);
      await _client.from('work_attendance_selections').upsert({
        'company_id': companyId,
        'worker_id': workerId,
        'work_date': workDate,
        'verification_mode': mode,
        'site_id': null,
        'route_assignment_id': routeId,
        'updated_by': _client.auth.currentUser?.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'company_id,worker_id,work_date');
    }
  }

  Future<void> updateOdometer({
    required String vehicleId,
    required double odometerKm,
  }) async {
    await _requireFeature(vehicle: true);
    if (legacyOwner) {
      await _legacy!.update('vehicles', vehicleId, {'odometer_km': odometerKm});
      return;
    }
    await _writer.save('vehicle', vehicleId, {'odometer_km': odometerKm});
  }

  Future<String> _membership() async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください');
    }
    var query = _client
        .from('company_members')
        .select('company_id')
        .eq('user_id', session.user.id)
        .isFilter('employment_ended_at', null);
    if (companyId != null) query = query.eq('company_id', companyId!);
    final rows = await query
        .limit(2)
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('ログイン状態が変わりました');
    }
    if (rows.length != 1 || rows.single['company_id'] is! String) {
      throw StateError('会社を1つ選択してください。');
    }
    final current = rows.single['company_id'] as String;
    if (companyId != null && companyId != current) {
      throw StateError('選択中の会社が変わりました');
    }
    return current;
  }

  List<Map<String, dynamic>> _sortedStops(Object? value) {
    if (value is! List) return const [];
    final rows = value
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
    rows.sort(
      (a, b) => ((a['stop_order'] as num?)?.toInt() ?? 0).compareTo(
        (b['stop_order'] as num?)?.toInt() ?? 0,
      ),
    );
    return rows;
  }

  String _date(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return year + '-' + month + '-' + day;
  }

  Object? _nullable(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}

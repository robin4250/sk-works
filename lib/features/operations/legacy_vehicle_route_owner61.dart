import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../shared/legacy_owner_route61.dart';

/// Release59 owner transport only. Never selected by an error handler.
class LegacyVehicleRouteOwner61 {
  LegacyVehicleRouteOwner61(this.client, {required this.companyId})
    : access = LegacyOwnerRoute61(
        client,
        companyId: companyId,
        card: 'vehicle_routes',
      );
  final SupabaseClient client;
  final String companyId;
  final LegacyOwnerRoute61 access;
  String? text(Object? x) =>
      x == null || x.toString().trim().isEmpty ? null : x.toString().trim();

  Future<void> update(
    String table,
    String id,
    Map<String, dynamic> values,
  ) async {
    final token = await access.verify();
    await client
        .from(table)
        .update({...values, 'updated_by': client.auth.currentUser!.id})
        .eq('id', id)
        .eq('company_id', companyId)
        .select('id')
        .single()
        .setHeader('Authorization', 'Bearer $token');
    access.checkCurrent();
  }

  Future<String> vehicle(String? id, Map<String, dynamic> values) async {
    final token = await access.verify();
    if (id != null) {
      await update('vehicles', id, values);
      return id;
    }
    final row = await client
        .from('vehicles')
        .insert({
          ...values,
          'company_id': companyId,
          'created_by': client.auth.currentUser!.id,
          'updated_by': client.auth.currentUser!.id,
        })
        .select('id')
        .single()
        .setHeader('Authorization', 'Bearer $token');
    access.checkCurrent();
    return row['id'] as String;
  }

  Future<String> route(
    String? id,
    Map<String, dynamic> values,
    List<Map<String, Object?>> stops,
  ) async {
    var token = await access.verify();
    final String routeId;
    if (id == null) {
      final row = await client
          .from('route_assignments')
          .insert({
            ...values,
            'company_id': companyId,
            'created_by': client.auth.currentUser!.id,
            'updated_by': client.auth.currentUser!.id,
          })
          .select('id')
          .single()
          .setHeader('Authorization', 'Bearer $token');
      access.checkCurrent();
      routeId = row['id'] as String;
    } else {
      await update('route_assignments', id, values);
      routeId = id;
      token = await access.verify();
      await client
          .from('route_stops')
          .delete()
          .eq('route_assignment_id', id)
          .eq('company_id', companyId)
          .setHeader('Authorization', 'Bearer $token');
      access.checkCurrent();
    }
    if (stops.isNotEmpty) {
      token = await access.verify();
      await client
          .from('route_stops')
          .insert([
            for (var i = 0; i < stops.length; i++)
              {
                'company_id': companyId,
                'route_assignment_id': routeId,
                'stop_order': i,
                'site_id': text(stops[i]['site_id']),
                'address': text(stops[i]['address']),
                'source_kind': text(stops[i]['source_kind']),
                'source_id': text(stops[i]['source_id']),
                'source_label': text(stops[i]['source_label']),
                'latitude': stops[i]['latitude'],
                'longitude': stops[i]['longitude'],
                'created_by': client.auth.currentUser!.id,
                'updated_by': client.auth.currentUser!.id,
              },
          ])
          .setHeader('Authorization', 'Bearer $token');
      access.checkCurrent();
    }
    return routeId;
  }

  Future<void> upload({
    required String vehicleId,
    required String column,
    required String kind,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    final token = await access.verify();
    await client
        .from('vehicles')
        .select('id')
        .eq('id', vehicleId)
        .eq('company_id', companyId)
        .single()
        .setHeader('Authorization', 'Bearer $token');
    access.checkCurrent();
    final safe = filename.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        '$companyId/$vehicleId/$kind/${DateTime.now().microsecondsSinceEpoch}_$safe';
    await access.verify();
    await client.storage
        .from('vehicle-documents')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    access.checkCurrent();
    // Unknown metadata outcomes must not delete a file a snapshot may reference.
    await update('vehicles', vehicleId, {column: path});
  }
}

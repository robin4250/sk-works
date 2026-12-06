import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/attendance_verification_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  for (final scenario in [
    'normal',
    'closed_start_after_end',
    'tied',
    'future_start',
    'other_open',
  ]) {
    test('saved checkout home state: $scenario', () async {
      final now = DateTime.now();
      final day =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      Map<String, dynamic> event(
        String id,
        String type,
        DateTime time, {
        String? source,
      }) => {
        'id': id,
        'worker_id': 'worker',
        'event_type': type,
        'confirmed_at': time.toUtc().toIso8601String(),
        'work_date': day,
        'source_clock_in_id': source,
        'verification_mode': 'manual',
        'route_assignment_id': 'route',
        'route_assignments': {'route_name': '江戸川→東京海上→愛宕'},
      };
      final end = now.subtract(const Duration(minutes: 2));
      final start = switch (scenario) {
        'closed_start_after_end' => now.subtract(const Duration(minutes: 1)),
        'tied' => end,
        _ => now.subtract(const Duration(minutes: 3)),
      };
      final rows =
          [
            event('in', 'clock_in', start),
            event('out', 'clock_out', end, source: 'in'),
            if (scenario == 'future_start')
              event('future', 'clock_in', now.add(const Duration(hours: 1))),
            if (scenario == 'other_open')
              event(
                'other',
                'clock_in',
                now.subtract(const Duration(minutes: 1)),
              ),
          ]..sort(
            (a, b) => a['confirmed_at'].toString().compareTo(
              b['confirmed_at'].toString(),
            ),
          );
      // At equal timestamps the database can return the closed start last.
      if (scenario == 'tied') {
        rows.setAll(0, [rows[1], rows[0]]);
      }
      const actor = '89000000-0000-0000-0000-000000000001',
          company = '89000000-0000-0000-0000-000000000002';
      final requests = <String>[];
      final paths = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requests.add(request.method);
        paths.add(request.uri.path);
        Object? response;
        switch (request.uri.path) {
          case '/auth/v1/token':
            // SDK transport fixture only; this is not an authorization proof.
            String encode(Object value) => base64Url
                .encode(utf8.encode(jsonEncode(value)))
                .replaceAll('=', '');
            response = {
              'access_token':
                  '${encode({'alg': 'none'})}.${encode({'sub': actor, 'role': 'authenticated', 'session_id': '89000000-0000-0000-0000-000000000003', 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.transport-fixture',
              'refresh_token': 'opaque-http-fixture-refresh',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': actor,
                'aud': 'authenticated',
                'app_metadata': {},
                'user_metadata': {},
                'created_at': '2026-11-01T00:00:00Z',
              },
            };
          case '/rest/v1/company_members':
            response = [
              {'company_id': company},
            ];
          case '/rest/v1/rpc/my_vehicle_route_selection61':
            response = {
              'contract_version': 2,
              'company_id': company,
              'user_id': actor,
              'selection': {
                'route_assignment_id': 'route',
                'route_assignments': {'route_name': '江戸川→東京海上→愛宕'},
              },
            };
          case '/rest/v1/rpc/vehicle_route_operational_workspace61':
            response = {
              'contract_version': 2,
              'company_id': company,
              'user_id': actor,
              'personal_selection': true,
              'access': 'read',
              'vehicles': [],
              'routes': [
                {
                  'id': 'route',
                  'route_name': '江戸川→東京海上→愛宕',
                  'is_active': true,
                  'route_stops': [],
                },
              ],
            };
          case '/rest/v1/rpc/my_attendance_selection_workspace':
            response = {
              'selection': {'mode': 'manual'},
            };
          case '/rest/v1/rpc/ensure_current_user_worker':
            response = 'worker';
          case '/rest/v1/rpc/read_home_work_sources139':
            request.response.statusCode = 404;
            response = {'code': 'PGRST202', 'message': 'legacy fixture has no v139 source reader'};
          case '/rest/v1/attendance_verifications':
            expect(request.uri.queryParameters['worker_id'], 'eq.worker');
            response = rows;
          default:
            request.response.statusCode = 500;
            response = {'message': 'Unexpected request'};
        }
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(response));
        await request.response.close();
      });
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'fixture',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      try {
        await client.auth.signInWithPassword(
          email: 'fixture@example.test',
          password: 'fixture',
        );
        requests.clear();
        paths.clear();
        final status = await AttendanceVerificationRepository.forTesting(
          client,
        ).loadHomeAttendanceStatus();
        if (scenario == 'other_open') {
          expect(status.phase, HomeAttendancePhase.working);
          expect(status.openShifts.single.id, 'other');
          expect(status.clockOut, isNull);
        } else {
          expect(status.phase, HomeAttendancePhase.finished);
          expect(status.phaseLabel, '本日は退勤済');
          expect(status.openShifts, isEmpty);
          expect(status.clockOut, end);
        }
        expect(status.selectedRouteId, 'route');
        expect(paths, [
          '/rest/v1/rpc/my_attendance_selection_workspace',
          '/rest/v1/rpc/ensure_current_user_worker',
          '/rest/v1/company_members',
          '/rest/v1/rpc/my_vehicle_route_selection61',
          '/rest/v1/rpc/read_home_work_sources139',
          '/rest/v1/attendance_verifications',
          '/rest/v1/company_members',
          '/rest/v1/rpc/vehicle_route_operational_workspace61',
        ]);
        expect(requests, ['POST', 'POST', 'GET', 'POST', 'POST', 'GET', 'GET', 'POST']);
      } finally {
        await client.dispose();
        await server.close(force: true);
      }
    });
  }
}

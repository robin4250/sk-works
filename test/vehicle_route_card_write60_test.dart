import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/operations/vehicle_route_card_write60.dart';

void main() {
  for (final variant in [
    'success',
    'wrong_receipt',
    'unknown_retry',
    'no_baseline',
    'foreign_company',
    'read',
    'denied',
  ]) {
    test('vehicle dedicated CAS client $variant', () async {
      const uid = '87000000-0000-0000-0000-000000000001',
          cid = '87000000-0000-0000-0000-000000000002',
          vid = '87000000-0000-0000-0000-000000000003';
      final old = {
        'record': {'id': vid, 'company_id': cid, 'display_name': 'Original'},
        'stops': <Object>[],
      };
      final requests = <Map<String, dynamic>>[];
      var calls = 0;
      final client = SupabaseClient(
        'https://vehicle.synthetic.invalid',
        'public-test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          Object? reply;
          var status = 200;
          if (r.url.path.endsWith('/auth/v1/token')) {
            reply = {
              'access_token': 'opaque-mock-http-session',
              'refresh_token': 'opaque-mock-refresh',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': uid,
                'aud': 'authenticated',
                'app_metadata': {},
                'user_metadata': {},
                'created_at': '2026-11-21T00:00:00Z',
              },
            };
          } else if (r.url.path.endsWith('/company_members')) {
            reply = [
              {'company_id': cid},
            ];
          } else if (r.url.path.endsWith(
            '/vehicle_route_management_workspace61',
          )) {
            if (variant == 'denied') {
              status = 403;
              reply = {'code': '42501', 'message': 'Revoked'};
            } else {
              reply = {
                'contract_version': 2,
                'user_id': uid,
                'company_id': cid,
                'personal_selection': false,
                'access': variant == 'read' ? 'read' : 'edit',
                'vehicles': [
                  {
                    'id': vid,
                    '_snapshot': {
                      'record': {
                        'id': vid,
                        'display_name': 'New server version',
                      },
                      'stops': [],
                    },
                  },
                ],
                'routes': [],
              };
            }
          } else if (r.url.path.endsWith('/save_vehicle_route_management61')) {
            requests.add(Map<String, dynamic>.from(jsonDecode(r.body) as Map));
            calls++;
            final p = requests.last;
            expect(p['p_expected_snapshot'], old);
            if (variant == 'unknown_retry' && calls == 1) {
              status = 503;
              reply = {'code': 'unavailable', 'message': 'Unknown save result'};
            } else {
              reply = {
                'contract_version': 2,
                'company_id': variant == 'wrong_receipt' ? 'other' : cid,
                'actor_id': uid,
                'kind': 'vehicle',
                'record_id': vid,
                'operation_id': p['p_operation_id'],
                'snapshot': {
                  'record': {
                    'id': vid,
                    'company_id': cid,
                    'display_name': 'Edited',
                  },
                  'stops': [],
                },
              };
            }
          } else {
            fail('Unexpected raw or fallback request ${r.url.path}');
          }
          return http.Response(
            jsonEncode(reply),
            status,
            request: r,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      try {
        await client.auth.signInWithPassword(
          email: 'mock@example.test',
          password: 'mock',
        );
        final writer = VehicleRouteCardWrite60(
          client,
          companyId: variant == 'foreign_company' ? 'other' : cid,
        );
        if (variant != 'no_baseline') {
          writer.capture({
            'vehicles': [
              {'id': vid, '_snapshot': old},
            ],
          }, 'vehicle');
        }
        Future<String> save() =>
            writer.save('vehicle', vid, {'display_name': 'Edited'});
        if (variant == 'success') {
          expect(await save(), vid);
        } else if (variant == 'unknown_retry') {
          await expectLater(save(), throwsA(isA<PostgrestException>()));
          await expectLater(
            writer.save('vehicle', vid, {'display_name': 'Different'}),
            throwsStateError,
          );
          expect(await save(), vid);
          expect(requests.length, 2);
          expect(requests[1], requests[0]);
        } else if (variant == 'denied')
          { await expectLater(save(), throwsA(isA<PostgrestException>())); }
        else
          { await expectLater(save(), throwsStateError); }
        if ([
          'no_baseline',
          'foreign_company',
          'read',
          'denied',
        ].contains(variant)) {
          expect(requests, isEmpty);
        }
        if (variant == 'wrong_receipt') {
          await expectLater(
            writer.save('vehicle', vid, {'display_name': 'Different'}),
            throwsStateError,
          );
          expect(requests.length, 1);
        }
      } finally {
        await client.dispose();
      }
    });
  }
}

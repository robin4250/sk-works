// Mock HTTP transport only; this does not prove backend authorization.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/operations/legacy_vehicle_route_owner61.dart';
import 'package:sk_works/features/operations/vehicle_route_card_write60.dart';
import 'package:sk_works/features/payroll/company_common_allowance_repository.dart';

void main() {
  const actor = '11111111-1111-4111-8111-111111111111';
  const cid = '22222222-2222-4222-8222-222222222222';
  const routeId = '33333333-3333-4333-8333-333333333333';
  for (final scenario in [
    'owner',
    'admin',
    'manager',
    'viewer',
    'advertised',
    'malformed',
    'wrongCompany',
    'denied',
    'commonOwner',
    'commonManager',
    'v2Denied',
  ]) {
    test('legacy vehicle preselected: $scenario', () async {
      final mutations = <http.Request>[];
      final paths = <String>[];
      final client = SupabaseClient(
        'https://fixture.invalid',
        'fixture',
        httpClient: MockClient((r) async {
          paths.add(r.url.path);
          Object? value;
          var status = 200;
          if (r.url.path == '/auth/v1/logout') {
            return http.Response('', 204, request: r);
          } else if (r.url.path == '/auth/v1/token') {
            String encode(Object v) => base64Url
                .encode(utf8.encode(jsonEncode(v)))
                .replaceAll('=', '');
            value = {
              'access_token':
                  '${encode({'alg': 'none'})}.${encode({'sub': actor, 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.fixture',
              'refresh_token': 'fixture',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': actor,
                'aud': 'authenticated',
                'role': 'authenticated',
                'email': 'fixture@example.test',
                'app_metadata': {},
                'user_metadata': {},
                'created_at': '2026-01-01T00:00:00Z',
              },
            };
          } else if (r.url.path.endsWith('/company_members')) {
            if (scenario != 'v2Denied') {
              expect(r.url.queryParameters['company_id'], 'eq.$cid');
            }
            expect(r.url.queryParameters['user_id'], 'eq.$actor');
            value = [
              {
                'company_id': scenario == 'wrongCompany' ? routeId : cid,
                'role': scenario == 'commonManager'
                    ? 'manager'
                    : ['manager', 'viewer', 'admin'].contains(scenario)
                    ? scenario
                    : 'owner',
              },
            ];
          } else if (r.url.path.endsWith(
            '/vehicle_route_management_workspace61',
          )) {
            value = {
              'contract_version': 2,
              'company_id': cid,
              'user_id': actor,
              'personal_selection': false,
              'access': 'edit',
              'vehicles': [],
              'routes': [],
            };
          } else if (r.url.path.endsWith('/save_vehicle_route_management61')) {
            status = 403;
            value = {'code': '42501', 'message': 'denied'};
          } else if (r.url.path.endsWith('/my_member_card_access')) {
            expect(jsonDecode(r.body), {'p_company_id': cid});
            value = {
              'contract_version': scenario == 'malformed' ? 1 : 2,
              'company_id': cid,
              'cards': scenario == 'advertised'
                  ? {'vehicle_routes': 'none'}
                  : {},
            };
          } else if (r.url.path.endsWith('/save_company_common_allowances')) {
            final args = jsonDecode(r.body) as Map;
            expect(args['p_company_id'], cid);
            expect(args['p_expected_version'], 0);
            expect(args['p_request_id'], routeId);
            expect(args['p_expected_source'], isA<Map>());
            expect(args['p_confirm_adoption'], true);
            status = 403;
            value = {'code': '42501', 'message': 'denied'};
          } else if (r.url.path.endsWith(
            '/read_company_common_allowances_admin',
          )) {
            value =
                (jsonDecode(
                      File(
                        'test/fixtures/company_common_allowance_sql_response.json',
                      ).readAsStringSync(),
                    )
                    as Map)['initial'];
            value = {...value as Map, 'company_id': cid};
          } else if (r.url.path.endsWith('/route_assignments') ||
              r.url.path.endsWith('/route_stops')) {
            mutations.add(r);
            if (scenario == 'denied') {
              status = 403;
              value = {'code': '42501', 'message': 'denied'};
            } else {
              value = r.method == 'PATCH' ? {'id': routeId} : null;
            }
          } else {
            throw StateError('Unexpected request: ${r.url.path}');
          }
          return http.Response(
            jsonEncode(value),
            status,
            request: r,
            headers: {'content-type': 'application/json'},
          );
        }),
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      try {
        await client.auth.signInWithPassword(
          email: 'fixture@example.test',
          password: 'fixture',
        );
        if (scenario == 'v2Denied') {
          final writer = VehicleRouteCardWrite60(client, companyId: cid);
          await expectLater(
            writer.save('vehicle', null, {'display_name': 'no fallback'}),
            throwsA(isA<PostgrestException>()),
          );
          expect(mutations, isEmpty);
          expect(
            paths.where((x) => x.endsWith('/save_vehicle_route_management61')).length,
            1,
          );
          expect(paths.any((x) => x.endsWith('/my_member_card_access')), false);
          return;
        }
        if (scenario.startsWith('common')) {
          final repo = SupabaseCompanyCommonAllowanceRepository.forClient(
            client,
            legacyOwnerCompanyId: cid,
          );
          if (scenario == 'commonOwner') {
            final state = await repo.read(cid);
            expect(state.companyId, cid);
            expect(
              paths.last,
              '/rest/v1/rpc/read_company_common_allowances_admin',
            );
            final pending = CompanyCommonAllowancePending(
              actorId: actor,
              companyId: cid,
              payrollType: 'daily',
              expectedVersion: state.version,
              expectedSource: state.expectedSource,
              requestId: routeId,
              items: const [],
              confirmAdoption: true,
              legacySlots: [
                for (final ref in state.legacyRefs)
                  {
                    for (final key in [
                      'slot',
                      'id',
                      'generation',
                      'name',
                      'source_unit',
                      'amount_yen',
                    ])
                      key: ref[key],
                  },
              ],
            );
            await expectLater(
              repo.save(pending),
              throwsA(isA<PostgrestException>()),
            );
            expect(
              paths
                  .where((x) => x.endsWith('/save_company_common_allowances'))
                  .length,
              1,
            );
          } else {
            await expectLater(repo.read(cid), throwsStateError);
            expect(
              paths.any(
                (x) => x.endsWith('/read_company_common_allowances_admin'),
              ),
              false,
            );
          }
          return;
        }
        final transport = LegacyVehicleRouteOwner61(client, companyId: cid);
        final result = transport.route(
          routeId,
          {'route_name': '保持', 'notes': 'notes'},
          [
            {
              'source_kind': 'saved_address',
              'source_id': routeId,
              'source_label': '保持住所',
              'address': 'Tokyo',
              'latitude': 35.1,
              'longitude': 139.1,
            },
          ],
        );
        if (scenario == 'owner' || scenario == 'admin') {
          expect(await result, routeId);
          expect(mutations.map((x) => x.method), ['PATCH', 'DELETE', 'POST']);
          expect(mutations[0].url.queryParameters['company_id'], 'eq.$cid');
          final stop = (jsonDecode(mutations.last.body) as List).single as Map;
          expect(stop['source_label'], '保持住所');
          expect(stop['latitude'], 35.1);
          expect(stop['company_id'], cid);
          expect(stop['created_by'], actor);
          await client.auth.signOut(scope: SignOutScope.local);
          await expectLater(
            transport.vehicle(null, {'display_name': 'blocked'}),
            throwsStateError,
          );
          expect(mutations.length, 3);
        } else {
          await expectLater(
            result,
            scenario == 'denied'
                ? throwsA(isA<PostgrestException>())
                : throwsStateError,
          );
          expect(mutations.length, scenario == 'denied' ? 1 : 0);
        }
        expect(
          paths.any((x) => x.contains('save_vehicle_route_management61')),
          false,
        );
      } finally {
        await client.dispose();
      }
    });
  }
  test('common allowances denied original RPC is never retried', () async {
    final calls = <String>[];
    final repo = SupabaseCompanyCommonAllowanceRepository.forTesting(
      actor: () => actor,
      invoke: (name, args) async {
        calls.add(name);
        throw const PostgrestException(message: 'denied', code: '42501');
      },
    );
    await expectLater(repo.read(cid), throwsA(isA<PostgrestException>()));
    expect(calls, ['read_company_common_allowances_admin']);
  });
}

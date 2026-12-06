import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/payroll_adjustment_card_rpc60.dart';
import 'package:sk_works/features/payroll/payroll_adjustment_entry_access60.dart';

void main() {
  for (final variation in [
    'success',
    'denied',
    'wrong_receipt',
    'unknown_retry',
    'missing_snapshot',
    'closed_entry',
  ]) {
    test('scoped adjustment CAS/entry $variation', () async {
      const cid = '88000000-0000-0000-0000-000000000001',
          uid = '88000000-0000-0000-0000-000000000002',
          id = '88000000-0000-0000-0000-000000000003';
      final original = {
        'id': id,
        'company_id': cid,
        'amount_yen': 1000,
        'updated_at': '2026-11-01T00:00:00Z',
      };
      final calls = <Map<String, dynamic>>[];
      final client = SupabaseClient(
        'https://adjustment.synthetic.invalid',
        'public-test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          Object? value;
          var status = 200;
          final path = r.url.path;
          if (path.endsWith('/auth/v1/token')) {
            value = {
              'access_token': 'opaque-mock-http-session',
              'refresh_token': 'opaque-mock-refresh',
              'expires_in': 3600,
              'token_type': 'bearer',
              'user': {
                'id': uid,
                'aud': 'authenticated',
                'app_metadata': {},
                'user_metadata': {},
                'created_at': '2026-11-01T00:00:00Z',
              },
            };
          } else if (path.endsWith('/open_payroll_adjustment_card_access60'))
            { value = {
              'protocol': 'sko-payroll-adjustment-entry-v1',
              'ok': true,
              'company_id': cid,
              'grant': List.filled(64, 'a').join(),
              'expires_at': DateTime.now()
                  .add(const Duration(minutes: 15))
                  .toIso8601String(),
            }; }
          else if (path.endsWith('/close_payroll_adjustment_card_access60'))
            { value = null; }
          else if (path.endsWith('/read_payroll_adjustment_card60')) {
            final args = jsonDecode(r.body) as Map;
            expect(args['p_company_id'], cid);
            expect(args['p_access'], List.filled(64, 'a').join());
            value = {
              'contract_version': 2,
              'company_id': cid,
              'actor_id': uid,
              'operation': args['p_operation'],
              'data': [
                {'id': id, '_snapshot': original},
              ],
            };
          } else if (path.endsWith('/mutate_payroll_adjustment_card60')) {
            final p = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
            calls.add(p);
            expect(p['p_expected_snapshot'], original);
            if (variation == 'denied') {
              status = 403;
              value = {'code': '42501', 'message': 'Revoked'};
            } else if (variation == 'unknown_retry' && calls.length == 1) {
              status = 503;
              value = {'code': 'unavailable', 'message': 'Unknown result'};
            } else
              { value = {
                'contract_version': 2,
                'company_id': variation == 'wrong_receipt' ? 'other' : cid,
                'actor_id': uid,
                'operation': 'update',
                'operation_id': p['p_operation_id'],
                'record_id': id,
                'snapshot': {'id': id, 'company_id': cid, 'amount_yen': 1500},
              }; }
          } else
            { fail('Unexpected legacy endpoint $path'); }
          return http.Response(
            jsonEncode(value),
            status,
            request: r,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final entry = PayrollAdjustmentEntryAccess(client, cid);
      try {
        await client.auth.signInWithPassword(
          email: 'mock@example.test',
          password: 'mock',
        );
        await entry.prepare();
        expect(await entry.unlock('mock-secondary'), true);
        final rpc = PayrollAdjustmentCardRpc60(client, entry);
        if (variation != 'missing_snapshot') { await rpc.read('rows'); }
        if (variation == 'closed_entry') { await entry.close(); }
        final args = {
          'p_id': id,
          'p_type_id': id,
          'p_amount_yen': 1500,
          'p_effective_date': '2026-11-20',
          'p_note': null,
        };
        if (variation == 'success') {
          expect(await rpc.mutate('update', args), id);
        } else if (variation == 'unknown_retry') {
          await expectLater(
            rpc.mutate('update', args),
            throwsA(isA<PostgrestException>()),
          );
          await expectLater(
            rpc.mutate('update', {...args, 'p_amount_yen': 2000}),
            throwsStateError,
          );
          expect(await rpc.mutate('update', args), id);
          expect(calls[1], calls[0]);
        } else if (variation == 'denied')
          { await expectLater(
            rpc.mutate('update', args),
            throwsA(isA<PostgrestException>()),
          ); }
        else
          { await expectLater(rpc.mutate('update', args), throwsStateError); }
        if (['missing_snapshot', 'closed_entry'].contains(variation)) {
          expect(calls, isEmpty);
        }
      } finally {
        await entry.close();
        await client.dispose();
      }
    });
  }
}

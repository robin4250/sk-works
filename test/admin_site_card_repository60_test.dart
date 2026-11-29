import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/sites/admin_site_entry_access60.dart';
import 'package:sk_works/features/sites/admin_site_financial_repository.dart';

void main() {
  for (final variation in ['normal', 'denied', 'foreign_receipt']) {
    test(
      'site protected snapshot and CAS $variation use only dedicated RPCs',
      () async {
        const cid = '86000000-0000-0000-0000-000000000001',
            sid = '86000000-0000-0000-0000-000000000002',
            uid = '86000000-0000-0000-0000-000000000003';
        final paths = <String>[];
        final client = SupabaseClient(
          'https://site.synthetic.invalid',
          'public-test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient((r) async {
            final path = r.url.path;
            paths.add(path);
            Object? reply;
            var status = 200;
            if (path.endsWith('/auth/v1/token')) {
              reply = {
                'access_token': 'mock-http-session',
                'refresh_token': 'mock-refresh',
                'expires_in': 3600,
                'expires_at':
                    DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600,
                'token_type': 'bearer',
                'user': {
                  'id': uid,
                  'aud': 'authenticated',
                  'app_metadata': {},
                  'user_metadata': {},
                  'created_at': '2026-11-01T00:00:00Z',
                },
              };
            } else if (path.endsWith('/open_admin_site_card_access60')) {
              reply = {
                'protocol': 'sko-admin-site-entry-v1',
                'ok': true,
                'company_id': cid,
                'grant': List.filled(64, 'a').join(),
                'expires_at': DateTime.now()
                    .add(const Duration(minutes: 15))
                    .toIso8601String(),
              };
            } else if (path.endsWith('/admin_site_card_workspace60')) {
              if (variation == 'denied') {
                status = 403;
                reply = {'code': '42501', 'message': 'Revoked'};
              } else {
                reply = {
                  'contract_version': 2,
                  'company_id': cid,
                  'user_id': uid,
                  'can_edit': true,
                  'sites': [
                    {'id': sid, 'name': 'Synthetic site', 'status': 'active'},
                  ],
                  'settings': [
                    {
                      'site_id': sid,
                      'company_id': cid,
                      'worker_daily_rate_yen': 12000,
                      'updated_at': '2026-11-21T00:00:00Z',
                    },
                  ],
                };
              }
            } else if (path.endsWith('/save_admin_site_card_setting60')) {
              final params = jsonDecode(r.body) as Map;
              expect(params['p_expected_exists'], true);
              expect(params['p_expected_updated_at'], '2026-11-21T00:00:00Z');
              reply = {
                'contract_version': 2,
                'company_id': variation == 'foreign_receipt' ? 'other' : cid,
                'site_id': sid,
                'actor_id': uid,
                'setting': {
                  ...params['p_values'] as Map,
                  'site_id': sid,
                  'company_id': cid,
                  'updated_by': uid,
                  'updated_at': '2026-11-21T00:01:00Z',
                },
              };
            } else if (path.endsWith('/close_admin_site_card_access60')) {
              reply = null;
            } else {
              throw StateError('Unexpected raw or legacy API: $path');
            }
            return http.Response(
              jsonEncode(reply),
              status,
              headers: {'content-type': 'application/json'},
              request: r,
            );
          }),
        );
        addTearDown(client.dispose);
        await client.auth.signInWithPassword(
          email: 'mock@example.test',
          password: 'mock-only',
        );
        final entry = AdminSiteEntryAccess(client, cid);
        addTearDown(entry.close);
        await entry.prepare();
        expect(await entry.unlock('mock-secondary'), true);
        final repository = AdminSiteFinancialRepository.forClient(
          client,
          entryAccess: entry,
        );
        if (variation == 'denied') {
          await expectLater(
            repository.loadAll(),
            throwsA(isA<PostgrestException>()),
          );
        } else {
          final records = await repository.loadAll();
          expect(records.single.workerDailyRateYen, 12000);
          if (variation == 'normal') {
            await repository.save(records.single);
          } else {
            await expectLater(
              repository.save(records.single),
              throwsStateError,
            );
          }
        }
        expect(
          paths.any(
            (p) =>
                p.endsWith('/site_financial_settings') ||
                p.endsWith('/current_feature_permissions') ||
                p.endsWith('/sites'),
          ),
          false,
        );
      },
    );
  }
}

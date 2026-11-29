import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/worker_candidate_filter74.dart';
import 'package:sk_works/features/attendance/attendance_management_repository.dart';
import 'package:sk_works/features/attendance/attendance_cloud_repository.dart';
import 'package:sk_works/features/sites/site_cloud_repository.dart';
import 'package:sk_works/features/chat/line_import_repository.dart';
import 'package:sk_works/features/daily_reports/daily_report_repository.dart';

const actor74 = '10000000-0000-4000-8000-000000000001';
const company74 = '20000000-0000-4000-8000-000000000001';
const sid74 = '30000000-0000-4000-8000-000000000001';
const worker74 = '40000000-0000-4000-8000-000000000001';
const reader74 = '40000000-0000-4000-8000-000000000002';
const saved74 = '40000000-0000-4000-8000-000000000003';
const site74 = '50000000-0000-4000-8000-000000000001';

class CandidateFixture74 {
  late final SupabaseClient client;
  final calls = <http.Request>[];
  final excluded = <String>{reader74, saved74};
  Future<void> Function()? onClassify;
  Map<String, dynamic> Function(Map<String, dynamic>)? mutate;
  bool denied = false, missingVisible = false;
  CandidateFixture74() {
    client = SupabaseClient(
      'https://candidate74.invalid',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        final name = r.url.path.split('/').last;
        Object response;
        switch (name) {
          case 'workforce_candidate_filter74':
            if (denied) {
              return http.Response(
                jsonEncode({'code': '42501', 'message': 'denied'}),
                403,
                headers: {'content-type': 'application/json'},
                request: r,
              );
            }
            final input = jsonDecode(r.body) as Map;
            final ids = (input['p_worker_ids'] as List).cast<String>();
            await onClassify?.call();
            final receipt = <String, dynamic>{
              'contract_version': 1,
              'actor_id': actor74,
              'company_id': input['p_company_id'],
              'checked_worker_ids': ids,
              'excluded_worker_ids': ids.where(excluded.contains).toList(),
            };
            response = mutate?.call(receipt) ?? receipt;
          case 'company_members':
            response = [
              {'company_id': company74, 'role': 'owner'},
            ];
          case 'current_feature_permissions':
            response = {'can_manage_attendance': true};
          case 'workers':
            final ids = [worker74, reader74, saved74];
            if (r.url.queryParameters['select'] == 'id,company_id') {
              final scope = r.url.queryParameters['id'] ?? '';
              response = [
                for (final id in ids)
                  if (scope.contains(id) && !(missingVisible && id == reader74))
                    {'id': id, 'company_id': company74},
              ];
            } else {
              response = [
                {'id': worker74, 'name': '作業員'},
                {'id': reader74, 'name': '招待中閲覧者'},
              ];
            }
          case 'communication_groups':
            response = {'company_id': company74};
          case 'sites':
            response = [
              {'id': site74, 'name': '検証現場'},
            ];
          case 'daily_report_clocked_in_destinations':
            response = [
              {
                'worker_id': reader74,
                'worker_name': '閲覧者',
                'destination_id': site74,
                'destination_name': '既存日報の現場',
                'site_id': site74,
                'route_assignment_id': null,
              },
            ];
          case 'attendance_verifications':
            response = {'company_id': company74};
          case 'get_attendance_rollout_capabilities':
            response = {
              'version': 1,
              'company_id': company74,
              'group_checkout_enabled': true,
            };
          case 'group_checkout_candidates':
            response = [
              for (final id in [saved74, reader74, worker74])
                {
                  'worker_id': id,
                  'worker_name': '作業員$id',
                  'source_clock_in_id': 'source-$id',
                  'work_date': '2026-11-20',
                  'clock_out_at': null,
                },
            ];
          default:
            throw StateError('Unexpected request $name');
        }
        return http.Response(
          jsonEncode(response),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
  }
  Future<void> login({
    String actor = actor74,
    String sid = sid74,
    int revision = 0,
  }) async {
    String p(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token':
            '${p({'alg': 'HS256'})}.${p({'sub': actor, 'session_id': sid, 'role': 'authenticated', 'exp': 4102444800, 'revision': revision})}.synthetic',
        'refresh_token': 'synthetic-$revision',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': actor,
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
          'app_metadata': {},
          'user_metadata': {},
        },
      }),
    );
  }

  Future<List<String>> filter(List<String> ids) => WorkerCandidateFilter74(
    client,
  ).filter(companyId: company74, rows: ids, workerId: (id) => id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CandidateFixture74 f;
  setUp(() async {
    f = CandidateFixture74();
    await f.login();
  });
  tearDown(() async => f.client.dispose());
  test(
    'authoritative classification removes readers while retaining original order and duplicates',
    () async {
      expect(await f.filter([worker74, reader74, worker74]), [
        worker74,
        worker74,
      ]);
      expect(f.calls.map((r) => r.url.path.split('/').last), [
        'workforce_candidate_filter74',
      ]);
      expect(
        f.calls.every((r) => r.method == 'POST'),
        true,
      ); // read-only RPC, no table write
    },
  );
  test('empty candidate query does not request another roster', () async {
    expect(await f.filter([]), isEmpty);
    expect(f.calls, isEmpty);
  });
  for (final kind in [
    'truncated',
    'wrong-actor',
    'wrong-company',
    'foreign-exclusion',
    'duplicate-exclusion',
    'duplicate-checked',
  ]) {
    test(
      'malformed $kind receipt fails instead of showing unclassified workers',
      () async {
        f.mutate = (r) {
          switch (kind) {
            case 'truncated':
              r['checked_worker_ids'] = [];
            case 'wrong-actor':
              r['actor_id'] = site74;
            case 'wrong-company':
              r['company_id'] = site74;
            case 'foreign-exclusion':
              r['excluded_worker_ids'] = [site74];
            case 'duplicate-exclusion':
              r['excluded_worker_ids'] = [reader74, reader74];
            case 'duplicate-checked':
              r['checked_worker_ids'] = [worker74, worker74];
          }
          return r;
        };
        await expectLater(f.filter([worker74, reader74]), throwsStateError);
      },
    );
  }
  test(
    'denied classifier never falls back to RLS-empty direct invitations',
    () async {
      f.denied = true;
      await expectLater(
        f.filter([worker74, reader74]),
        throwsA(isA<PostgrestException>()),
      );
      expect(
        f.calls.any(
          (r) => r.url.path.contains('employee_registration_invites'),
        ),
        false,
      );
    },
  );
  test(
    'same login token refresh is allowed and next batch uses the newest token',
    () async {
      final ids = List.generate(
        501,
        (i) => '60000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
      );
      var n = 0;
      f.onClassify = () async {
        if (n++ == 0) await f.login(revision: 1);
      };
      expect(await f.filter(ids), ids);
      final calls = f.calls
          .where((r) => r.url.path.endsWith('workforce_candidate_filter74'))
          .toList();
      expect(calls, hasLength(2));
      expect(
        calls.last.headers['authorization'],
        'Bearer ${f.client.auth.currentSession!.accessToken}',
      );
    },
  );
  for (final changed in ['actor', 'session']) {
    test(
      '$changed replacement rejects an in-flight candidate receipt',
      () async {
        f.onClassify = () => f.login(
          actor: changed == 'actor' ? site74 : actor74,
          sid: changed == 'session' ? site74 : sid74,
        );
        await expectLater(f.filter([worker74, reader74]), throwsStateError);
      },
    );
  }
  test(
    'visible worker lookup must cover every candidate and never guesses a company',
    () async {
      f.missingVisible = true;
      await expectLater(
        WorkerCandidateFilter74(
          f.client,
        ).filterVisible(rows: [worker74, reader74], workerId: (id) => id),
        throwsStateError,
      );
      expect(
        f.calls.any((r) => r.url.path.endsWith('workforce_candidate_filter74')),
        false,
      );
    },
  );
  test(
    'attendance options retain active worker and sites while excluding invited reader',
    () async {
      final result = await AttendanceManagementRepository.forTesting(
        f.client,
        companyId: company74,
      ).loadOptions();
      expect(result.workers.map((w) => w.id), [worker74]);
      expect(result.sites.map((s) => s.id), [site74]);
      final query = f.calls.firstWhere((r) => r.url.path.endsWith('/workers'));
      expect(query.url.queryParameters['company_id'], 'eq.$company74');
      expect(query.url.queryParameters['status'], 'eq.active');
    },
  );
  test(
    'LINE reference candidates exclude reader without changing group/site boundary',
    () async {
      final result = await LineImportRepository(f.client).references('group');
      expect(result.workers.map((r) => r['id']), [worker74]);
      expect(result.sites.single['id'], site74);
      final query = f.calls.firstWhere((r) => r.url.path.endsWith('/workers'));
      expect(query.url.queryParameters['company_id'], 'eq.$company74');
      expect(query.url.queryParameters['status'], 'eq.active');
    },
  );
  test(
    'bulk attendance names exclude reader while the free text write cannot restore it',
    () async {
      final repository = AttendanceCloudRepository.forTesting(f.client);
      expect(await repository.loadActiveWorkerNames(), ['作業員']);
      f.excluded.add(worker74);
      await expectLater(
        repository.insert({'workerName': '作業員', 'siteName': '検証現場'}),
        throwsStateError,
      );
      expect(
        f.calls.any((r) => r.url.path.endsWith('/attendance_entries')),
        false,
      );
    },
  );
  test(
    'site responsible-worker options retain their employee/company query',
    () async {
      final rows = await SiteCloudRepository.forTesting(
        f.client,
      ).loadSiteManagers();
      expect(rows.map((r) => r.workerId), [worker74]);
      final query = f.calls.firstWhere((r) => r.url.path.endsWith('/workers'));
      expect(query.url.queryParameters['company_id'], 'eq.$company74');
      expect(query.url.queryParameters['affiliation'], 'eq.employee');
    },
  );
  test(
    'daily report retains existing destination even when no current reader is a work candidate',
    () async {
      final result = await DailyReportRepository.forTesting(
        f.client,
      ).loadClockedInGroups(DateTime(2026, 11, 20));
      expect(result, hasLength(1));
      expect(result.single.siteId, site74);
      expect(result.single.workers, isEmpty);
    },
  );
  test(
    'new anchored candidates are filtered without removing saved historical members',
    () async {
      final old = DailyReportWorkerDraft(
        workerId: saved74,
        workerName: '過去の保存行',
        overtimeHours: 2,
      );
      final result = await DailyReportRepository.forTesting(f.client)
          .loadAnchoredWorkers(
            anchorId: 'anchor',
            workDate: DateTime(2026, 11, 20),
            existing: [old],
            fallback: [],
            allowNewMembers: true,
          );
      expect(result.map((r) => r.workerId), [saved74, worker74]);
      expect(result.first.overtimeHours, 2);
      expect(result.first.sourceClockInId, 'source-$saved74');
      final requested =
          f.calls
                  .where(
                    (r) => r.url.path.endsWith('workforce_candidate_filter74'),
                  )
                  .map((r) => jsonDecode(r.body)['p_worker_ids'])
                  .single
              as List;
      expect(requested, isNot(contains(saved74)));
    },
  );
  test(
    'read-only saved roster performs no current candidate classification',
    () async {
      final old = DailyReportWorkerDraft(workerId: saved74, workerName: '保存済み');
      final result = await DailyReportRepository.forTesting(f.client)
          .loadAnchoredWorkers(
            anchorId: 'anchor',
            workDate: DateTime(2026, 11, 20),
            existing: [old],
            fallback: [],
            allowNewMembers: false,
          );
      expect(result.single.workerId, saved74);
      expect(
        f.calls.any((r) => r.url.path.endsWith('workforce_candidate_filter74')),
        false,
      );
    },
  );
}

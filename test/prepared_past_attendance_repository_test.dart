import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/prepared_past_attendance.dart';
import 'package:sk_works/features/attendance/prepared_past_attendance_repository.dart';

const sid = '80000000-0000-4000-8000-000000000001';
const actor = '10000000-0000-4000-8000-000000000001';
const company = '20000000-0000-4000-8000-000000000001';
const worker = '30000000-0000-4000-8000-000000000001';
const site = '40000000-0000-4000-8000-000000000001';
const roster = '50000000-0000-4000-8000-000000000001';
const completion = '50000000-0000-4000-8000-000000000002';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late PreparedPastAttendance draft;
  late Map<String, dynamic> row;
  late List<dynamic> existing, pending;
  late List<String> paths;
  bool foreign = false, sourceChanged = false, viewerWorker = false;
  String? authorization;
  Future<void> Function()? duringSubmit;
  setUp(() async {
    existing = [];
    pending = [];
    paths = [];
    authorization = null;
    duringSubmit = null;
    foreign = false;
    viewerWorker = false;
    sourceChanged = false;
    row = {
      'worker_id': worker,
      'worker_name': '試験太郎',
      'source_worker_label': '試験',
      'site_id': site,
      'site_name': '検証現場',
      'source_message_id': roster,
      'completion_source_message_id': completion,
      'work_date': '2026-11-20',
      'work_category': 'day',
      'man_days': 1,
      'overtime_hours': 0,
      'early_hours': 0,
      'night_hours': 0,
      'allowance_names': [],
      'review_flags': [],
      'evidence': {'roster': '11月20日\n検証現場 試験', 'completion': '検証現場 定時'},
    };
    draft = PreparedPastAttendance.decode(
      jsonEncode({
        'contract_version': 1,
        'company_id': company,
        'group_id': '60000000-0000-4000-8000-000000000001',
        'rows': [row],
      }),
      now: DateTime.utc(2026, 11, 27),
    );
    client = SupabaseClient(
      'https://prepared-fixture.invalid',
      'synthetic-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        final p = r.url.path.split('/').last;
        paths.add(p);
        Object result;
        switch (p) {
          case 'submit_past_attendance_request':
            authorization = r.headers['authorization'];
            await duringSubmit?.call();
            result = '70000000-0000-4000-8000-000000000001';
          case 'company_members':
            result = [
              {
                'company_id': foreign ? 'other' : company,
                'role': 'owner',
                'employment_ended_at': null,
              },
            ];
          case 'can_manage_attendance_corrections':
            result = true;
          case 'workers':
            result = [
              {'id': worker, 'name': '試験太郎', 'status': 'active'},
            ];
          case 'workforce_candidate_filter74':
            final ids = (jsonDecode(r.body) as Map)['p_worker_ids'];
            result = {
              'contract_version': 1,
              'company_id': company,
              'actor_id': actor,
              'checked_worker_ids': ids,
              'excluded_worker_ids': viewerWorker ? [worker] : [],
            };
          case 'sites':
            result = [
              {'id': site, 'name': '検証現場'},
            ];
          case 'chat_messages':
            result = [
              {
                'id': roster,
                'body': sourceChanged ? 'changed' : row['evidence']['roster'],
              },
              {'id': completion, 'body': row['evidence']['completion']},
            ];
          case 'attendance_entries':
            result = existing;
          case 'pending_attendance_correction_rows':
            result = pending;
          case 'attendance_correction_item_rows':
            result = [
              {
                'proposed_snapshot': {'workerId': worker, 'date': '2026/11/20'},
              },
            ];
          default:
            throw StateError('Unexpected request $p');
        }
        return http.Response(
          jsonEncode(result),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    String part(Object v) =>
        base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token':
            '${part({'alg': 'HS256'})}.${part({'sub': actor, 'role': 'authenticated', 'exp': 4102444800, 'session_id': '80000000-0000-4000-8000-000000000001'})}.synthetic',
        'refresh_token': 'synthetic',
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
  });
  Future<void> rotate({
    String user = actor,
    String? session = sid,
    int revision = 1,
    int exp = 4102444800,
  }) async {
    String part(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token':
            '${part({'alg': 'HS256'})}.${part({'sub': user, 'role': 'authenticated', 'session_id': session, 'exp': exp, 'revision': revision})}.synthetic',
        'refresh_token': 'synthetic-$revision',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': user,
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
          'app_metadata': {},
          'user_metadata': {},
        },
      }),
    );
  }

  tearDown(() async => client.dispose());
  PreparedPastAttendanceRepository repo() =>
      PreparedPastAttendanceRepository(client);
  test(
    'preflight is read only and unregistered entries remain candidates',
    () async {
      expect((await repo().check(draft)).alreadySavedKeys, isEmpty);
      expect(paths.any((p) => p.startsWith('submit')), false);
    },
  );
  test('reader worker in prepared input is refused without a write', () async {
    viewerWorker = true;
    await expectLater(repo().check(draft), throwsStateError);
    expect(paths.any((p) => p.startsWith('submit')), false);
  });
  test('foreign company fails before worker or source reads', () async {
    foreign = true;
    await expectLater(repo().check(draft), throwsStateError);
    expect(paths, ['company_members']);
  });
  test('changed original message refuses stale private file', () async {
    sourceChanged = true;
    await expectLater(repo().check(draft), throwsStateError);
  });
  test('exact saved quantities and both source IDs permit skip', () async {
    existing = [
      {
        ...row,
        'base_man_days': 1,
        'notes': PreparedPastAttendance.requestItem(row)['notes'],
      },
    ];
    expect((await repo().check(draft)).alreadySavedKeys, {
      PreparedPastAttendance.recordKey(row),
    });
  });
  test(
    'conflicting saved quantity stops instead of overwrite or skip',
    () async {
      existing = [
        {
          ...row,
          'base_man_days': .5,
          'notes': PreparedPastAttendance.requestItem(row)['notes'],
        },
      ];
      await expectLater(repo().check(draft), throwsStateError);
    },
  );
  test('pending same-worker same-date stops ambiguous reexecution', () async {
    pending = [
      {'request_id': '70000000-0000-4000-8000-000000000001'},
    ];
    await expectLater(repo().check(draft), throwsStateError);
  });
  test(
    'normal access-token rotation keeps the same reviewed login session',
    () async {
      final repository = repo();
      await rotate(revision: 2);
      expect((await repository.check(draft)).alreadySavedKeys, isEmpty);
    },
  );
  test(
    'submission uses the refreshed token and accepts refresh during response',
    () async {
      final repository = repo();
      await rotate(revision: 2);
      final expected = client.auth.currentSession!.accessToken;
      duringSubmit = () => rotate(revision: 3);
      expect(
        await repository.submit(
          [PreparedPastAttendance.requestItem(row)],
          'fixture',
          {'test': true},
        ),
        '70000000-0000-4000-8000-000000000001',
      );
      expect(authorization, 'Bearer $expected');
      expect(paths, ['submit_past_attendance_request']);
    },
  );
  test('same user with a new login session must reopen the review', () async {
    final repository = repo();
    await rotate(session: '80000000-0000-4000-8000-000000000002');
    await expectLater(repository.check(draft), throwsStateError);
    expect(paths, isEmpty);
  });
  test('account switch refuses submission before any write', () async {
    final repository = repo();
    await rotate(user: '10000000-0000-4000-8000-000000000002');
    await expectLater(repository.submit([], 'fixture', {}), throwsStateError);
    expect(paths, isEmpty);
  });
  test('missing session identity fails closed', () async {
    await rotate(session: null);
    await expectLater(repo().check(draft), throwsStateError);
    expect(paths, isEmpty);
  });
  test(
    'login session change during response is rejected without resubmission',
    () async {
      final repository = repo();
      duringSubmit = () =>
          rotate(session: '80000000-0000-4000-8000-000000000002');
      await expectLater(repository.submit([], 'fixture', {}), throwsStateError);
      expect(paths, ['submit_past_attendance_request']);
    },
  );
}

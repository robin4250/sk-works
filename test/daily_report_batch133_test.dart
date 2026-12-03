import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/daily_reports/daily_report_batch_repository133.dart';
import 'package:sk_works/features/daily_reports/daily_report_batch_review133_page.dart';
import 'package:sk_works/features/daily_reports/shared_daily_report_repository.dart';
import 'package:sk_works/features/daily_reports/daily_report_repository.dart';
import 'package:sk_works/features/daily_reports/daily_report_month_repository.dart';
import 'package:sk_works/features/daily_reports/signature_capture_page.dart';

const actor = '00000000-0000-0000-0000-000000000001';
const company = '00000000-0000-0000-0000-000000000002';
const worker = '00000000-0000-0000-0000-000000000003';
const report = '00000000-0000-0000-0000-000000000004';
const site = '00000000-0000-0000-0000-000000000005';
const other = '00000000-0000-0000-0000-000000000006';

class _ForemanRepository implements DailyReportRepository {
  @override
  Future<String> loadResponsibleName({
    String? siteId,
    String? routeAssignmentId,
  }) async => 'Foreman';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Fixture {
  bool changeSession = false;
  String loginActor = actor;
  int generation = 0;
  void Function(Map<String, dynamic>)? mutate;
  final calls = <Map<String, dynamic>>[];
  late final client = SupabaseClient(
    'https://synthetic.invalid',
    'fixture-only',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient(handle),
  );
  late final repository = DailyReportBatchRepository133(client);
  Future<void> login() async {
    await client.auth.signInWithPassword(
      email: 'fixture@example.invalid',
      password: 'fixture-only',
    );
    await Future<void>.delayed(Duration.zero);
  }

  Map<String, dynamic> response() => {
    'version': 133,
    'actor_id': actor,
    'context': {
      'schema': 1,
      'actor_id': actor,
      'company_id': company,
      'worker_id': null,
      'source_clock_in_id': null,
      'report_id': report,
      'work_date': '2026-12-02',
      'state': 'reporter_saved_waiting_supervisor',
      'enabled': true,
      'can_manage_attendance': false,
      'reporter_saved': true,
      'supervisor_saved': false,
      'source_attached': false,
      'supervisor_ready': true,
      'batch_authorized133': true,
      'first_reporter_covers_work_only': true,
      'management_hold': false,
      'management_hold_reason': null,
      'pending_members': <dynamic>[],
      'supervisor_pending_reasons': <String>[],
      'reporter_name': 'Reporter',
      'report_status': 'draft',
      'report_updated_at': '2026-12-02T08:00:00.123456Z',
      'signature_scope_fingerprint': List.filled(64, 'a').join(),
      'hours_annex': null,
      'work_basis': {
        'contract_version': 2,
        'report': {
          'id': report,
          'company_id': company,
          'work_date': '2026-12-02',
          'site_id': site,
          'route_assignment_id': null,
          'work_description': 'Work',
        },
        'roster': [
          {'worker_id': worker},
        ],
      },
    },
    'report': {
      'id': report,
      'company_id': company,
      'site_id': site,
      'route_id': null,
      'date': '2026-12-02',
      'work_description': 'Work',
      'status': 'draft',
      'workers': [
        {
          'worker_id': worker,
          'worker_name': 'Member',
          'overtime_hours': 1,
          'early_hours': 0.5,
          'night_hours': 0,
          'work_category': 'day',
          'allowance_amount': 1000,
          'allowance_label': 'Steel',
          'company_allowance_selections': null,
        },
      ],
    },
  };
  Future<http.Response> handle(http.Request request) async {
    Object result;
    if (request.url.path.endsWith('/token')) {
      String part(Object v) =>
          base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
      final token =
          '${part({'alg': 'HS256'})}.${part({'sub': loginActor, 'role': 'authenticated', 'session_id': site, 'iat': generation++, 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.fixture';
      result = {
        'access_token': token,
        'refresh_token': 'fixture-only',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': loginActor,
          'aud': 'authenticated',
          'role': 'authenticated',
          'email': 'fixture@example.invalid',
          'app_metadata': {},
          'user_metadata': {},
          'created_at': '2026-12-01T00:00:00Z',
        },
      };
    } else {
      expect(request.url.path.endsWith('/site_daily_report_batch133'), isTrue);
      calls.add(Map<String, dynamic>.from(jsonDecode(request.body) as Map));
      if (changeSession) {
        changeSession = false;
        loginActor = other;
        await login();
        loginActor = actor;
        await login();
      }
      final row = response();
      mutate?.call(row);
      result = row;
    }
    return http.Response(
      jsonEncode(result),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }

  Future<BatchReportSnapshot133> load() =>
      repository.load(reports: [report, other], target: report, actor: actor);
}

void main() {
  testWidgets(
    'review shows worker facts and captures one live supervisor signature',
    (t) async {
      final f = Fixture()
        ..mutate = (r) {
          r['context']['worker_id'] = worker;
          r['context']['source_clock_in_id'] = site;
        };
      addTearDown(() => t.runAsync(f.client.dispose));
      await t.runAsync(f.login);
      await t.pumpWidget(
        MaterialApp(
          home: DailyReportBatchReview133Page(
            entries: [
              DailyReportMonthEntry(
                id: report,
                date: DateTime(2026, 12, 2),
                name: 'Site A',
                status: 'draft',
                siteId: site,
              ),
            ],
            repository: DailyReportMonthRepository(
              f.client,
              _ForemanRepository(),
            ),
            sharedRepository: SharedDailyReportRepository(f.client),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('Member'), findsOneWidget);
      expect(find.textContaining('早出 0.5h'), findsOneWidget);
      expect(find.textContaining('残業 1.0h'), findsOneWidget);
      expect(find.textContaining('Steel'), findsOneWidget);
      await t.tap(find.text('選択した1件を確認してサイン'));
      await t.pumpAndSettle();
      expect(find.byType(SignatureCapturePage), findsOneWidget);
      final capture = t.widget<SignatureCapturePage>(
        find.byType(SignatureCapturePage),
      );
      expect(capture.initialSignerName, 'Foreman');
      expect(capture.allowRememberOwnSignature, isFalse);
      expect(capture.reviewText, contains('Member'));
      expect(capture.reviewText, contains('0.5h'));
      expect(f.calls.where((c) => c['p_action'] == 'sign'), isEmpty);
      await t.runAsync(f.login); // Same user, a genuinely new session object.
      await t.pumpAndSettle();
      expect(find.byType(SignatureCapturePage), findsNothing);
      expect(find.textContaining('Member'), findsNothing);
      expect(find.text('Site A'), findsNothing);
      expect(find.text('ログインが変更されました。画面を閉じて開き直してください。'), findsOneWidget);
      expect(f.calls.where((c) => c['p_action'] == 'sign'), isEmpty);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    },
  );
  test(
    'absent-day snapshot retains true identity and exact batch endpoint contract',
    () async {
      final f = Fixture();
      addTearDown(f.client.dispose);
      await f.login();
      final value = await f.load();
      expect(value.context.workerId, isNull);
      expect(value.context.sourceClockInId, isNull);
      expect(value.context.canCollectSupervisor, isTrue);
      expect(value.report.workers.single.overtimeHours, 1);
      expect(f.calls.single, {
        'p_action': 'review',
        'p_data': {
          'version': 133,
          'report_ids': [report, other],
          'report_id': report,
        },
      });
    },
  );
  for (final item in <String, void Function(Map<String, dynamic>)>{
    'actor mismatch': (r) => r['actor_id'] = other,
    'company mismatch': (r) => r['report']['company_id'] = other,
    'unverified authority': (r) => r['context']['batch_authorized133'] = false,
    'changed site': (r) => r['report']['site_id'] = other,
    'changed text': (r) => r['report']['work_description'] = 'Changed',
    'changed roster': (r) => r['report']['workers'][0]['worker_id'] = other,
    'missing hours': (r) => r['report']['workers'][0]['early_hours'] = null,
    'invalid hours': (r) => r['report']['workers'][0]['early_hours'] = 25,
    'missing allowance': (r) =>
        r['report']['workers'][0].remove('allowance_amount'),
  }.entries) {
    test('rejects ${item.key} instead of substituting defaults', () async {
      final f = Fixture()..mutate = item.value;
      addTearDown(f.client.dispose);
      await f.login();
      await expectLater(f.load(), throwsA(isA<Exception>()));
    });
  }
  test('session ABA invalidates pending read', () async {
    final f = Fixture()..changeSession = true;
    addTearDown(f.client.dispose);
    await f.login();
    await expectLater(f.load(), throwsA(isA<Exception>()));
  });
  test('duplicate target selection is rejected before network', () async {
    final f = Fixture();
    addTearDown(f.client.dispose);
    await f.login();
    await expectLater(
      f.repository.load(
        reports: [report, report],
        target: report,
        actor: actor,
      ),
      throwsStateError,
    );
    expect(f.calls, isEmpty);
  });
  test(
    'sign sends reviewed CAS and only supervisor ink supplied for current batch',
    () async {
      final f = Fixture();
      addTearDown(f.client.dispose);
      await f.login();
      final before = (await f.load()).context;
      await f.repository.sign(
        reports: [report, other],
        target: report,
        actor: actor,
        before: before,
        name: 'Supervisor',
        signature: {
          'strokes': [
            [
              {'x': 0, 'y': 0},
              {'x': 1, 'y': 1},
            ],
          ],
        },
      );
      final data = f.calls.last['p_data'] as Map;
      expect(
        data['expected_signature_scope'],
        before.signatureScopeFingerprint,
      );
      expect(
        data['expected_updated_at'],
        before.expectedUpdatedAt!.toIso8601String(),
      );
      expect(data.containsKey('source_clock_in_id'), isFalse);
      expect(sameBatchReview133(before, before), isTrue);
    },
  );
  test(
    'regular hours are unconfirmed when source is absent; never assume zero',
    () {
      expect(batchConfirmedHours133(null, worker), '未確認');
      final context = SharedDailyReportContext(
        actorId: actor,
        companyId: company,
        workDate: DateTime(2026, 12, 2),
        state: 'reporter_saved_waiting_supervisor',
        enabled: true,
        canManageAttendance: false,
        reporterSaved: true,
        supervisorSaved: false,
        sourceAttached: false,
        hoursAnnex: {
          'inputs': [
            {
              'worker_id': worker,
              'hours': 7.5,
              'confirmed': true,
              'source_current': true,
            },
          ],
        },
      );
      expect(batchConfirmedHours133(context, worker), '7.5h');
      expect(batchConfirmedHours133(context, other), '未確認');
    },
  );
}

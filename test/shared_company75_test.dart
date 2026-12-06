import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/companies/shared_company_repository75.dart';
import 'package:sk_works/features/companies/shared_company_pages75.dart';
import 'package:sk_works/features/companies/trade_company_page.dart';
import 'package:sk_works/features/companies/trade_company_repository.dart';
import 'package:sk_works/features/attendance/today_attendance_page.dart';
import 'package:sk_works/features/attendance/today_attendance_repository.dart';

const actor = '10000000-0000-4000-8000-000000000001';
const company = '20000000-0000-4000-8000-000000000001';
const other = '20000000-0000-4000-8000-000000000002';
const linkId = '30000000-0000-4000-8000-000000000001';
const w1 = '40000000-0000-4000-8000-000000000001',
    w2 = '40000000-0000-4000-8000-000000000002',
    site = '50000000-0000-4000-8000-000000000001';
String session({
  String uid = actor,
  String sid = '60000000-0000-4000-8000-000000000001',
  int serial = 0,
}) {
  String enc(Object x) =>
      base64Url.encode(utf8.encode(jsonEncode(x))).replaceAll('=', '');
  return jsonEncode({
    'access_token':
        '${enc({'alg': 'HS256'})}.${enc({'sub': uid, 'role': 'authenticated', 'session_id': sid, 'serial': serial, 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.fixture',
    'refresh_token': 'synthetic',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {
      'id': uid,
      'aud': 'authenticated',
      'created_at': '2026-11-27T00:00:00Z',
      'app_metadata': {},
      'user_metadata': {},
    },
  });
}

class Fixture {
  late final SupabaseClient client;
  late final SharedCompanyRepository75 repository;
  final calls = <http.Request>[];
  String status = 'accepted';
  bool showTrade = true, contactLinked = true;
  String contactRole = 'customer';
  String? localBinding;
  bool incoming = true,
      directory = true,
      remote = false,
      denied = false,
      off = true,
      financialLeak = false;
  int revision = 1;
  SharedCompanySettings75 settings = const SharedCompanySettings75();
  Map<String, dynamic> Function(Map<String, dynamic>)? mutateWorkspace;
  Future<void> Function()? beforeReturn;
  Fixture() {
    client = SupabaseClient(
      'https://shared75.invalid',
      'public_fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        final name = r.url.path.split('/').last;

        Object? value;
        Map<String, dynamic> args() => r.body.isEmpty || r.body == 'null'
            ? {}
            : Map<String, dynamic>.from(jsonDecode(r.body) as Map);
        if (name == 'shared_company_workspace75') {
          value = {
            'company_id': company,
            'actor_id': actor,
            'can_manage': true,
            'directory_enabled': directory,
            'links': [
              {
                'id': linkId,
                'other_company_id': other,
                'company_name': '共有相手',
                'status': status,
                'incoming': incoming,
                'start_date': '2026-10-01',
                'revision': revision,
                'local_settings': settings.json,
                'remote_enabled': remote,
                'effective_start_date': '2026-11-27',
                'local_trade_company_id':
                    localBinding ?? (contactLinked ? 'contact1' : null),
              },
            ],
            'workers': [
              {'id': w1, 'name': '作業員1'},
              {'id': w2, 'name': '作業員2'},
            ],
            'sites': [
              {'id': site, 'name': '現場1'},
            ],
          };
          value = mutateWorkspace?.call(value as Map<String, dynamic>) ?? value;
        } else if (name == 'shared_company_search75') {
          value = [
            {
              'company_id': other,
              'company_name': '共有相手',
              'corporate_number': null,
            },
          ];
        } else if (name == 'set_shared_company_directory_enabled75') {
          directory = args()['p_enabled'] as bool;
          value = null;
        } else if (name == 'request_shared_company75') {
          status = 'pending';
          localBinding = args()['p_local_trade_company_id'] as String?;
          value = {'id': linkId, 'revision': revision, 'status': status};
        } else if (name == 'bind_shared_company_contact75') {
          revision++;
          localBinding = args()['p_trade_company_id'] as String;
          value = {'id': linkId, 'revision': revision, 'status': status};
        } else if (name == 'respond_shared_company75') {
          revision++;
          status = {
            'accept': 'accepted',
            'reject': 'rejected',
            'cancel': 'cancelled',
            'disconnect': 'disconnected',
          }[args()['p_action']]!;
          value = {'id': linkId, 'revision': revision, 'status': status};
        } else if (name == 'save_shared_company_settings75') {
          revision++;
          settings = SharedCompanySettings75.parse(args()['p_settings']);
          value = {'id': linkId, 'revision': revision, 'status': 'accepted'};
        } else if (name == 'read_shared_company75') {
          if (denied) {
            return http.Response(
              jsonEncode({'message': 'sharing revoked', 'code': '42501'}),
              403,
              headers: {'content-type': 'application/json'},
              request: r,
            );
          }
          value = {
            'enabled': !off,
            'attendance_allowed': !off,
            'workers_allowed': !off,
            'attendance': off
                ? []
                : [
                    {
                      'id': 'a1',
                      'work_date': '2026-11-01',
                      'site_id': site,
                      'worker_name': '作業員1',
                      'site_name': '現場1',
                      'work_category': 'day',
                      'base_man_days': 1,
                      'regular_hours': 8,
                      'overtime_hours': 2,
                      'early_hours': 0,
                      if (financialLeak) 'salary': 999999,
                    },
                  ],
            'workers': off
                ? []
                : [
                    {'id': w1, 'name': '作業員1'},
                  ],
            'source_company_name': '共有相手',
            'company_id': company,
            'actor_id': actor,
            'link_id': linkId,
            'effective_start_date': '2026-11-01',
            'month': args()['p_month'],
            'truncated': false,
          };
        } else if (name == 'shared_company_today75') {
          value = {
            'company_id': company,
            'actor_id': actor,
            'work_date': args()['p_work_date'],
            'groups': [
              {
                'link_id': linkId,
                'company_id': other,
                'company_name': '共有相手',
                'effective_start_date': args()['p_work_date'],
                'attendance': [
                  {
                    'id': 'today-row',
                    'site_id': site,
                    'worker_name': '共有作業員',
                    'site_name': '共有現場',
                    'work_category': 'night',
                    'base_man_days': 1,
                    'regular_hours': 8,
                    'overtime_hours': 2,
                    'early_hours': 1,
                  },
                ],
              },
            ],
            'truncated': false,
          };
        } else if (name == 'company_members') {
          value = [
            {'company_id': company, 'role': 'owner'},
          ];
        } else if (name == 'sync_trade_company_directory') {
          value = null;
        } else if (name == 'trade_company_contact_workspace') {
          value = !showTrade
              ? []
              : [
                  {
                    'id': 'contact1',
                    'name': '既存会社',
                    'notes': 'existing notes',
                    'daily_rate_yen': 32000,
                    'contract_method': 'daily',
                    'trade_role': contactRole,
                    'link_status': 'linked',
                    'linked_company_id': contactLinked ? other : '',
                  },
                ];
        } else if (name == 'save_trade_company_contact') {
          final data = args()['p_data'] as Map;
          contactRole = data['trade_role'] as String;
          value = data['id'];
        } else if (name == 'trade_company_link_workspace') {
          value = {'enabled': true, 'requests': []};
        } else if (name == 'company_notification_state') {
          value = {'unread_count': 0};
        } else {
          value = [];
        }
        await beforeReturn?.call();
        return http.Response(
          jsonEncode(value),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
  }
  Future<void> login() async {
    await client.auth.setInitialSession(session());
    repository = SharedCompanyRepository75(client, companyId: company);
  }

  Future<void> close() => client.dispose();
}

class NormalTodayFixture extends TodayAttendanceRepository {
  NormalTodayFixture(super.client) : super.forTesting();
  int detailReads = 0;
  @override
  Future<TodayAttendanceSnapshot> loadToday() async => TodayAttendanceSnapshot(
    records: [
      TodayAttendanceRecord(
        workerId: w1,
        workerName: '自社作業員',
        affiliation: 'employee',
        partnerCompanyName: null,
        siteName: '自社現場',
        lastEventType: 'clock_in',
        lastConfirmedAt: DateTime.now(),
        clockInAt: DateTime(2026, 11, 27, 8),
        clockOutAt: null,
      ),
      TodayAttendanceRecord(
        workerId: w2,
        workerName: '下請作業員',
        affiliation: 'partner_company',
        partnerCompanyName: '下請会社',
        siteName: '下請現場',
        lastEventType: 'clock_in',
        lastConfirmedAt: DateTime.now(),
        clockInAt: DateTime(2026, 11, 27, 9),
        clockOutAt: null,
      ),
    ],
    history: [],
    loadedAt: DateTime.now(),
  );
  @override
  Future<List<Map<String, dynamic>>> loadWorkDetails(
    String workerId,
    DateTime day,
  ) async {
    detailReads++;
    return [
      {
        'id': 'normal1',
        'work_date': '2026-11-27',
        'work_category': 'night',
        'base_man_days': 0.5,
        'regular_hours': 4,
        'overtime_hours': 2,
        'early_hours': 1,
        'sites': {'name': '自社現場'},
      },
    ];
  }
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 30; i++) {
    await t.pump(const Duration(milliseconds: 20));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
  await t.pumpAndSettle(
    const Duration(milliseconds: 20),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 3),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('initial share settings all OFF empty means no workers/sites', () {
    final s = const SharedCompanySettings75();
    expect(s.json.values.whereType<bool>().every((x) => !x), true);
    expect(s.workerIds, isEmpty);
    expect(s.siteIds, isEmpty);
  });
  test(
    'workspace actor/company scope checked no arbitrary company read',
    () async {
      final f = Fixture();
      await f.login();
      addTearDown(f.close);
      f.mutateWorkspace = (m) => {...m, 'company_id': 'foreign'};
      await expectLater(f.repository.workspace(), throwsStateError);
    },
  );
  test('foreign actor receipt is rejected', () async {
    final f = Fixture();
    await f.login();
    addTearDown(f.close);
    f.mutateWorkspace = (m) => {...m, 'actor_id': 'foreign'};
    await expectLater(f.repository.workspace(), throwsStateError);
  });
  test('financial fields in worker options are rejected', () async {
    final f = Fixture();
    await f.login();
    addTearDown(f.close);
    f.mutateWorkspace = (m) => {
      ...m,
      'workers': [
        {'id': w1, 'name': 'n', 'birth_date': '1980-01-01'},
      ],
    };
    await expectLater(f.repository.workspace(), throwsStateError);
  });
  test('request requires explicitly searched company candidate', () async {
    final f = Fixture();
    await f.login();
    addTearDown(f.close);
    await f.repository.workspace();
    await expectLater(
      f.repository.request(
        other,
        DateTime.now().toUtc().add(const Duration(hours: 9)),
      ),
      throwsStateError,
    );
    expect(
      f.calls.where((r) => r.url.path.endsWith('/request_shared_company75')),
      isEmpty,
    );
    await f.repository.search('共有');
    await f.repository.request(
      other,
      DateTime.now().toUtc().add(const Duration(hours: 9)),
    );
    expect(f.calls.last.body, contains(other));
    expect(f.calls.any((r) => r.url.path.contains('saveCompany')), false);
  });
  test('directory OFF prevents search no server permission assumed', () async {
    final f = Fixture()..directory = false;
    await f.login();
    addTearDown(f.close);
    await f.repository.workspace();
    await expectLater(f.repository.search('共有'), throwsStateError);
  });
  test('directory toggle sends only exact own company', () async {
    final f = Fixture();
    await f.login();
    addTearDown(f.close);
    await f.repository.workspace();
    await f.repository.setDirectoryEnabled(false);
    expect(jsonDecode(f.calls.last.body), {
      'p_company_id': company,
      'p_enabled': false,
    });
  });
  test(
    'pending inbound accepts with exact revision without turning settings ON',
    () async {
      final f = Fixture()..status = 'pending';
      await f.login();
      addTearDown(f.close);
      final w = await f.repository.workspace();
      await f.repository.respond(w.links.single, 'accept');
      expect(f.status, 'accepted');
      expect(f.settings.enabled, false);
      expect(jsonDecode(f.calls.last.body)['p_expected_revision'], 1);
    },
  );
  test('outgoing pending cannot self-accept', () async {
    final f = Fixture()
      ..status = 'pending'
      ..incoming = false;
    await f.login();
    addTearDown(f.close);
    final w = await f.repository.workspace();
    await expectLater(
      f.repository.respond(w.links.single, 'accept'),
      throwsStateError,
    );
  });
  test('pending does not call shared data endpoint', () async {
    final f = Fixture()..status = 'pending';
    await f.login();
    addTearDown(f.close);
    final w = await f.repository.workspace();
    await expectLater(
      f.repository.read(w.links.single, DateTime(2026, 11)),
      throwsStateError,
    );
    expect(
      f.calls.where((r) => r.url.path.endsWith('/read_shared_company75')),
      isEmpty,
    );
  });
  test('arbitrary worker/site IDs cannot enter save command', () async {
    final f = Fixture();
    await f.login();
    addTearDown(f.close);
    final w = await f.repository.workspace();
    await expectLater(
      f.repository.save(
        w.links.single,
        const SharedCompanySettings75(
          enabled: true,
          workerIds: ['foreign'],
          siteIds: [site],
        ),
      ),
      throwsStateError,
    );
  });
  test(
    'all currently selected means explicit IDs not wildcard permission',
    () async {
      final f = Fixture();
      await f.login();
      addTearDown(f.close);
      final w = await f.repository.workspace();
      await f.repository.save(
        w.links.single,
        SharedCompanySettings75(
          enabled: true,
          sendWorkers: true,
          workerIds: w.workers.map((x) => x['id'] as String).toList(),
        ),
      );
      final p = jsonDecode(f.calls.last.body) as Map;
      expect(p['p_settings']['worker_ids'], [w1, w2]);
      expect(p['p_settings']['site_ids'], isEmpty);
      expect(p['p_settings'].containsKey('all_workers'), false);
    },
  );
  test(
    'OFF data response has no rows and does not fabricate permission',
    () async {
      final f = Fixture();
      await f.login();
      addTearDown(f.close);
      final w = await f.repository.workspace();
      final view = await f.repository.read(w.links.single, DateTime(2026, 11));
      expect(view.enabled, false);
      expect(view.attendance, isEmpty);
    },
  );
  test('allowed work records contain quantities not any money', () async {
    final f = Fixture()..off = false;
    await f.login();
    addTearDown(f.close);
    final w = await f.repository.workspace();
    final view = await f.repository.read(w.links.single, DateTime(2026, 11));
    expect(view.attendance.single['overtime_hours'], 2);
    expect(view.attendance.single.keys, isNot(contains('salary')));
  });
  test('financial leakage in shared attendance fails closed', () async {
    final f = Fixture()
      ..off = false
      ..financialLeak = true;
    await f.login();
    addTearDown(f.close);
    final w = await f.repository.workspace();
    await expectLater(
      f.repository.read(w.links.single, DateTime(2026, 11)),
      throwsStateError,
    );
  });
  test('server sharing revocation does not fall back to old data', () async {
    final f = Fixture()..off = false;
    await f.login();
    addTearDown(f.close);
    final w = await f.repository.workspace();
    expect(
      (await f.repository.read(w.links.single, DateTime(2026, 11))).attendance,
      isNotEmpty,
    );
    f.denied = true;
    await expectLater(
      f.repository.read(w.links.single, DateTime(2026, 11)),
      throwsA(isA<PostgrestException>()),
    );
  });
  test('normal token refresh within actor/session is permitted', () async {
    final f = Fixture();
    await f.login();
    addTearDown(f.close);
    f.beforeReturn = () => f.client.auth.setInitialSession(session(serial: 1));
    expect((await f.repository.workspace()).companyId, company);
  });
  test('new actor on old repository is rejected', () async {
    final f = Fixture();
    await f.login();
    addTearDown(f.close);
    await f.client.auth.setInitialSession(
      session(uid: '10000000-0000-4000-8000-000000000002'),
    );
    await expectLater(f.repository.workspace(), throwsStateError);
  });
  testWidgets(
    'detail offers current all, individual and clear with zero initial selection',
    (t) async {
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture();
        await f.login();
      });

      await t.pumpWidget(
        MaterialApp(
          home: SharedCompanyDetail75(repository: f.repository, linkId: linkId),
        ),
      );
      await settle(t);
      expect(find.text('現在の全従業員を選択'), findsOneWidget);
      expect(find.text('個別に選択'), findsOneWidget);
      expect(find.text('選択解除'), findsOneWidget);
      await t.scrollUntilVisible(find.text('現在の全従業員を選択'), 200);
      await t.tap(find.text('現在の全従業員を選択'));
      await t.pump();
      await t.scrollUntilVisible(find.text('共有設定を保存'), 200);
      await t.tap(find.text('共有設定を保存'));
      await settle(t);
      expect(f.settings.workerIds, [w1, w2]);
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
  testWidgets(
    'common contact directory shows third category and exact shared badge',
    (t) async {
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture();
        await f.login();
      });
      await t.pumpWidget(
        MaterialApp(
          home: TradeCompanyPage(
            mode: TradeCompanyPageMode.customer,
            unified: true,
            repository: TradeCompanyRepository.forTesting(f.client),
            sharedRepository: f.repository,
          ),
        ),
      );
      await settle(t);
      expect(find.text('共有会社 1'), findsOneWidget);
      expect(find.text('既存会社'), findsOneWidget);
      expect(find.textContaining('共有会社'), findsWidgets);
      await t.tap(find.text('既存会社'));
      await t.pumpAndSettle(
        const Duration(milliseconds: 20),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      expect(find.text('共有設定'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
  test(
    'today RPC uses explicit scoped date and no monthly workspace',
    () async {
      final f = Fixture();
      await f.login();
      addTearDown(f.close);
      final value = await f.repository.today(DateTime(2026, 11, 27));
      expect(value.groups.single['company_name'], '共有相手');
      expect(f.calls.length, 1);
      expect(f.calls.single.url.path.endsWith('/shared_company_today75'), true);
      expect(jsonDecode(f.calls.single.body), {
        'p_company_id': company,
        'p_work_date': '2026-11-27',
      });
    },
  );
  testWidgets(
    'today shared group is separate and tap reveals only allowed work fields',
    (t) async {
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture();
        await f.login();
      });
      await t.pumpWidget(
        MaterialApp(
          home: TodayAttendancePage(
            companyId: company,
            companyName: '自社名',
            allowShared: true,
            repository: TodayAttendanceRepository.forTesting(f.client),
            sharedRepository: f.repository,
          ),
        ),
      );
      await settle(t);
      expect(
        f.calls
            .where((x) => x.url.path.endsWith('/shared_company_today75'))
            .length,
        1,
      );
      expect(
        f.calls.where((x) => x.url.path.endsWith('/read_shared_company75')),
        isEmpty,
      );
      await t.tap(find.text('共有会社 1社'));
      await t.pumpAndSettle();
      expect(find.text('共有現場 / 共有相手'), findsOneWidget);
      expect(find.text('共有作業員'), findsOneWidget);
      expect(find.textContaining('自社・下請けの合計には加算しません'), findsOneWidget);
      await t.tap(find.text('共有作業員'));
      await t.pumpAndSettle();
      expect(find.textContaining('残業 2h'), findsOneWidget);
      expect(find.text('出退勤の時刻は共有情報に含まれていません。'), findsOneWidget);
      expect(
        f.calls.any(
          (x) =>
              x.url.path.contains('payroll') ||
              x.url.path.contains('profile') ||
              x.url.path.contains('bank'),
        ),
        false,
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
  testWidgets('worker or viewer today screen never fetches shared attendance', (
    t,
  ) async {
    late Fixture f;
    await t.runAsync(() async {
      f = Fixture();
      await f.login();
    });
    await t.pumpWidget(
      MaterialApp(
        home: TodayAttendancePage(
          allowShared: false,
          repository: TodayAttendanceRepository.forTesting(f.client),
          sharedRepository: f.repository,
        ),
      ),
    );
    await settle(t);
    expect(
      f.calls.where((x) => x.url.path.contains('shared_company')),
      isEmpty,
    );
    expect(find.textContaining('共有会社'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    await t.runAsync(f.close);
  });
  test('past requested start day is rejected before any mutation', () async {
    final f = Fixture();
    await f.login();
    addTearDown(f.close);
    await f.repository.workspace();
    await f.repository.search('共有');
    final now = DateTime.now().toUtc().add(const Duration(hours: 9));
    await expectLater(
      f.repository.request(
        other,
        DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(const Duration(days: 1)),
      ),
      throwsStateError,
    );
    expect(
      f.calls.where((r) => r.url.path.endsWith('/request_shared_company75')),
      isEmpty,
    );
  });
  testWidgets(
    'shared-only partner appears in common company list without financial record',
    (t) async {
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture()..showTrade = false;
        await f.login();
      });
      await t.pumpWidget(
        MaterialApp(
          home: TradeCompanyPage(
            mode: TradeCompanyPageMode.customer,
            unified: true,
            repository: TradeCompanyRepository.forTesting(f.client),
            sharedRepository: f.repository,
          ),
        ),
      );
      await settle(t);
      expect(find.text('共有相手'), findsOneWidget);
      await t.tap(find.text('共有相手'));
      await t.pumpAndSettle();
      expect(find.text('取引会社'), findsOneWidget);
      expect(find.text('協力会社'), findsOneWidget);
      expect(find.text('共有会社'), findsOneWidget);
      expect(
        f.calls.any(
          (r) =>
              r.url.path.contains('save_trade') ||
              r.url.path.contains('request_trade_company_link'),
        ),
        false,
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
  testWidgets(
    'linked contact sharing action uses exact counterpart existing link',
    (t) async {
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture();
        await f.login();
      });
      await t.pumpWidget(
        MaterialApp(
          home: TradeCompanyPage(
            mode: TradeCompanyPageMode.customer,
            unified: true,
            repository: TradeCompanyRepository.forTesting(f.client),
            sharedRepository: f.repository,
          ),
        ),
      );
      await settle(t);
      await t.tap(find.text('既存会社'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('共有設定'));
      await t.tap(find.text('共有設定'));
      await settle(t);
      expect(find.byType(SharedCompanyDetail75), findsOneWidget);
      expect(find.text('共有相手'), findsWidgets);
      expect(
        f.calls.where(
          (r) =>
              r.url.path.endsWith('/shared_company_search75') ||
              r.url.path.endsWith('/request_shared_company75'),
        ),
        isEmpty,
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
  testWidgets(
    'unlinked local contact only pre-fills search and never binds by name',
    (t) async {
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture()..contactLinked = false;
        await f.login();
      });
      await t.pumpWidget(
        MaterialApp(
          home: TradeCompanyPage(
            mode: TradeCompanyPageMode.customer,
            unified: true,
            repository: TradeCompanyRepository.forTesting(f.client),
            sharedRepository: f.repository,
          ),
        ),
      );
      await settle(t);
      await t.tap(find.text('既存会社'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('共有設定'));
      await t.tap(find.text('共有設定'));
      await settle(t);
      expect(find.byType(SharedCompanyDirectory75), findsOneWidget);
      expect(find.byType(SharedCompanyDetail75), findsNothing);
      expect(
        f.calls.where(
          (r) =>
              r.url.path.endsWith('/request_shared_company75') ||
              r.url.path.endsWith('/shared_company_search75'),
        ),
        isEmpty,
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
  testWidgets('month before effective sharing date performs no read', (
    t,
  ) async {
    late Fixture f;
    await t.runAsync(() async {
      f = Fixture();
      await f.login();
    });
    await t.pumpWidget(
      MaterialApp(
        home: SharedCompanyDetail75(repository: f.repository, linkId: linkId),
      ),
    );
    await settle(t);
    final button = find.text('この月の共有情報を見る');
    await t.scrollUntilVisible(button, 300);
    final monthsBack =
        (DateTime.now().year - 2026) * 12 + DateTime.now().month - 10;
    for (var i = 0; i < monthsBack; i++) {
      await t.tap(find.byIcon(Icons.chevron_left));
      await t.pump();
    }
    await t.tap(button);
    await settle(t);
    expect(
      f.calls.where((r) => r.url.path.endsWith('/read_shared_company75')),
      isEmpty,
    );
    expect(find.textContaining('共有開始前の出勤は共有しません'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await t.runAsync(f.close);
  });
  test(
    'normal work details query preserves company/worker/day RLS scope and excludes money',
    () async {
      final f = Fixture();
      await f.login();
      addTearDown(f.close);
      await TodayAttendanceRepository.forTesting(
        f.client,
      ).loadWorkDetails(w1, DateTime(2026, 11, 27));
      final query = f.calls.last.url.queryParameters;
      expect(query['company_id'], 'eq.$company');
      expect(query['worker_id'], 'eq.$w1');
      expect(query['work_date'], 'eq.2026-11-27');
      expect(query['select'], contains('overtime_hours'));
      expect(query['select'], isNot(contains('rate')));
      expect(query['select'], isNot(contains('salary')));
    },
  );
  testWidgets(
    'own and subcontractor site/name drilldown is lazy and read-only',
    (t) async {
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture();
        await f.login();
      });
      final normal = NormalTodayFixture(f.client);
      await t.pumpWidget(
        MaterialApp(
          home: TodayAttendancePage(
            companyName: '自社名',
            allowShared: false,
            repository: normal,
          ),
        ),
      );
      await settle(t);
      expect(normal.detailReads, 0);
      expect(find.text('自社現場 / 自社名'), findsOneWidget);
      expect(find.text('自社作業員'), findsOneWidget);
      await t.tap(find.text('自社作業員'));
      await settle(t);
      expect(normal.detailReads, 1);
      expect(find.textContaining('0.5 人工'), findsOneWidget);
      expect(find.textContaining('残業 2h'), findsOneWidget);
      expect(find.textContaining('退勤 未記録'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
  test(
    'actual SQL synthetic responses roundtrip strict workspace search month today and idempotent mutation',
    () async {
      final samples =
          jsonDecode(
                File(
                  'test/fixtures/shared_company75_wire.json',
                ).readAsStringSync(),
              )
              as Map;
      expect(samples['syntheticFixtureOnly'], true);
      final ctx = Map<String, dynamic>.from(samples['context'] as Map);
      final client = SupabaseClient(
        'https://actual-wire.invalid',
        'fixture',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          final endpoint = r.url.path.split('/').last;
          final key = {
            'shared_company_workspace75': 'workspace',
            'shared_company_search75': 'search',
            'read_shared_company75': 'monthly',
            'shared_company_today75': 'today',
            'request_shared_company75': 'mutation',
          }[endpoint];
          if (key == null) throw StateError('unexpected endpoint $endpoint');
          final args = jsonDecode(r.body) as Map;
          expect(args['p_company_id'], ctx['companyId']);
          return http.Response(
            jsonEncode(samples[key]),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      await client.auth.setInitialSession(
        session(uid: ctx['actorId'] as String),
      );
      addTearDown(client.dispose);
      final repo = SharedCompanyRepository75(
        client,
        companyId: ctx['companyId'] as String,
      );
      final workspace = await repo.workspace();
      expect(workspace.links, isNotEmpty);
      final link = workspace.links.singleWhere((x) => x.id == ctx['linkId']);
      final view = await repo.read(
        link,
        DateTime.parse(ctx['month'] as String),
      );
      expect(view.attendance, isNotEmpty);
      final today = await repo.today(DateTime.parse(ctx['workDate'] as String));
      expect(today.groups, isNotEmpty);
      final candidates = await repo.search('会社');
      expect(candidates, isNotEmpty);
      await repo.request(
        candidates.first['company_id'] as String,
        DateTime.now().toUtc().add(const Duration(hours: 9)),
      );
    },
  );
  test(
    'final SQL explicit-binding workspace and CAS mutation roundtrip',
    () async {
      final samples =
          jsonDecode(
                File(
                  'test/fixtures/shared_company75_wire.json',
                ).readAsStringSync(),
              )
              as Map;
      final bundle = samples['workspaceWithExplicitBinding'] as Map;
      final ctx = samples['bindingMutationContext'] as Map;
      final response = Map<String, dynamic>.from(bundle['response'] as Map);
      final rows = (response['links'] as List).cast<Map>();
      final bound = rows.singleWhere((r) => r['id'] == ctx['linkId']);
      final contact = bound['local_trade_company_id'] as String;
      final client = SupabaseClient(
        'https://actual-binding.invalid',
        'fixture',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          final args = jsonDecode(r.body) as Map;
          expect(args['p_company_id'], ctx['companyId']);
          final binding = r.url.path.endsWith('/bind_shared_company_contact75');
          if (binding) {
            expect(args, {
              'p_company_id': ctx['companyId'],
              'p_link_id': ctx['linkId'],
              'p_expected_revision': ctx['expectedRevision'],
              'p_trade_company_id': contact,
            });
          }
          return http.Response(
            jsonEncode(binding ? samples['bindingMutation'] : response),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      await client.auth.setInitialSession(
        session(uid: ctx['actorId'] as String),
      );
      addTearDown(client.dispose);
      final repo = SharedCompanyRepository75(
        client,
        companyId: ctx['companyId'] as String,
      );
      final workspace = await repo.workspace();
      expect(
        workspace.links
            .singleWhere((r) => r.id == ctx['linkId'])
            .matchesContact(contact, ''),
        true,
      );
      // Model the pre-mutation revision named by the real SQL synthetic receipt.
      final before = SharedCompanyLink75({
        ...Map<String, dynamic>.from(bound),
        'revision': ctx['expectedRevision'],
        'local_trade_company_id': null,
      });
      await repo.bindContact(before, contact);
    },
  );
  testWidgets(
    'local company categories edit same ID through existing guarded writer without SKO approval',
    (t) async {
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture()..contactLinked = false;
        await f.login();
      });
      await t.pumpWidget(
        MaterialApp(
          home: TradeCompanyPage(
            mode: TradeCompanyPageMode.customer,
            unified: true,
            repository: TradeCompanyRepository.forTesting(f.client),
            sharedRepository: f.repository,
          ),
        ),
      );
      await settle(t);
      await t.tap(find.text('既存会社'));
      await t.pumpAndSettle();
      await t.tap(find.text('その他の操作'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('会社の区分を編集'),
        180,
        scrollable: find.byType(Scrollable).last,
        maxScrolls: 30,
      );
      await Scrollable.ensureVisible(
        t.element(find.text('会社の区分を編集')),
        alignment: 0.5,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('会社の区分を編集'));
      await t.pumpAndSettle();
      expect(
        t
            .widget<CheckboxListTile>(
              find.widgetWithText(CheckboxListTile, '取引会社'),
            )
            .value,
        true,
      );
      await t.tap(find.widgetWithText(CheckboxListTile, '協力会社'));
      await t.pump();
      await t.tap(find.widgetWithText(FilledButton, '保存'));
      await settle(t);
      final writes = f.calls
          .where((r) => r.url.path.endsWith('/save_trade_company_contact'))
          .toList();
      expect(writes.length, 1);
      final payload = (jsonDecode(writes.single.body) as Map)['p_data'] as Map;
      expect(payload['id'], 'contact1');
      expect(payload['trade_role'], 'both');
      expect(payload['notes'], 'existing notes');
      expect(payload.containsKey('daily_rate_yen'), false);
      expect(payload.containsKey('contract_method'), false);
      expect(
        f.calls.where(
          (r) =>
              r.url.path.endsWith('/request_trade_company_link') ||
              r.url.path.endsWith('/request_shared_company75'),
        ),
        isEmpty,
      );
      expect(find.text('既存会社'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
  test('request carries only the explicitly supplied origin contact', () async {
    final f = Fixture()..contactLinked = false;
    await f.login();
    addTearDown(f.close);
    await f.repository.workspace();
    await f.repository.search('共有');
    await f.repository.request(
      other,
      DateTime.now().toUtc().add(const Duration(hours: 9)),
      localTradeCompanyId: 'contact1',
    );
    final r = f.calls.last;
    expect(r.url.path, endsWith('/request_shared_company75'));
    expect((jsonDecode(r.body) as Map)['p_local_trade_company_id'], 'contact1');
    expect(f.localBinding, 'contact1');
    expect(f.calls.any((r) => r.url.path.contains('save_trade')), false);
  });
  testWidgets(
    'existing sharing relation requires explicit exact local contact confirmation',
    (t) async {
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture()..contactLinked = false;
        await f.login();
      });
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SharedCompanyDirectory75(
              repository: f.repository,
              initialTargetCompanyId: other,
              initialLocalTradeCompanyId: 'contact1',
              initialQuery: '既存会社',
            ),
          ),
        ),
      );
      await settle(t);
      expect(find.text('この登録会社に対応させる'), findsOneWidget);
      expect(
        f.calls.any(
          (r) => r.url.path.endsWith('/bind_shared_company_contact75'),
        ),
        false,
      );
      await t.tap(find.widgetWithText(FilledButton, '対応させる'));
      await settle(t);
      expect(find.byType(SharedCompanyDetail75), findsOneWidget);
      final bindings = f.calls
          .where((r) => r.url.path.endsWith('/bind_shared_company_contact75'))
          .toList();
      expect(bindings.length, 1);
      final args = jsonDecode(bindings.single.body) as Map;
      expect(args, {
        'p_company_id': company,
        'p_link_id': linkId,
        'p_expected_revision': 1,
        'p_trade_company_id': 'contact1',
      });
      final workspace = await t.runAsync(f.repository.workspace);
      expect(workspace!.links.single.matchesContact('contact1', ''), true);
      expect(
        workspace.links.single.settings.json,
        const SharedCompanySettings75().json,
      );
      expect(
        f.calls.any(
          (r) =>
              r.url.path.contains('save_trade') ||
              r.url.path.endsWith('/request_shared_company75'),
        ),
        false,
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
  testWidgets(
    'mobile layout keeps sharing controls and three today sections usable',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      late Fixture f;
      await t.runAsync(() async {
        f = Fixture();
        await f.login();
      });
      await t.pumpWidget(
        MaterialApp(
          home: SharedCompanyDetail75(repository: f.repository, linkId: linkId),
        ),
      );
      await settle(t);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpWidget(
        MaterialApp(
          home: TodayAttendancePage(
            companyId: company,
            companyName: '自社名',
            allowShared: true,
            repository: NormalTodayFixture(f.client),
            sharedRepository: f.repository,
          ),
        ),
      );
      await settle(t);
      expect(find.text('共有会社 1社'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.text('共有会社 1社'));
      await settle(t);
      expect(find.text('共有作業員'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(f.close);
    },
  );
}

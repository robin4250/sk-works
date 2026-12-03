import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/attendance_simple_batch134.dart';
import 'package:sk_works/features/attendance/attendance_simple_models134.dart';
import 'package:sk_works/features/attendance/attendance_management_repository.dart';
import 'package:sk_works/features/attendance/attendance_management_company_allowances.dart';
import 'package:sk_works/features/shared/company_allowance_label_repository.dart';

const _workers = [
  AttendanceManagementOption(id: 'w1', name: 'Alice'),
  AttendanceManagementOption(id: 'w2', name: 'Bob'),
];
const _sites = [AttendanceManagementOption(id: 'site', name: 'Site A')];
const _label = CompanyAllowanceLabel(
  id: '00000000-0000-4000-8000-000000000031',
  name: 'Iron',
  unit: 'day',
  generation: null,
  origin: 'company_common',
  registrationVersion: 1,
);

class SimpleFixture extends AttendanceManagementRepository {
  SimpleFixture(
    this.client, {
    this.existing = const {},
    this.protected = false,
    this.catalogGate,
  }) : super.forTesting(client);
  final SupabaseClient client;
  final Map<String, SimpleAttendanceExisting134> existing;
  final bool protected;
  final Completer<void>? catalogGate;
  final changes = StreamController<void>.broadcast();
  bool failSave = false;
  List<SimpleAttendanceDraft134>? saved;
  int saves = 0, catalogReads = 0;
  @override
  Stream<void> get simpleAuthChanges134 => changes.stream;
  @override
  Future<SimpleAttendanceSnapshot134> loadSimpleDay134(DateTime date) async =>
      SimpleAttendanceSnapshot134(
        companyId: 'company',
        actorId: 'actor',
        date: date,
        authorizationIdentity: this,
        existing: existing,
        candidateSites: const {'site'},
        protectedSites: protected ? const {'site'} : const {},
      );
  @override
  Future<AttendanceManagementAllowanceOptions> loadCompanyAllowanceOptions(
    Iterable<String> workerIds,
  ) async {
    catalogReads++;
    await catalogGate?.future;
    return AttendanceManagementAllowanceOptions(
      const CompanyAllowanceLabelSnapshot(
        companyId: 'company',
        version: 1,
        items: [_label],
      ),
      {
        for (final id in workerIds) id: {'company_common/${_label.id}'},
      },
    );
  }

  @override
  Future<int> applySimpleBatch134({
    required SimpleAttendanceSnapshot134 before,
    required String siteId,
    required List<SimpleAttendanceDraft134> members,
  }) async {
    saves++;
    if (failSave) throw StateError('unknown result');
    saved = List.of(members);
    return members.length;
  }
}

void main() {
  late SupabaseClient client;
  setUp(
    () => client = SupabaseClient(
      'https://fixture.invalid',
      'fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    ),
  );
  tearDown(() => client.dispose());
  Future<void> mount(
    WidgetTester t,
    SimpleFixture repo, {
    void Function(String?, DateTime)? details,
    List<AttendanceManagementOption> workers = _workers,
  }) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SimpleAttendanceBatch134(
            repository: repo,
            workers: workers,
            sites: _sites,
            initialDate: DateTime(2026, 12, 4),
            onOpenDetails: details ?? (_, __) {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> chooseSite(WidgetTester t) async {
    final entry = find.byKey(const ValueKey('simple-site-choice135'));
    await t.ensureVisible(entry);
    await t.tap(entry);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
    await t.pumpAndSettle();
  }

  Future<void> select(WidgetTester t, String name) async {
    final selected = find.ancestor(
      of: find.text(name),
      matching: find.byType(ListTile),
    );
    if (selected.evaluate().isNotEmpty &&
        find
            .descendant(of: selected.first, matching: find.byType(Checkbox))
            .evaluate()
            .isNotEmpty) {
      await t.tap(
        find.descendant(of: selected.first, matching: find.byType(Checkbox)),
      );
    } else {
      final entry = find.byKey(const ValueKey('simple-add-worker135'));
      await t.ensureVisible(entry);
      await t.tap(entry);
      await t.pumpAndSettle();
      final wheel = t.widget<CupertinoPicker>(
        find.byKey(const ValueKey('choice-wheel135')),
      );
      final children =
          (wheel.childDelegate as ListWheelChildListDelegate).children;
      final index = children.indexWhere(
        (child) =>
            (((child as Center).child as Padding).child as Text).data == name,
      );
      expect(index, greaterThanOrEqualTo(0));
      wheel.scrollController!.jumpToItem(index);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
    }
    await t.pumpAndSettle();
  }

  Finder save() => find.widgetWithText(FilledButton, '2人の内容を確認して登録');
  testWidgets(
    'worker wheel adds repeatedly without duplicates and cancellation changes nothing',
    (t) async {
      final repo = SimpleFixture(client);
      addTearDown(repo.changes.close);
      await mount(t, repo);
      expect(find.text('Alice'), findsNothing);
      expect(find.text('Bob'), findsNothing);
      await t.tap(find.byKey(const ValueKey('simple-add-worker135')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('choice-wheel-cancel135')));
      await t.pumpAndSettle();
      expect(find.byType(Checkbox), findsNothing);
      await select(t, 'Alice');
      await t.tap(find.byKey(const ValueKey('simple-add-worker135')));
      await t.pumpAndSettle();
      final wheel = t.widget<CupertinoPicker>(
        find.byKey(const ValueKey('choice-wheel135')),
      );
      expect(
        (wheel.childDelegate as ListWheelChildListDelegate).children.length,
        1,
      );
      expect(
        find
            .byKey(const ValueKey('choice-wheel-current135'))
            .evaluate()
            .single
            .widget,
        isA<Text>(),
      );
      expect(
        t
            .widget<Text>(find.byKey(const ValueKey('choice-wheel-current135')))
            .data,
        'Bob',
      );
      expect(find.text('追加'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      expect(find.byType(Checkbox), findsNWidgets(2));
      expect(
        t
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('simple-add-worker135')),
            )
            .onPressed,
        isNull,
      );
      await select(t, 'Alice');
      expect(find.text('Alice'), findsNothing);
      expect(find.text('Bob'), findsOneWidget);
      await select(t, 'Alice');
      expect(find.byType(Checkbox), findsNWidgets(2));
      expect(repo.saves, 0);
    },
  );
  testWidgets(
    'registered worker is excluded from add wheel and remains in existing section',
    (t) async {
      final repo = SimpleFixture(
        client,
        existing: {
          'w2': const SimpleAttendanceExisting134(
            workerId: 'w2',
            reason: 'attendance',
            allowanceNames: ['Saved'],
          ),
        },
      );
      addTearDown(repo.changes.close);
      await mount(t, repo);
      await t.tap(find.byKey(const ValueKey('simple-add-worker135')));
      await t.pumpAndSettle();
      final wheel = t.widget<CupertinoPicker>(
        find.byKey(const ValueKey('choice-wheel135')),
      );
      expect(
        (wheel.childDelegate as ListWheelChildListDelegate).children.length,
        1,
      );
      expect(
        t
            .widget<Text>(find.byKey(const ValueKey('choice-wheel-current135')))
            .data,
        'Alice',
      );
      await t.tap(find.byKey(const ValueKey('choice-wheel-cancel135')));
      await t.pumpAndSettle();
      expect(find.text('Bob'), findsOneWidget);
      expect(repo.saves, 0);
    },
  );
  testWidgets('candidate change discards a stale wheel result', (t) async {
    final repo = SimpleFixture(client);
    addTearDown(repo.changes.close);
    await mount(t, repo);
    await t.tap(find.byKey(const ValueKey('simple-add-worker135')));
    await t.pumpAndSettle();
    await mount(
      t,
      repo,
      workers: const [AttendanceManagementOption(id: 'w2', name: 'Bob')],
    );
    await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
    await t.pumpAndSettle();
    expect(find.byType(Checkbox), findsNothing);
    expect(repo.saves, 0);
  });
  testWidgets(
    'worker label change discards old choice even with identical IDs',
    (t) async {
      final repo = SimpleFixture(client);
      addTearDown(repo.changes.close);
      await mount(t, repo);
      await t.tap(find.byKey(const ValueKey('simple-add-worker135')));
      await t.pumpAndSettle();
      await mount(
        t,
        repo,
        workers: const [
          AttendanceManagementOption(id: 'w1', name: 'Changed Alice'),
          AttendanceManagementOption(id: 'w2', name: 'Bob'),
        ],
      );
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      expect(find.byType(Checkbox), findsNothing);
      expect(repo.saves, 0);
    },
  );
  testWidgets(
    'auth change while adding closes wheel without selecting a worker',
    (t) async {
      final repo = SimpleFixture(client);
      addTearDown(repo.changes.close);
      await mount(t, repo);
      await t.tap(find.byKey(const ValueKey('simple-add-worker135')));
      await t.pumpAndSettle();
      repo.changes.add(null);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('choice-wheel135')), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(repo.saves, 0);
    },
  );
  testWidgets('select site and members, adjust one name, confirm all once', (
    t,
  ) async {
    final repo = SimpleFixture(client);
    addTearDown(repo.changes.close);
    await mount(t, repo);
    await chooseSite(t);
    await t.pumpAndSettle();
    await select(t, 'Alice');
    await select(t, 'Bob');
    await t.tap(find.text('Alice'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, '0分').first);
    await t.pumpAndSettle();
    expect(find.text('Aliceさんの残業時間'), findsOneWidget);
    expect(find.text('Bobさんの残業時間'), findsNothing);
    expect(repo.saves, 0);
    await t.tap(find.text('キャンセル').last);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilterChip, 'Iron'));
    await t.pumpAndSettle();
    await t.tap(find.text('反映'));
    await t.pumpAndSettle();
    await t.tap(save());
    await t.pumpAndSettle();
    expect(find.text('全員1人工です。変更していない人は定時・追加手当なしで登録します。'), findsOneWidget);
    expect(repo.saves, 0);
    await t.tap(find.text('この内容で登録'));
    await t.pumpAndSettle();
    expect(repo.saves, 1);
    expect(repo.saved!.first.allowanceNames, ['Iron']);
    expect(repo.saved!.last.allowanceNames, isEmpty);
    expect(
      repo.catalogReads,
      2,
    ); // Initial load + post-save reload; popup never fetches.
  });
  testWidgets('cancelled per-person adjustments do not affect another member', (
    t,
  ) async {
    final repo = SimpleFixture(client);
    addTearDown(repo.changes.close);
    await mount(t, repo);
    await chooseSite(t);
    await select(t, 'Alice');
    await select(t, 'Bob');
    await t.tap(find.text('Alice'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilterChip, 'Iron'));
    await t.pumpAndSettle();
    await t.tap(find.text('キャンセル'));
    await t.pumpAndSettle();
    await t.tap(save());
    await t.pumpAndSettle();
    await t.tap(find.text('この内容で登録'));
    await t.pumpAndSettle();
    expect(repo.saved!.every((row) => row.allowanceNames.isEmpty), true);
  });
  testWidgets('catalog pending means no selection or registration', (t) async {
    final pending = Completer<void>();
    final repo = SimpleFixture(client, catalogGate: pending);
    addTearDown(repo.changes.close);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SimpleAttendanceBatch134(
            repository: repo,
            workers: _workers,
            sites: _sites,
            initialDate: DateTime(2026, 12, 4),
            onOpenDetails: (_, __) {},
          ),
        ),
      ),
    );
    await t.pump();
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(find.byType(Checkbox), findsNothing);
    pending.complete();
    await t.pumpAndSettle();
    expect(find.byType(Checkbox), findsNothing);
  });
  testWidgets('existing rows display exact values and lead to detailed edit', (
    t,
  ) async {
    String? worker;
    DateTime? date;
    final repo = SimpleFixture(
      client,
      existing: {
        'w2': const SimpleAttendanceExisting134(
          workerId: 'w2',
          reason: 'サイン・確定済みの日報があります',
          manDays: 1,
          overtimeHours: 1.5,
          earlyHours: 0,
          allowanceNames: ['Saved'],
        ),
      },
    );
    addTearDown(repo.changes.close);
    await mount(
      t,
      repo,
      details: (w, d) {
        worker = w;
        date = d;
      },
    );
    expect(find.byType(Checkbox), findsNothing);
    expect(find.textContaining('Saved'), findsOneWidget);
    expect(find.textContaining('1時間30分'), findsOneWidget);
    await t.tap(find.text('Bob'));
    await t.pumpAndSettle();
    expect(worker, 'w2');
    expect(date, DateTime(2026, 12, 4));
    expect(repo.saves, 0);
  });
  testWidgets('protected site disables the new insert path', (t) async {
    final repo = SimpleFixture(client, protected: true);
    addTearDown(repo.changes.close);
    await mount(t, repo);
    await chooseSite(t);
    await select(t, 'Alice');
    await select(t, 'Bob');
    expect(t.widget<FilledButton>(save()).onPressed, isNull);
    expect(repo.saves, 0);
  });
  testWidgets('session changes erase selections and prevent saving', (t) async {
    final repo = SimpleFixture(client);
    addTearDown(repo.changes.close);
    await mount(t, repo);
    await chooseSite(t);
    await select(t, 'Alice');
    await select(t, 'Bob');
    repo.changes.add(null);
    await t.pumpAndSettle();
    expect(find.text('Alice'), findsNothing);
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(find.text('ログイン状態が変わりました。勤怠管理を開き直してください。'), findsOneWidget);
  });
  testWidgets('small screen enlarged text can select, adjust and review', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final repo = SimpleFixture(client);
    addTearDown(repo.changes.close);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SimpleAttendanceBatch134(
            repository: repo,
            workers: _workers,
            sites: _sites,
            initialDate: DateTime(2026, 12, 4),
            onOpenDetails: (_, __) {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await chooseSite(t);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('simple-add-worker135')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await select(t, 'Alice');
    await t.tap(find.text('Alice'));
    await t.pumpAndSettle();
    expect(find.text('残業'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.text('キャンセル'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, '1人の内容を確認して登録'));
    await t.pumpAndSettle();
    expect(find.text('この内容で登録'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('ambiguous save cannot be repeated without a fresh read', (
    t,
  ) async {
    final repo = SimpleFixture(client)..failSave = true;
    addTearDown(repo.changes.close);
    await mount(t, repo);
    await chooseSite(t);
    await select(t, 'Alice');
    await select(t, 'Bob');
    await t.tap(save());
    await t.pumpAndSettle();
    await t.tap(find.text('この内容で登録'));
    await t.pumpAndSettle();
    expect(repo.saves, 1);
    expect(t.widget<FilledButton>(save()).onPressed, isNull);
    expect(find.text('登録結果を確認できません。再読み込みして確認してください。'), findsOneWidget);
  });
  testWidgets('background closes the owned confirmation and clears selection', (
    t,
  ) async {
    final repo = SimpleFixture(client);
    addTearDown(repo.changes.close);
    await mount(t, repo);
    await chooseSite(t);
    await select(t, 'Alice');
    await select(t, 'Bob');
    await t.tap(save());
    await t.pumpAndSettle();
    expect(find.text('この内容で登録'), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pumpAndSettle();
    expect(find.text('この内容で登録'), findsNothing);
    expect(repo.saves, 0);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
  });
  testWidgets(
    'removing the parent closes its popup without popping another root dialog',
    (t) async {
      final repo = SimpleFixture(client);
      addTearDown(repo.changes.close);
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: visible,
            builder: (_, show, __) => Scaffold(
              body: show
                  ? SimpleAttendanceBatch134(
                      repository: repo,
                      workers: _workers,
                      sites: _sites,
                      initialDate: DateTime(2026, 12, 4),
                      onOpenDetails: (_, __) {},
                    )
                  : const Text('Parent boundary'),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await chooseSite(t);
      await select(t, 'Alice');
      await t.tap(find.text('Alice'));
      await t.pumpAndSettle();
      expect(find.text('反映'), findsOneWidget);
      visible.value = false;
      await t.pumpAndSettle();
      expect(find.text('反映'), findsNothing);
      expect(find.text('Parent boundary'), findsOneWidget);
      expect(repo.saves, 0);
    },
  );
  test(
    'per-person payload keeps different overtime, guarded insert and no invented clocks',
    () {
      final rows = [
        const SimpleAttendanceDraft134(workerId: 'a', overtimeHours: 1),
        const SimpleAttendanceDraft134(workerId: 'b', earlyHours: .5),
      ];
      final payload = rows
          .map((row) => row.toItem(date: DateTime(2026, 12, 4), siteId: 'site'))
          .toList();
      expect(payload.first['overtime_hours'], 1);
      expect(payload.last['overtime_hours'], 0);
      expect(payload.last['early_hours'], .5);
      expect(
        payload.every(
          (row) =>
              row['expected_absent'] == true &&
              row['clock_in'] == null &&
              row['clock_out'] == null,
        ),
        true,
      );
      expect(
        () => const SimpleAttendanceDraft134(
          workerId: 'a',
          earlyHours: double.nan,
        ).toItem(date: DateTime.now(), siteId: 'site'),
        throwsFormatException,
      );
    },
  );
  test(
    'one existing protected management call submits the whole batch',
    () async {
      const actor = '00000000-0000-4000-8000-000000000001',
          company = '00000000-0000-4000-8000-000000000002';
      final calls = <http.Request>[];
      late SupabaseClient live;
      String enc(Object v) =>
          base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
      live = SupabaseClient(
        'https://mock.invalid',
        'fixture',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          calls.add(request);
          Object value;
          switch (request.url.path) {
            case '/auth/v1/token':
              value = {
                'access_token':
                    '${enc({'alg': 'HS256'})}.${enc({'sub': actor, 'session_id': actor, 'role': 'authenticated', 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.fixture',
                'refresh_token': 'fixture',
                'token_type': 'bearer',
                'expires_in': 3600,
                'user': {
                  'id': actor,
                  'aud': 'authenticated',
                  'role': 'authenticated',
                  'created_at': '2026-01-01T00:00:00Z',
                },
              };
            case '/rest/v1/company_members':
              value = [
                {'company_id': company, 'role': 'admin'},
              ];
            case '/rest/v1/rpc/current_feature_permissions':
              value = {'can_manage_attendance': true};
            case '/rest/v1/rpc/attendance_simple_input134_capabilities':
              value = {'contract_version': 0, 'insert_only_guard': false};
            case '/rest/v1/rpc/force_manage_attendance':
              value = 2;
            default:
              throw StateError('Unexpected ${request.url.path}');
          }
          return http.Response(
            jsonEncode(value),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(live.dispose);
      await live.auth.signInWithPassword(
        email: 'fixture@example.invalid',
        password: 'fixture',
      );
      final repo = AttendanceManagementRepository.forTesting(live);
      final before = SimpleAttendanceSnapshot134(
        companyId: company,
        actorId: actor,
        date: DateTime(2026, 12, 4),
        authorizationIdentity: live.auth.currentSession!,
        existing: const {},
        candidateSites: const {},
        protectedSites: const {},
      );
      final count = await repo.applySimpleBatch134(
        before: before,
        siteId: 'site',
        members: const [
          SimpleAttendanceDraft134(workerId: 'a', overtimeHours: 1),
          SimpleAttendanceDraft134(workerId: 'b', earlyHours: .5),
        ],
      );
      await expectLater(
        repo.loadSimpleDay134(DateTime(2026, 12, 4)),
        throwsStateError,
      );
      expect(
        calls.where(
          (request) => request.url.path.endsWith('/attendance_entries'),
        ),
        isEmpty,
      );
      final stale = SimpleAttendanceSnapshot134(
        companyId: company,
        actorId: actor,
        date: DateTime(2026, 12, 4),
        authorizationIdentity: Object(),
        existing: const {},
        candidateSites: const {},
        protectedSites: const {},
      );
      await expectLater(
        repo.applySimpleBatch134(
          before: stale,
          siteId: 'site',
          members: const [SimpleAttendanceDraft134(workerId: 'a')],
        ),
        throwsStateError,
      );
      expect(count, 2);
      final writes = calls
          .where((r) => r.url.path.endsWith('/force_manage_attendance'))
          .toList();
      expect(writes, hasLength(1));
      final items = (jsonDecode(writes.single.body) as Map)['p_items'] as List;
      expect(items[0]['overtime_hours'], 1);
      expect(items[1]['early_hours'], .5);
      expect(items.every((row) => row['expected_absent'] == true), true);
    },
  );
}

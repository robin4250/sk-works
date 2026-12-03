import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/company_attendance_overview.dart';
import 'package:sk_works/features/attendance/company_attendance_month_view.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_page.dart';
import 'package:sk_works/features/attendance/attendance_worker_list_page.dart';
import 'package:sk_works/features/attendance/attendance_display_name_repository.dart';
import 'package:sk_works/features/attendance/attendance_shift_occurrence.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

AttendanceOverviewPerson person(
  String id,
  String name, {
  String? surname,
  String? given,
}) => AttendanceOverviewPerson(
  id: 'employee:$id',
  name: name,
  companyLabel: '自社',
  worker: AttendanceWorker(id: id, name: name),
  surname: surname,
  givenName: given,
);
WorkerAttendanceMonth monthData(DateTime month, {String site = '現場A'}) =>
    WorkerAttendanceMonth(
      year: month.year,
      month: month.month,
      days: {
        DateTime(month.year, month.month, 15): WorkerAttendanceDay(
          date: DateTime(month.year, month.month, 15),
          siteName: site,
          manDays: 1,
        ),
      },
    );
CompanyAttendanceOverview data({
  int count = 1,
  int day = 15,
  List<WorkerAttendanceShift> shifts = const [],
  int allowanceYen = 0,
  double overtimeHours = 0,
  List<String> allowanceNames = const [],
}) {
  final people = List.generate(
    count,
    (i) => person('$i', '氏名$i', surname: '名字$i'),
  );
  final date = DateTime(2026, 11, day);
  return CompanyAttendanceOverview(
    month: DateTime(2026, 11),
    scope: 'actor/sid/company',
    people: people,
    days: {
      date: [
        for (final p in people)
          AttendanceOverviewEntry(
            person: p,
            day: WorkerAttendanceDay(
              date: date,
              manDays: 1,
              siteName: '現場A',
              shifts: shifts,
              allowanceYen: allowanceYen,
              overtimeHours: overtimeHours,
              allowanceNames: allowanceNames,
            ),
          ),
      ],
    },
  );
}

class FakeRepository extends WorkerAttendanceSheetRepository {
  FakeRepository()
    : super.forClient(
        SupabaseClient(
          'https://example.invalid',
          'test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );
  final auth = StreamController<AuthState>.broadcast();
  String actor = 'actor/sid';
  String company = 'company';
  final requested = <int>[];
  final pending = <int, Completer<WorkerAttendanceMonth>>{};
  bool delayed = false;
  bool fail = false;
  Set<String> hidden = {};
  List<AttendanceWorker> employees = [
    const AttendanceWorker(id: 'one', name: '正式氏名'),
  ];
  @override
  String? get currentAttendanceActor => actor;
  @override
  Stream<AuthState> get partnerAuthChanges => auth.stream;
  @override
  Future<String> overviewReadScope() async => '$actor/$company';
  @override
  bool overviewActorIsCurrent(String scope) => scope == '$actor/$company';
  @override
  Future<List<AttendanceWorker>> loadCompanyWorkers() async => employees;
  @override
  Future<List<PartnerAttendanceWorker>> loadPartnerWorkers({
    DateTime? month,
  }) async => [];
  @override
  Future<Set<String>> overviewReplacedEmployeeIds(
    DateTime month,
    List<PartnerAttendanceWorker> partners,
  ) async => hidden;
  @override
  Future<WorkerAttendanceMonth> loadMonth(
    DateTime month, {
    String? workerId,
  }) async {
    requested.add(month.month);
    if (fail) throw StateError('denied');
    if (delayed) return (pending[month.month] ??= Completer()).future;
    return monthData(month);
  }
}

class FakeNames extends AttendanceDisplayNameRepository {
  FakeNames()
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );
  bool editable = true;
  final loadedMonths = <int>[];
  Map<String, AttendanceDisplayNameParts> values = {};
  @override
  bool get canReadCurrent => true;
  @override
  bool get canEdit => editable;
  @override
  String? get companyId => 'company';
  @override
  void clear() {}
  @override
  Future<Map<String, AttendanceDisplayNameParts>> load(DateTime month) async {
    loadedMonths.add(month.month);
    return values;
  }

  @override
  Future<Map<String, AttendanceDisplayNameParts>> save(
    String id,
    DateTime month, {
    required String surname,
    required String givenName,
  }) async {
    values = {...values, id: (surname: surname, givenName: givenName)};
    return values;
  }
}

void main() {
  test(
    'only explicit display names shorten; surname collisions extend graphemes',
    () {
      final labels = attendanceOverviewLabels([
        person('a', '長谷川 慎之助'),
        person('b', '齊藤竜一'),
        person('c', '別名1', surname: '長谷川', given: '慎之助'),
        person('d', '別名2', surname: '長谷川', given: '慎太郎'),
        person('e', '別名3', surname: '齊藤', given: '😊太'),
        person('f', '別名4', surname: '齊藤', given: '😊次'),
      ]);
      expect(labels['employee:a'], '長谷川 慎之助');
      expect(labels['employee:b'], '齊藤竜一');
      expect(labels['employee:c'], '長谷川慎之');
      expect(labels['employee:d'], '長谷川慎太');
      expect(labels['employee:e'], '齊藤😊太');
      expect(labels['employee:f'], '齊藤😊次');
    },
  );
  test(
    'identical display labels remain distinguishable and order independent',
    () {
      final a = person('a', '社員A', surname: '鈴木', given: '太郎');
      final b = person('b', '社員B', surname: '鈴木', given: '太郎');
      expect(
        attendanceOverviewLabels([a, b]),
        attendanceOverviewLabels([b, a]),
      );
      expect(attendanceOverviewLabels([a, b]).values.toSet().length, 2);
    },
  );
  test(
    'aliases hide only server-confirmed replacements; read failures do not become empty',
    () async {
      final repo = FakeRepository()
        ..employees = [
          const AttendanceWorker(id: 'old', name: '旧'),
          const AttendanceWorker(id: 'new', name: '新'),
        ]
        ..hidden = {'old'};
      final snapshot = await CompanyAttendanceOverviewLoader(
        repo,
      ).load(DateTime(2026, 11));
      expect(snapshot.people.map((p) => p.workerId), ['new']);
      repo.fail = true;
      await expectLater(
        CompanyAttendanceOverviewLoader(repo).load(DateTime(2026, 11)),
        throwsStateError,
      );
      await repo.auth.close();
    },
  );
  test('in-flight company change aborts whole overview', () async {
    final repo = FakeRepository()..delayed = true;
    final future = CompanyAttendanceOverviewLoader(
      repo,
    ).load(DateTime(2026, 11));
    await Future<void>.delayed(Duration.zero);
    repo.company = 'other';
    repo.pending[11]!.complete(monthData(DateTime(2026, 11)));
    await expectLater(future, throwsStateError);
    await repo.auth.close();
  });
  testWidgets(
    'monthly name hover shows full name company allowances and overtime',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompanyAttendanceMonthView(
              data: data(allowanceNames: ['鉄骨手当'], overtimeHours: 1.5),
              companyName: 'すみだ建設株式会社',
              today: DateTime(2026, 11, 15),
              onOpenPerson: (_, __) {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final name = find.byKey(const ValueKey('overview-person-15-employee:0'));
      final tooltip = find.ancestor(of: name, matching: find.byType(Tooltip));
      expect(
        t.widget<Tooltip>(tooltip).message,
        '氏名0\nすみだ建設株式会社\n勤務: 通常出勤\n現場: 現場A\n手当: 鉄骨手当\n残業: 1.5時間',
      );
      final state = t.state<TooltipState>(tooltip);
      state.ensureTooltipVisible();
      await t.pumpAndSettle();
      expect(
        find.text('氏名0\nすみだ建設株式会社\n勤務: 通常出勤\n現場: 現場A\n手当: 鉄骨手当\n残業: 1.5時間'),
        findsOneWidget,
      );
      expect(find.text('名字0'), findsOneWidget);
    },
  );
  for (final day in [1, 15, 30]) {
    testWidgets('today $day centered including month boundaries', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompanyAttendanceMonthView(
              data: data(day: day),
              today: DateTime(2026, 11, day),
              onOpenPerson: (_, __) {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final row = t.getRect(find.byKey(ValueKey('overview-day-$day')));
      final viewport = t.getRect(
        find.byKey(const ValueKey('company-month-days')),
      );
      expect((row.center.dy - viewport.center.dy).abs(), lessThan(2));
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'five rows collapse at narrow width; expansion restores all people',
    (t) async {
      t.view.physicalSize = const Size(320, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompanyAttendanceMonthView(
              data: data(count: 60),
              today: DateTime(2026, 11, 15),
              onOpenPerson: (_, __) {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('overview-person-15-employee:59')),
        findsNothing,
      );
      await t.tap(find.byKey(const ValueKey('overview-expand-15')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('overview-person-15-employee:59')),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('narrow and enlarged text keep date/name cards inside viewport', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: CompanyAttendanceMonthView(
            data: data(count: 12),
            today: DateTime(2026, 11, 15),
            onOpenPerson: (_, __) {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    final rect = t.getRect(
      find.byKey(const ValueKey('overview-person-15-employee:0')),
    );
    expect(rect.right, lessThanOrEqualTo(320));
  });
  testWidgets(
    'day and night show two names with shift-specific details and one person',
    (t) async {
      WorkerAttendanceShift shift(
        String id,
        AttendanceWorkCategory category,
        String site,
      ) => WorkerAttendanceShift(
        entryId: id,
        date: DateTime(2026, 11, 15),
        category: category,
        manDays: 1,
        overtimeHours: 2,
        earlyHours: .5,
        nightHours: 0,
        allowanceYen: 2000,
        allowanceNames: [
          category == AttendanceWorkCategory.day ? '鉄骨手当' : 'PC手当',
        ],
        siteName: site,
      );
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompanyAttendanceMonthView(
              data: data(
                shifts: [
                  shift('d', AttendanceWorkCategory.day, '日現場'),
                  shift('n', AttendanceWorkCategory.night, '夜現場'),
                ],
              ),
              today: DateTime(2026, 11, 15),
              onOpenPerson: (_, __) {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('1人'), findsOneWidget);
      expect(find.text('名字0'), findsNWidgets(2));
      final dayName = find.byKey(
        const ValueKey('overview-person-15-employee:0-day'),
      );
      final nightName = find.byKey(
        const ValueKey('overview-person-15-employee:0-night'),
      );
      final dayTip = t
          .widget<Tooltip>(
            find.ancestor(of: dayName, matching: find.byType(Tooltip)),
          )
          .message!;
      final nightTip = t
          .widget<Tooltip>(
            find.ancestor(of: nightName, matching: find.byType(Tooltip)),
          )
          .message!;
      expect(dayTip, contains('勤務: 通常出勤\n現場: 日現場'));
      expect(dayTip, contains('手当: 鉄骨手当'));
      expect(dayTip, isNot(contains('PC手当')));
      expect(nightTip, contains('勤務: 夜勤\n現場: 夜現場'));
      expect(nightTip, contains('手当: PC手当'));
      expect(nightTip, isNot(contains('鉄骨手当')));
      await t.tap(nightName);
      await t.pumpAndSettle();
      expect(find.textContaining('日勤 · 日現場'), findsNothing);
      expect(find.textContaining('夜勤 · 夜現場'), findsOneWidget);
      expect(find.text('当日の手当: PC手当'), findsOneWidget);
      expect(find.textContaining('残業: 2.0h'), findsOneWidget);
      expect(find.textContaining('退勤:'), findsNothing);
    },
  );
  testWidgets('legacy allowance without a label is not reported as none', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompanyAttendanceMonthView(
            data: data(allowanceYen: 2000),
            today: DateTime(2026, 11, 15),
            onOpenPerson: (_, __) {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('当日の手当:'), findsNothing);
    await t.tap(find.byKey(const ValueKey('overview-person-15-employee:0')));
    await t.pumpAndSettle();
    expect(find.text('当日の手当: あり（項目名未登録）'), findsOneWidget);
    expect(find.textContaining('2000'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets('weekly swipe and tab selection stay synchronized', (t) async {
    var selected = 0;
    late StateSetter update;
    await t.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (c, set) {
            update = set;
            return Scaffold(
              body: Column(
                children: [
                  Text('tab:$selected'),
                  Expanded(
                    child: AttendanceWeekPager(
                      selected: selected,
                      onChanged: (i) => set(() => selected = i),
                      children: List.generate(
                        5,
                        (i) => Center(child: Text('week:$i')),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    await t.drag(
      find.byKey(const ValueKey('attendance-week-pager')),
      const Offset(-600, 0),
    );
    await t.pumpAndSettle();
    expect(find.text('tab:1'), findsOneWidget);
    expect(find.text('week:1'), findsOneWidget);
    update(() => selected = 4);
    await t.pumpAndSettle();
    expect(find.text('week:4'), findsOneWidget);
    await t.drag(
      find.byKey(const ValueKey('attendance-week-pager')),
      const Offset(600, 0),
    );
    await t.pumpAndSettle();
    expect(find.text('tab:3'), findsOneWidget);
  });
  testWidgets(
    'month navigation ignores stale individual response and selects safe week',
    (t) async {
      final repo = FakeRepository()..delayed = true;
      await t.pumpWidget(
        MaterialApp(
          home: WorkerAttendanceSheetPage(
            workerId: 'one',
            initialMonth: DateTime(2026, 11, 30),
            repository: repo,
          ),
        ),
      );
      await t.pump();
      await t.tap(find.byTooltip('次の月'));
      await t.pump();
      repo.pending[12]!.complete(monthData(DateTime(2026, 12), site: '新しい月'));
      await t.pumpAndSettle();
      repo.pending[11]!.complete(monthData(DateTime(2026, 11), site: '古い月'));
      await t.pumpAndSettle();
      expect(find.textContaining('古い月'), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await repo.auth.close();
    },
  );
  testWidgets(
    'display name editor saves explicit fields without changing registered name',
    (t) async {
      final repo = FakeRepository();
      final names = FakeNames();
      await t.pumpWidget(
        MaterialApp(
          home: AttendanceWorkerListPage(
            repository: repo,
            displayNameRepository: names,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('attendance-display-names')));
      await t.pumpAndSettle();
      await t.tap(find.text('正式氏名'));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('attendance-display-surname')),
        '表示姓',
      );
      await t.enterText(
        find.byKey(const ValueKey('attendance-display-given')),
        '表示名',
      );
      await t.tap(find.text('保存'));
      await t.pumpAndSettle();
      expect(names.values['one'], (surname: '表示姓', givenName: '表示名'));
      expect(repo.employees.single.name, '正式氏名');
      await t.pumpWidget(const SizedBox());
      await repo.auth.close();
    },
  );
  testWidgets('logout removes monthly data and an open day detail', (t) async {
    final repo = FakeRepository();
    await t.pumpWidget(
      MaterialApp(
        home: AttendanceWorkerListPage(
          repository: repo,
          initialMonth: DateTime(2026, 11),
          displayNameRepository: FakeNames(),
        ),
      ),
    );
    await t.pumpAndSettle();
    // Compact the search controls so the calendar has a usable small-screen viewport.
    await t.tap(find.text('表示・検索'));
    await t.pumpAndSettle();
    // Current month can be scrolled without a fresh server read.
    final scroll = find.byKey(const ValueKey('company-month-days'));
    await t.pump();

    final personButton = find.byWidgetPredicate((widget) => widget.key is ValueKey<String> && (widget.key as ValueKey<String>).value.startsWith('overview-person-15-employee:one'));
    await t.scrollUntilVisible(
      personButton,
      200,
      scrollable: find
          .descendant(of: scroll, matching: find.byType(Scrollable))
          .first,
    );
    await t.pumpAndSettle();
    await t.tap(personButton);
    await t.pumpAndSettle();
    expect(find.text('正式氏名'), findsWidgets);
    repo.actor = 'new-user/new-sid';
    repo.auth.add(AuthState(AuthChangeEvent.signedOut, null));
    await t.pumpAndSettle();
    expect(find.text('正式氏名'), findsNothing);
    expect(find.byKey(const ValueKey('company-month-days')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await repo.auth.close();
  });
  testWidgets(
    'individual attendance disappears immediately on a changed session',
    (t) async {
      final repo = FakeRepository();
      await t.pumpWidget(
        MaterialApp(
          home: WorkerAttendanceSheetPage(
            workerId: 'one',
            initialMonth: DateTime(2026, 11, 15),
            repository: repo,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('現場A'), findsOneWidget);
      repo.actor = 'new-user/new-sid';
      repo.auth.add(AuthState(AuthChangeEvent.signedOut, null));
      await t.pumpAndSettle();
      expect(find.text('現場A'), findsNothing);
      expect(find.byKey(const ValueKey('attendance-week-pager')), findsNothing);
      await t.pumpWidget(const SizedBox());
      await repo.auth.close();
    },
  );
  testWidgets('English monthly overview fits narrow screen with large text', (
    t,
  ) async {
    final old = SkoLanguageController.pack.value;
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    addTearDown(() => SkoLanguageController.pack.value = old);
    t.view.physicalSize = const Size(320, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: CompanyAttendanceMonthView(
            data: data(count: 12),
            today: DateTime(2026, 11, 15),
            onOpenPerson: (_, __) {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Today'), findsWidgets);
    expect(t.takeException(), isNull);
  });
  testWidgets('readonly display-name scope cannot open a writer dialog', (
    t,
  ) async {
    final repo = FakeRepository();
    final names = FakeNames()..editable = false;
    await t.pumpWidget(
      MaterialApp(
        home: AttendanceWorkerListPage(
          repository: repo,
          displayNameRepository: names,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('attendance-display-names')));
    await t.pumpAndSettle();
    await t.tap(find.text('正式氏名'));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('attendance-display-surname')),
      findsNothing,
    );
    expect(names.values, isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    await repo.auth.close();
  });
  testWidgets(
    'late previous-month overview does not overwrite new month or name scope',
    (t) async {
      final repo = FakeRepository()..delayed = true;
      final names = FakeNames();
      final now = DateTime.now();
      final next = DateTime(now.year, now.month + 1);
      await t.pumpWidget(
        MaterialApp(
          home: AttendanceWorkerListPage(
            repository: repo,
            displayNameRepository: names,
          ),
        ),
      );
      await t.pump();
      await t.tap(find.byTooltip('次の月'));
      await t.pump();
      repo.pending[next.month]!.complete(monthData(next));
      await t.pumpAndSettle();
      repo.pending[now.month]!.complete(
        monthData(DateTime(now.year, now.month)),
      );
      await t.pumpAndSettle();
      expect(
        t
            .widget<CompanyAttendanceMonthView>(
              find.byType(CompanyAttendanceMonthView),
            )
            .data
            .month,
        next,
      );
      expect(names.loadedMonths, [next.month]);
      await t.pumpWidget(const SizedBox());
      await repo.auth.close();
    },
  );
}

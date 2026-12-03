import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/paid_work_hours_repository.dart';
import 'package:sk_works/features/daily_reports/daily_report_hours_fixup135.dart';

PaidWorkHoursSnapshot hours({
  String worker = 'worker',
  double? value,
  bool editable = true,
  bool v2 = false,
}) => PaidWorkHoursSnapshot(
  actorId: 'actor',
  companyId: 'company',
  workerId: worker,
  reportId: 'report',
  workDate: DateTime(2026, 12, 4),
  revision: value == null ? 0 : 1,
  scopeFingerprint: 'scope',
  hoursRequired: true,
  editable: editable,
  sourceBlocked: false,
  inputScopeCurrent: true,
  sourceReasons: const [],
  hours: value,
  contractVersion: v2 ? 2 : 1,
  firstReporterCoversWorkOnly: v2,
);

class HoursRepository extends Fake implements PaidWorkHoursRepository {
  Map<String, PaidWorkHoursSnapshot> values = {'worker': hours()};
  int loads = 0, saves = 0;
  bool failLoads = false, failAfterSave = false;
  Completer<PaidWorkHoursSnapshot>? savePending;
  @override
  Future<PaidWorkHoursSnapshot> load({
    required String companyId,
    required String workerId,
    required String reportId,
  }) async {
    loads++;
    if (failLoads) throw StateError('unavailable');
    return values[workerId]!;
  }

  @override
  Future<PaidWorkHoursSnapshot> save(
    PaidWorkHoursSnapshot before,
    String text,
  ) async {
    saves++;
    if (savePending != null) return savePending!.future;
    expect(before.revision, values[before.workerId]!.revision);
    final saved = hours(worker: before.workerId, value: double.parse(text));
    values[before.workerId] = saved;
    if (failAfterSave) failLoads = true;
    return saved;
  }
}

void main() {
  late HoursRepository repository;
  bool current = true;
  bool? result;
  Future<void> mount(
    WidgetTester t, {
    Map<String, String> names = const {'worker': '齊藤'},
    bool supervisor = false,
    GlobalKey<NavigatorState>? navigatorKey,
  }) async {
    repository = HoursRepository();
    current = true;
    result = null;
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDailyReportHoursFixup135(
                  context,
                  repository: repository,
                  companyId: 'company',
                  reportId: 'report',
                  workerNames: names,
                  forSupervisor: supervisor,
                  isCurrent: () => current,
                );
              },
              child: const Text('サインへ'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> open(WidgetTester t) async {
    await t.tap(find.text('サインへ'));
    await t.pumpAndSettle();
  }

  testWidgets(
    'only missing person appears; save fresh-load and explicit continue are required',
    (t) async {
      await mount(t, names: const {'worker': '齊藤', 'ready': '完了者'});
      repository.values['ready'] = hours(worker: 'ready', value: 8);
      await open(t);
      expect(find.text('齊藤'), findsOneWidget);
      expect(find.text('完了者'), findsNothing);
      expect(repository.saves, 0);
      expect(result, isNull);
      await t.enterText(
        find.byKey(const ValueKey('paid-work-hours-input')),
        '7.5',
      );
      await t.tap(find.text('実勤務時間を保存'));
      await t.pumpAndSettle();
      expect(repository.saves, 1);
      expect(repository.loads, 4);
      expect(result, isNull);
      await t.tap(find.text('確認してサインへ'));
      await t.pumpAndSettle();
      expect(result, true);
      expect(repository.loads, 6);
    },
  );

  testWidgets('close keeps blank hours and never writes zero', (t) async {
    await mount(t);
    await open(t);
    await t.tap(find.text('閉じる'));
    await t.pumpAndSettle();
    expect(result, false);
    expect(repository.saves, 0);
    expect(repository.values['worker']!.hours, isNull);
  });

  testWidgets('readonly member remains waiting and cannot continue', (t) async {
    await mount(t);
    repository.values['worker'] = hours(editable: false);
    await open(t);
    expect(find.text('本人の確認待ち'), findsOneWidget);
    final button = t.widget<FilledButton>(
      find.widgetWithText(FilledButton, '確認してサインへ'),
    );
    expect(button.onPressed, isNull);
    expect(repository.saves, 0);
    await t.tap(find.text('閉じる'));
    await t.pumpAndSettle();
  });

  testWidgets(
    'work-only first signer is exempt but supervisor still needs hours',
    (t) async {
      await mount(t);
      repository.values['worker'] = hours(v2: true);
      await open(t);
      expect(find.byKey(const ValueKey('paid-work-hours-input')), findsNothing);
      await t.tap(find.text('確認してサインへ'));
      await t.pumpAndSettle();
      expect(result, true);
      expect(repository.saves, 0);
      await mount(t, supervisor: true);
      repository.values['worker'] = hours(v2: true);
      await open(t);
      expect(
        find.byKey(const ValueKey('paid-work-hours-input')),
        findsOneWidget,
      );
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
    },
  );

  testWidgets('unknown fresh load after saved response never allows signing', (
    t,
  ) async {
    await mount(t);
    repository.failAfterSave = true;
    await open(t);
    await t.enterText(find.byKey(const ValueKey('paid-work-hours-input')), '8');
    await t.tap(find.text('実勤務時間を保存'));
    await t.pumpAndSettle();
    expect(find.textContaining('保存状態を確認できません'), findsOneWidget);
    expect(
      t
          .widget<FilledButton>(find.widgetWithText(FilledButton, '確認してサインへ'))
          .onPressed,
      isNull,
    );
    expect(result, isNull);
    await t.tap(find.text('閉じる'));
    await t.pumpAndSettle();
  });

  testWidgets('final fresh check refuses hours changed after ready display', (
    t,
  ) async {
    await mount(t);
    repository.values['worker'] = hours(value: 8);
    await open(t);
    repository.values['worker'] = hours();
    await t.tap(find.text('確認してサインへ'));
    await t.pumpAndSettle();
    expect(result, isNull);
    expect(find.byKey(const ValueKey('paid-work-hours-input')), findsOneWidget);
    expect(repository.saves, 0);
    await t.tap(find.text('閉じる'));
    await t.pumpAndSettle();
  });
  testWidgets(
    'in-flight save cannot reopen or approve after scope invalidation',
    (t) async {
      await mount(t);
      repository.savePending = Completer<PaidWorkHoursSnapshot>();
      await open(t);
      await t.enterText(
        find.byKey(const ValueKey('paid-work-hours-input')),
        '8',
      );
      await t.tap(find.text('実勤務時間を保存'));
      await t.pump();
      current = false;
      await t.pump(const Duration(milliseconds: 150));
      await t.pumpAndSettle();
      expect(result, false);
      repository.savePending!.complete(hours(value: 8));
      await t.pumpAndSettle();
      expect(result, false);
      expect(find.byType(AlertDialog), findsNothing);
      expect(repository.saves, 1);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'scope or same-actor session invalidation closes only owned dialog',
    (t) async {
      await mount(t);
      await open(t);
      current = false;
      await t.pump(const Duration(milliseconds: 150));
      await t.pumpAndSettle();
      expect(result, false);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('サインへ'), findsOneWidget);
      expect(repository.saves, 0);
    },
  );

  testWidgets(
    'parent route removal removes dialog without popping replacement route',
    (t) async {
      final navigator = GlobalKey<NavigatorState>();
      await mount(t, navigatorKey: navigator);
      final owner = navigator
          .currentState!
          .widget
          .pages; // Navigator route captured below.
      expect(owner, isEmpty);
      await open(t);
      navigator.currentState!.pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('別の画面')),
        ),
        (_) => false,
      );
      await t.pumpAndSettle();
      await t.pump(const Duration(milliseconds: 150));
      await t.pumpAndSettle();
      expect(result, false);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('別の画面'), findsOneWidget);
    },
  );

  testWidgets('narrow enlarged keyboard layout remains scrollable', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    repository = HoursRepository();
    current = true;
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.6),
            viewInsets: const EdgeInsets.only(bottom: 180),
          ),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDailyReportHoursFixup135(
                  context,
                  repository: repository,
                  companyId: 'company',
                  reportId: 'report',
                  workerNames: const {'worker': '齊藤'},
                  forSupervisor: false,
                  isCurrent: () => current,
                );
              },
              child: const Text('サインへ'),
            ),
          ),
        ),
      ),
    );
    await open(t);
    expect(find.byType(SingleChildScrollView), findsWidgets);
    expect(t.takeException(), isNull);
    await t.tap(find.text('閉じる'));
    await t.pumpAndSettle();
  });
}

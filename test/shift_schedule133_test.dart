import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/shifts/shift_schedule_repository133.dart';
import 'package:sk_works/features/shifts/shift_schedule_page133.dart';
import 'package:sk_works/features/shifts/own_shift_plans133.dart';

Map<String, Object?> response({
  bool manager = false,
  DateTime? month,
  bool actual = false,
}) {
  final date = month ?? DateTime(2026, 12);
  return {
    'version': 133,
    'actor_id': 'actor',
    'company_id': 'company',
    'month': shiftDate133(date),
    'can_edit': manager,
    'target_date': null,
    'workers': [
      {'id': 'w1', 'name': 'Alice', 'active': true},
      {'id': 'w2', 'name': 'Bob', 'active': true},
    ],
    'sites': [
      {'id': 'site', 'name': 'Site A'},
    ],
    'own_worker_ids': ['w1'],
    'plans': [
      {
        'id': 'plan',
        'worker_id': 'w1',
        'site_id': 'site',
        'work_date': shiftDate133(DateTime(date.year, date.month, 2)),
        'start_minute': 480,
        'end_minute': 1020,
        'revision': 1,
        'memo': 'Bring helmet',
      },
    ],
    'actual_days': actual
        ? [
            {
              'worker_id': 'w1',
              'work_date': shiftDate133(DateTime(date.year, date.month, 2)),
            },
          ]
        : [],
  };
}

ShiftScheduleSnapshot133 snapshot({
  bool manager = false,
  DateTime? month,
  bool actual = false,
}) => ShiftScheduleSnapshot133.parse(
  response(manager: manager, month: month, actual: actual),
  actor: 'actor',
);

class FakeGateway extends ShiftScheduleGateway133 {
  FakeGateway({this.manager = false, this.actual = false});
  final bool manager, actual;
  final changes = StreamController<void>.broadcast();
  @override
  String? actorId = 'actor';
  int reads = 0, writes = 0;
  Map<String, Object?>? command;
  @override
  Stream<void> get authChanges => changes.stream;
  @override
  Future<ShiftScheduleSnapshot133> load(
    DateTime month, {
    String? company,
  }) async {
    reads++;
    return snapshot(manager: manager, month: month, actual: actual);
  }

  @override
  Future<ShiftScheduleSnapshot133> target(String id, {String? company}) =>
      load(DateTime(2026, 12));
  @override
  Future<ShiftScheduleSnapshot133> save(
    ShiftScheduleSnapshot133 before,
    Map<String, Object?> values,
  ) async {
    writes++;
    command = values;
    return before;
  }

  @override
  Future<ShiftScheduleSnapshot133> remove(
    ShiftScheduleSnapshot133 before,
    ShiftPlan133 plan,
  ) async {
    writes++;
    return before;
  }

  @override
  void dispose() {
    changes.close();
  }
}

void main() {
  test('rejects changed company, actor, month, roster and invalid times', () {
    for (final mutate in <void Function(Map<String, Object?>)>[
      (r) => r['company_id'] = 'foreign',
      (r) => r['actor_id'] = 'other',
      (r) => r['month'] = '2026-11-01',
      (r) => (r['plans'] as List).first['worker_id'] = 'foreign',
      (r) => (r['plans'] as List).first['start_minute'] = 2000,
      (r) => r['month'] = '2026-02-31',
    ]) {
      final row = response();
      mutate(row);
      expect(
        () => ShiftScheduleSnapshot133.parse(
          row,
          actor: 'actor',
          company: 'company',
          expectedMonth: DateTime(2026, 12),
        ),
        throwsFormatException,
      );
    }
  });
  testWidgets(
    'general user sees same data in both views without write controls or requests on switch',
    (t) async {
      final repo = FakeGateway();
      addTearDown(repo.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: ShiftSchedulePage133(
            repository: repo,
            initialMonth: DateTime(2026, 12),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('shift-day-2026-12-02')));
      await t.pumpAndSettle();
      expect(find.text('シフトを追加'), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      await t.tap(find.text('時間ごと'));
      await t.pumpAndSettle();
      expect(find.text('1人'), findsOneWidget);
      expect(repo.reads, 1);
      expect(repo.writes, 0);
      await t.tap(find.text('Alice'));
      await t.pumpAndSettle();
      expect(find.text('Bring helmet'), findsOneWidget);
    },
  );
  testWidgets('manager can open add, edit and delete from a selected day', (
    t,
  ) async {
    final repo = FakeGateway(manager: true);
    addTearDown(repo.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: ShiftSchedulePage133(
          repository: repo,
          initialMonth: DateTime(2026, 12),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('shift-day-2026-12-02')));
    await t.pumpAndSettle();
    expect(find.text('シフトを追加'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    await t.ensureVisible(find.byIcon(Icons.edit_outlined));
    await t.tap(find.byIcon(Icons.edit_outlined));
    await t.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(2));
    await t.tap(find.text('登録'));
    await t.pumpAndSettle();
    expect(repo.writes, 1);
    expect(repo.command?['revision'], 1);
    expect(repo.command?['memo'], 'Bring helmet');
    await t.ensureVisible(find.byIcon(Icons.delete_outline));
    await t.tap(find.byIcon(Icons.delete_outline));
    await t.pumpAndSettle();
    await t.tap(find.text('削除'));
    await t.pumpAndSettle();
    expect(repo.writes, 2);
  });
  testWidgets(
    'horizontal swipe requests adjacent month and vertical scroll does not',
    (t) async {
      final repo = FakeGateway();
      addTearDown(repo.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: ShiftSchedulePage133(
            repository: repo,
            initialMonth: DateTime(2026, 12),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView), const Offset(0, -120));
      await t.pumpAndSettle();
      expect(repo.reads, 1);
      await t.drag(find.byType(ListView), const Offset(-150, 0));
      await t.pumpAndSettle();
      expect(find.text('2027年1月'), findsOneWidget);
      expect(repo.reads, 2);
    },
  );
  testWidgets('auth changes remove data from day route', (t) async {
    final repo = FakeGateway();
    addTearDown(repo.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: ShiftSchedulePage133(
          repository: repo,
          initialMonth: DateTime(2026, 12),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('shift-day-2026-12-02')));
    await t.pumpAndSettle();
    repo.actorId = null;
    repo.changes.add(null);
    await t.pumpAndSettle();
    expect(find.text('Alice'), findsNothing);
    expect(find.text('ログイン状態が変わりました。画面を開き直してください。'), findsOneWidget);
  });
  for (final actual in [false, true]) {
    testWidgets(
      'own plans suppressed by ${actual ? 'server actual day' : 'attendance sheet actual day'}',
      (t) async {
        final repo = FakeGateway(actual: actual);
        addTearDown(repo.dispose);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OwnShiftPlans133(
                month: DateTime(2026, 12),
                actualDates: actual ? {} : {DateTime(2026, 12, 2)},
                repository: repo,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('12/2 Site A'), findsNothing);
      },
    );
  }
  testWidgets(
    'own future plans display and other employees plans are excluded',
    (t) async {
      final repo = FakeGateway();
      addTearDown(repo.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OwnShiftPlans133(
              month: DateTime(2026, 12),
              actualDates: const {},
              repository: repo,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('12/2 Site A'), findsOneWidget);
      expect(find.textContaining('予定 08:00'), findsOneWidget);
    },
  );
}

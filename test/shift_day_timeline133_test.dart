import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/shifts/shift_day_timeline133.dart';

ShiftDayTimelineEntry133 entry(
  String id,
  int start,
  int end, {
  String site = 'A',
  String memo = '',
}) => ShiftDayTimelineEntry133(
  workerId: id,
  workerName: 'Employee $id',
  siteId: site,
  siteName: 'Site $site',
  startMinute: start,
  endMinute: end,
  memo: memo,
);

void main() {
  test('exact half-hour boundaries and no overlap at checkout', () {
    final bands = shiftTimeBands133([
      entry('1', 480, 570),
      entry('2', 540, 600),
      entry('3', 570, 630),
    ]);
    expect(bands.map((e) => [e.start, e.end, e.peopleCount]), [
      [480, 540, 1],
      [540, 570, 2],
      [570, 600, 2],
      [600, 630, 1],
    ]);
    expect(bands[2].entries.map((e) => e.workerId), ['2', '3']);
  });
  test('counts unique workers across sites and preserves unstaffed gaps', () {
    final bands = shiftTimeBands133([
      entry('1', 480, 540),
      entry('1', 480, 540, site: 'B'),
      entry('2', 600, 660),
    ]);
    expect(bands.map((e) => e.peopleCount), [1, 0, 1]);
  });
  test(
    'overnight extends into following day; unset time is not zero attendance',
    () {
      final bands = shiftTimeBands133([
        entry('1', 1320, 120),
        entry('2', 0, 0),
      ]);
      expect(bands.single.start, 1320);
      expect(bands.single.end, 1560);
      expect(bands.single.peopleCount, 1);
      expect(shiftMinuteLabel133(1560), '翌日02:00');
    },
  );
  testWidgets('switches all-company snapshot and memo remains accessible', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: ShiftDayPage133(
          date: DateTime(2026, 12, 8),
          entries: [
            entry('1', 480, 1020, memo: 'Bring helmet'),
            entry('2', 540, 1080, site: 'B'),
          ],
        ),
      ),
    );
    expect(find.text('Site A'), findsOneWidget);
    expect(find.text('Site B'), findsOneWidget);
    await t.tap(find.text('Employee 1'));
    await t.pumpAndSettle();
    expect(find.text('Bring helmet'), findsOneWidget);
    await t.tap(find.text('閉じる'));
    await t.pumpAndSettle();
    await t.tap(find.text('時間ごと'));
    await t.pumpAndSettle();
    expect(find.text('2人'), findsOneWidget);
    expect(find.text('09:00–17:00'), findsOneWidget);
    await t.tap(find.text('現場別'));
    await t.pumpAndSettle();
    expect(find.text('Site B'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('compact viewport and enlarged text can scroll', (t) async {
    t.view.physicalSize = const Size(320, 560);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.7)),
          child: child!,
        ),
        home: ShiftDayPage133(
          date: DateTime(2026, 12, 8),
          entries: List.generate(12, (i) => entry('$i', 480, 1020, site: '$i')),
        ),
      ),
    );
    await t.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -450),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  testWidgets('bars follow configured theme color', (t) async {
    const color = Color(0xff843b91);
    await t.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: color,
          ).copyWith(primary: color),
        ),
        home: ShiftDayPage133(
          date: DateTime(2026, 12, 8),
          entries: [entry('1', 480, 1020)],
        ),
      ),
    );
    final marks = t
        .widgetList<Container>(find.byType(Container))
        .where(
          (c) =>
              c.decoration is BoxDecoration &&
              (c.decoration! as BoxDecoration).color == color,
        );
    expect(marks, isNotEmpty);
  });
}

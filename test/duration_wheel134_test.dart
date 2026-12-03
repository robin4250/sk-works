import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/widgets/duration_wheel134.dart';

void main() {
  testWidgets('a finger scroll selects a quarter hour without typing', (
    t,
  ) async {
    double? selected;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await showDurationWheel134(
                  context,
                  title: '残業',
                  initialHours: 1,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    await t.timedDrag(
      find.byKey(const ValueKey('time-wheel-minutes134')),
      const Offset(0, -44),
      const Duration(seconds: 1),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('この時間にする'));
    await t.pumpAndSettle();
    expect(selected, 1.25);
  });
  testWidgets('cancel preserves absence; confirm is an explicit zero choice', (
    t,
  ) async {
    double? result = 7;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDurationWheel134(
                  context,
                  title: '残業',
                  initialHours: null,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    expect(find.byType(CupertinoPicker), findsNWidgets(2));
    await t.tap(find.text('キャンセル'));
    await t.pumpAndSettle();
    expect(result, isNull);
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    await t.tap(find.text('この時間にする'));
    await t.pumpAndSettle();
    expect(result, 0);
  });
  testWidgets(
    'existing fractional minutes are unchanged without wheel movement',
    (t) async {
      double? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDurationWheel134(
                    context,
                    title: '残業',
                    initialHours: .125,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.tap(find.text('この時間にする'));
      await t.pumpAndSettle();
      expect(result, .125);
    },
  );
  testWidgets(
    'wheel returns selected hours and minutes, including 30 minutes',
    (t) async {
      double? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDurationWheel134(
                    context,
                    title: '早出',
                    initialHours: 1,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      final picker = t.widget<CupertinoPicker>(
        find.byKey(const ValueKey('time-wheel-minutes134')),
      );
      expect(find.text('30'), findsOneWidget);
      picker.scrollController!.jumpToItem(2);
      await t.pumpAndSettle();
      expect(find.text('45'), findsOneWidget);
      await t.tap(find.text('この時間にする'));
      await t.pumpAndSettle();
      expect(result, 1.5);
    },
  );
  testWidgets('more than 24 hours cannot be selected', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showDurationWheel134(context, title: '残業', initialHours: 24),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    t
        .widget<CupertinoPicker>(
          find.byKey(const ValueKey('time-wheel-minutes134')),
        )
        .scrollController!
        .jumpToItem(1);
    await t.pumpAndSettle();
    expect(
      t
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'この時間にする'))
          .onPressed,
      isNull,
    );
  });
  testWidgets(
    'clock uses 24-hour wheels and supports small enlarged displays',
    (t) async {
      TimeOfDay? result;
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showClockWheel134(
                    context,
                    title: '出勤時間',
                    initialTime: const TimeOfDay(hour: 8, minute: 15),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.tap(find.text('この時間にする'));
      await t.pumpAndSettle();
      expect(result, const TimeOfDay(hour: 8, minute: 15));
      expect(t.takeException(), isNull);
    },
  );
}

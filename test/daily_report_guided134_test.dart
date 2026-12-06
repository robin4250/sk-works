import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/daily_reports/daily_report_guided134.dart';
import 'package:sk_works/features/daily_reports/daily_report_company_allowance_selection.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/shared/company_allowance_label_repository.dart';

void main() {
  test('hour display preserves saved fractional values', () {
    for (final value in [1.2345, 0.25, 0.01, 0.0001]) {
      expect(double.parse(preciseReportHoursText134(value)), value);
    }
    expect(preciseReportHoursText134(1e-7), '0.0000001');
    expect(validGuidedReportHours134(''), isFalse);
    expect(validGuidedReportHours134('NaN'), isFalse);
    expect(validGuidedReportHours134('24.0001'), isFalse);
    expect(validGuidedReportHours134('1.2345'), isTrue);
    expect(validGuidedReportHours134('0.25'), isTrue);
  });

  testWidgets(
    'hour wheel cancel preserves input and untouched fractional value does not round',
    (t) async {
      final values = <String>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GuidedReportHoursField134(
              label: 'Hours',
              initial: '1.2345',
              onChanged: values.add,
            ),
          ),
        ),
      );
      await t.tap(find.text('時間を選ぶ'));
      await t.pumpAndSettle();
      await t.tap(find.text('キャンセル'));
      await t.pumpAndSettle();
      expect(values, isEmpty);
      await t.tap(find.text('時間を選ぶ'));
      await t.pumpAndSettle();
      await t.tap(find.text('この時間にする'));
      await t.pumpAndSettle();
      expect(values, ['1.2345']);
    },
  );
  testWidgets('hours labels remain readable with Android large text before signing', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(home: MediaQuery(
      data: const MediaQueryData(size: Size(320, 640), textScaler: TextScaler.linear(2)),
      child: Scaffold(body: SingleChildScrollView(child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          for (final label in ['早出時間', '残業時間', '夜間時間'])
            GuidedReportHoursField134(label: label, initial: '1.5', onChanged: (_) {}),
        ]),
      ))),
    )));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    for (final label in ['早出時間', '残業時間', '夜間時間']) {
      final text = find.text(label);
      expect(text, findsOneWidget);
      expect(t.getSize(text).height, greaterThan(24));
    }
  });
  final initial = [
    GuidedDailyWorker134(
      id: 'a',
      name: 'Member A',
      early: '0.5',
      overtime: '1.5',
      night: '0.25',
      category: 'day',
      allowances: DailyReportCompanyAllowanceSelections([]),
      legacyAllowance: 'Steel',
    ),
    GuidedDailyWorker134(
      id: 'b',
      name: 'Member B',
      early: '0',
      overtime: '2.75',
      night: '0',
      category: 'night',
    ),
  ];
  testWidgets(
    'normal-day answer changes only explicit early/overtime; save is a pure result',
    (t) async {
      GuidedDailyResult134? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result =
                      await DailyReportGuided134(
                        context: context,
                        isCurrent: () => true,
                      ).run(
                        siteName: 'Actual site',
                        workers: initial,
                        description: 'Saved work',
                      );
                },
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Start'));
      await t.pumpAndSettle();
      expect(find.text('Actual site'), findsOneWidget);
      await t.tap(find.text('早出・残業・手当を確認'));
      await t.pumpAndSettle();
      expect(find.text('今日の作業内容を確認'), findsNothing);
      await t.tap(find.text('全員、早出・残業なし'));
      await t.pumpAndSettle();
      await t.tap(find.text('今の手当で進む'));
      await t.pumpAndSettle();
      await t.tap(find.text('この作業内容で進む'));
      await t.pumpAndSettle();
      expect(result, isNull);
      await t.tap(find.text('仮保存する'));
      await t.pumpAndSettle();
      expect(result!.action, GuidedDailyAction134.draft);
      expect(result!.workers.map((w) => w.early), ['0', '0']);
      expect(result!.workers.map((w) => w.overtime), ['0', '0']);
      expect(result!.workers.first.night, '0.25');
      expect(result!.workers.first.legacyAllowance, 'Steel');
      expect(result!.workers.last.allowances, isNull);
      expect(initial.first.overtime, '1.5');
      expect(initial.last.overtime, '2.75');
    },
  );

  testWidgets(
    'cancelled individual edit and final close leave original inputs unchanged',
    (t) async {
      GuidedDailyResult134? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result =
                      await DailyReportGuided134(
                        context: context,
                        isCurrent: () => true,
                      ).run(
                        siteName: 'Actual site',
                        workers: initial,
                        description: 'Saved work',
                      );
                },
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Start'));
      await t.pumpAndSettle();
      await t.tap(find.text('早出・残業・手当を確認'));
      await t.pumpAndSettle();
      await t.tap(find.text('変更がある人を選ぶ'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('guided-worker-choice135')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      expect(find.byType(GuidedReportHoursField134), findsNWidgets(3));
      await t.tap(find.text('直接入力').first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), '1.2345');
      await t.tap(find.text('この時間にする'));
      await t.pumpAndSettle();
      await t.tap(find.text('戻る').last);
      await t.pumpAndSettle();
      await t.tap(find.text('変更完了'));
      await t.pumpAndSettle();
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
      expect(find.text('入力を閉じますか？'), findsOneWidget);
      await t.tap(find.widgetWithText(TextButton, '閉じる').last);
      await t.pumpAndSettle();
      expect(result, isNull);
      expect(initial.first.early, '0.5');
      expect(initial.last.overtime, '2.75');
    },
  );

  testWidgets(
    'unverified allowance choices are prepared only after explicit draft choice',
    (t) async {
      var prepared = 0;
      GuidedDailyResult134? result;
      const item = CompanyAllowanceLabel(
        id: '00000000-0000-0000-0000-000000000001',
        name: 'Verified steel',
        unit: 'day',
        generation: 1,
        registrationVersion: 1,
      );
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result =
                      await DailyReportGuided134(
                        context: context,
                        isCurrent: () => true,
                      ).run(
                        siteName: 'Actual site',
                        workers: initial,
                        description: 'Saved work',
                        prepareAllowances: (draft) async {
                          prepared++;
                          expect(draft.first.overtime, '0');
                          return {
                            'a': [item],
                            'b': [],
                          };
                        },
                      );
                },
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Start'));
      await t.pumpAndSettle();
      await t.tap(find.text('早出・残業・手当を確認'));
      await t.pumpAndSettle();
      await t.tap(find.text('全員、早出・残業なし'));
      await t.pumpAndSettle();
      expect(prepared, 0);
      await t.tap(find.text('途中保存して手当を選ぶ'));
      await t.pumpAndSettle();
      expect(prepared, 1);
      await t.tap(find.byKey(const ValueKey('guided-worker-choice135')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      await t.tap(find.text('Verified steel'));
      await t.pumpAndSettle();
      await t.tap(find.text('この内容にする'));
      await t.pumpAndSettle();
      await t.tap(find.text('変更完了'));
      await t.pumpAndSettle();
      await t.tap(find.text('この作業内容で進む'));
      await t.pumpAndSettle();
      await t.tap(find.text('仮保存する'));
      await t.pumpAndSettle();
      expect(result!.workers.first.allowances!.items.single.id, item.id);
      expect(initial.first.allowances!.items, isEmpty);
    },
  );

  testWidgets(
    'incomplete work can be saved as draft without enabling signature',
    (t) async {
      GuidedDailyResult134? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result =
                      await DailyReportGuided134(
                        context: context,
                        isCurrent: () => true,
                      ).run(
                        siteName: 'Actual site',
                        workers: initial,
                        description: '',
                      );
                },
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Start'));
      await t.pumpAndSettle();
      await t.tap(find.text('早出・残業・手当を確認'));
      await t.pumpAndSettle();
      await t.tap(find.text('全員、早出・残業なし'));
      await t.pumpAndSettle();
      await t.tap(find.text('今の手当で進む'));
      await t.pumpAndSettle();
      await t.tap(find.text('あとで入力する'));
      await t.pumpAndSettle();
      expect(find.text('本人サインへ'), findsNothing);
      await t.tap(find.text('仮保存する'));
      await t.pumpAndSettle();
      expect(result!.description, '');
      expect(result!.action, GuidedDailyAction134.draft);
    },
  );

  for (final nested in ['member', 'wheel', 'direct', 'choice']) {
    testWidgets(
      'session cancellation dismisses owned questions including $nested',
      (t) async {
        DailyReportGuided134? guide;
        GuidedDailyResult134? result;
        var current = true, returned = false;
        await t.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    guide = DailyReportGuided134(
                      context: context,
                      isCurrent: () => current,
                    );
                    result = await guide!.run(
                      siteName: 'Actual site',
                      workers: initial,
                      description: 'Saved work',
                    );
                    returned = true;
                  },
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('Start'));
        await t.pumpAndSettle();
        await t.tap(find.text('早出・残業・手当を確認'));
        await t.pumpAndSettle();
        await t.tap(find.text('変更がある人を選ぶ'));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('guided-worker-choice135')));
        await t.pumpAndSettle();
        if (nested != 'choice') {
          await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
          await t.pumpAndSettle();
        }
        if (nested == 'choice') {
          expect(find.byKey(const ValueKey('choice-wheel135')), findsOneWidget);
        }
        if (nested == 'wheel') {
          await t.tap(find.text('時間を選ぶ').first);
          await t.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('time-wheel-hours134')),
            findsOneWidget,
          );
        }
        if (nested == 'direct') {
          await t.tap(find.text('直接入力').first);
          await t.pumpAndSettle();
          expect(find.byType(TextFormField), findsOneWidget);
        }
        current = false;
        guide!.cancel();
        await t.pumpAndSettle();
        expect(returned, isTrue);
        expect(result, isNull);
        expect(find.text('Start'), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byKey(const ValueKey('time-wheel-hours134')), findsNothing);
        expect(initial.first.early, '0.5');
        expect(initial.first.overtime, '1.5');
      },
    );
  }

  testWidgets(
    'small English question has only the current choices and no overflow',
    (t) async {
      final previous = SkoLanguageController.pack.value;
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      addTearDown(() => SkoLanguageController.pack.value = previous);
      t.view.physicalSize = const Size(320, 600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    DailyReportGuided134(
                      context: context,
                      isCurrent: () => true,
                    ).run(
                      siteName: 'Actual site',
                      workers: initial,
                      description: '',
                    ),
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Start'));
      await t.pumpAndSettle();
      expect(find.text('Are the site and members correct?'), findsOneWidget);
      expect(find.text('Save draft'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}

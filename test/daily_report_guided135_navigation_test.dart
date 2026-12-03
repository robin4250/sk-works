import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/daily_reports/daily_report_guided134.dart';
import 'package:sk_works/features/daily_reports/daily_report_company_allowance_selection.dart';

void main() {
  List<GuidedDailyWorker134> workers() => [
    GuidedDailyWorker134(
      id: 'a',
      name: 'Member A',
      early: '0.5',
      overtime: '1.5',
      night: '0.25',
      category: 'day',
      allowances: DailyReportCompanyAllowanceSelections([]),
    ),
    GuidedDailyWorker134(
      id: 'b',
      name: 'Member B',
      early: '0',
      overtime: '0',
      night: '0',
      category: 'day',
    ),
  ];
  Future<void> tap(WidgetTester t, String text) async {
    await t.tap(find.text(text));
    await t.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester t,
    void Function(GuidedDailyResult134?) result, {
    bool allowWorkLater = true,
    List<GuidedDailyWorker134>? initial,
  }) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result(
                await DailyReportGuided134(
                  context: context,
                  isCurrent: () => true,
                ).run(
                  siteName: 'Site',
                  workers: initial ?? workers(),
                  description: 'Initial work',
                  allowWorkLater: allowWorkLater,
                ),
              ),
              child: const Text('Start'),
            ),
          ),
        ),
      ),
    );
    await tap(t, 'Start');
  }

  testWidgets(
    'explicit regular shortcut preserves night and allowances, with three report choices',
    (t) async {
      GuidedDailyResult134? saved;
      await open(
        t,
        (value) => saved = value,
        initial: workers()
          ..first.early = '0'
          ..first.overtime = '0',
      );
      await tap(t, '全員、定時・手当変更なし');
      expect(find.text('今日の作業内容を確認'), findsOneWidget);
      await tap(t, 'この作業内容で進む');
      await tap(t, '仮保存する');
      expect(saved!.workers.first.early, '0');
      expect(saved!.workers.first.overtime, '0');
      expect(saved!.workers.first.night, '0.25');
      expect(
        saved!.workers.last.allowances,
        isNull,
      ); // Unknown is never silently confirmed.
      expect(saved!.description, 'Initial work');
    },
  );
  testWidgets(
    'resume primary action preserves nonzero saved hours instead of clearing them',
    (t) async {
      GuidedDailyResult134? saved;
      await open(t, (value) => saved = value);
      expect(find.text('全員、定時・手当変更なし'), findsNothing);
      expect(find.textContaining('Member A: 早出 0.5h'), findsOneWidget);
      await tap(t, '入力済みの内容で進む');
      await tap(t, 'この作業内容で進む');
      await tap(t, '仮保存する');
      expect(saved!.workers.first.early, '0.5');
      expect(saved!.workers.first.overtime, '1.5');
      expect(saved!.workers.first.night, '0.25');
    },
  );
  testWidgets(
    'unknown saved time stays unknown and blocks signature until corrected',
    (t) async {
      GuidedDailyResult134? saved;
      await open(
        t,
        (value) => saved = value,
        initial: workers()..first.early = '',
      );
      expect(find.text('全員、定時・手当変更なし'), findsNothing);
      await tap(t, '入力済みの内容で進む');
      await tap(t, 'この作業内容で進む');
      expect(find.text('時間の入力を確認してください'), findsOneWidget);
      expect(saved, isNull);
      expect(find.text('本人サインへ'), findsNothing);
    },
  );
  testWidgets(
    'back preserves edited work and accepted hours; close offers keep editing',
    (t) async {
      GuidedDailyResult134? saved;
      await open(t, (value) => saved = value);
      await tap(t, '早出・残業・手当を確認');
      await tap(t, '全員、早出・残業なし');
      await tap(t, '手当は追加しない');
      await t.enterText(find.byType(TextFormField), 'Edited work');
      await tap(t, '戻る');
      expect(find.text('手当はありますか？'), findsOneWidget);
      await tap(t, '手当は追加しない');
      expect(find.text('Edited work'), findsOneWidget);
      await tap(t, '閉じる');
      expect(find.text('入力を閉じますか？'), findsOneWidget);
      await tap(t, '入力を続ける');
      expect(find.text('Edited work'), findsOneWidget);
      await tap(t, 'この作業内容で進む');
      await tap(t, '戻る');
      expect(find.text('Edited work'), findsOneWidget);
      await tap(t, 'この作業内容で進む');
      await tap(t, '仮保存する');
      expect(saved!.description, 'Edited work');
      expect(saved!.workers.first.overtime, '0');
    },
  );
  testWidgets(
    'one member changes do not alter peers, and back retains exact fractional hours',
    (t) async {
      GuidedDailyResult134? saved;
      await open(t, (value) => saved = value);
      await tap(t, '早出・残業・手当を確認');
      await tap(t, '変更がある人を選ぶ');
      await t.tap(find.byKey(const ValueKey('guided-worker-choice135')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      await t.tap(find.text('直接入力').first);
      await t.pumpAndSettle();
      expect(find.text('Member Aさんの早出時間'), findsOneWidget);
      await t.enterText(find.byType(TextFormField), '1.2345');
      await tap(t, 'この時間にする');
      await tap(t, 'この内容にする');
      await tap(t, '変更完了');
      await tap(t, '手当は追加しない');
      await tap(t, '戻る');
      await tap(t, '手当は追加しない');
      await tap(t, 'この作業内容で進む');
      await tap(t, '仮保存する');
      expect(saved!.workers.first.early, '1.2345');
      expect(saved!.workers.first.overtime, '1.5');
      expect(saved!.workers.last.early, '0');
      expect(saved!.workers.last.overtime, '0');
    },
  );
  testWidgets(
    'choose and change a second person with the wheel while preserving the first person',
    (t) async {
      GuidedDailyResult134? saved;
      await open(t, (value) => saved = value);
      await tap(t, '早出・残業・手当を確認');
      await tap(t, '変更がある人を選ぶ');
      await t.tap(find.byKey(const ValueKey('guided-worker-choice135')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      await t.tap(find.text('直接入力').first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), '1.2345');
      await tap(t, 'この時間にする');
      await tap(t, 'この内容にする');
      await t.tap(find.byKey(const ValueKey('guided-worker-choice135')));
      await t.pumpAndSettle();
      final picker = t.widget<CupertinoPicker>(
        find.byKey(const ValueKey('choice-wheel135')),
      );
      await t.timedDrag(
        find.byKey(const ValueKey('choice-wheel135')),
        Offset(0, -picker.itemExtent),
        const Duration(seconds: 1),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      expect(find.text('Member B'), findsWidgets);
      await t.tap(find.text('直接入力').at(1));
      await t.pumpAndSettle();
      expect(find.text('Member Bさんの残業時間'), findsOneWidget);
      await t.enterText(find.byType(TextFormField), '2.25');
      await tap(t, 'この時間にする');
      await tap(t, 'この内容にする');
      await tap(t, '変更完了');
      await tap(t, '手当は追加しない');
      await tap(t, 'この作業内容で進む');
      await tap(t, '仮保存する');
      expect(saved!.workers.first.early, '1.2345');
      expect(saved!.workers.first.overtime, '1.5');
      expect(saved!.workers.last.early, '0');
      expect(saved!.workers.last.overtime, '2.25');
    },
  );
  testWidgets('back permits revising an explicitly selected unknown category', (
    t,
  ) async {
    GuidedDailyResult134? saved;
    final input = workers()..first.category = null;
    await open(t, (value) => saved = value, initial: input);
    await tap(t, '早出・残業・手当を確認');
    await tap(t, '全員、早出・残業なし');
    await tap(t, '日勤');
    await tap(t, '戻る');
    expect(find.text('勤務区分を選んでください'), findsOneWidget);
    await tap(t, '夜勤');
    await tap(t, '手当は追加しない');
    await tap(t, 'この作業内容で進む');
    await tap(t, '仮保存する');
    expect(saved!.workers.first.category, 'night');
    expect(saved!.workers.last.category, 'day');
  });
  testWidgets(
    'restricted work cannot be skipped or replaced with fabricated text',
    (t) async {
      GuidedDailyResult134? saved;
      await open(t, (value) => saved = value, allowWorkLater: false);
      await tap(t, '入力済みの内容で進む');
      expect(find.text('あとで入力する'), findsNothing);
      await t.enterText(find.byType(TextFormField), '');
      await tap(t, 'この作業内容で進む');
      expect(find.text('作業内容を入力してください'), findsOneWidget);
      expect(saved, isNull);
      await t.enterText(find.byType(TextFormField), 'Actual work');
      await tap(t, 'この作業内容で進む');
      await tap(t, '仮保存する');
      expect(saved!.description, 'Actual work');
    },
  );
  testWidgets('confirming close discards staged values without a save result', (
    t,
  ) async {
    GuidedDailyResult134? saved;
    var returned = false;
    await open(t, (value) {
      saved = value;
      returned = true;
    });
    await tap(t, '入力済みの内容で進む');
    await tap(t, '閉じる');
    await t.tap(find.widgetWithText(TextButton, '閉じる').last);
    await t.pumpAndSettle();
    expect(returned, isTrue);
    expect(saved, isNull);
    expect(find.byType(AlertDialog), findsNothing);
  });
  for (final language in ['ja', 'en']) {
    testWidgets(
      'worker stays identified in wheel and direct popup at 320px in $language',
      (t) async {
        final previous = SkoLanguageController.pack.value;
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        addTearDown(() => SkoLanguageController.pack.value = previous);
        t.view.physicalSize = const Size(320, 568);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        const name = '三上真司・Very Long Employee Name';
        final label = language == 'ja' ? '残業時間' : 'Overtime';
        final title = language == 'ja' ? '$nameさんの$label' : '$name · $label';
        final values = <String>[];
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: GuidedReportHoursField134(
                  label: label,
                  workerName: name,
                  initial: '1.2345',
                  onChanged: values.add,
                ),
              ),
            ),
          ),
        );
        await tap(t, language == 'ja' ? '時間を選ぶ' : 'Choose time');
        expect(find.text(title), findsOneWidget);
        expect(t.takeException(), isNull);
        await tap(t, language == 'ja' ? 'キャンセル' : 'Cancel');
        expect(values, isEmpty);
        await tap(t, language == 'ja' ? '直接入力' : 'Enter manually');
        expect(find.text(title), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.enterText(find.byType(TextFormField), '2.25');
        final use = find.text(language == 'ja' ? 'この時間にする' : 'Use this time');
        await t.ensureVisible(use);
        await t.tap(use);
        await t.pumpAndSettle();
        expect(values, ['2.25']);
        expect(t.takeException(), isNull);
      },
    );
  }
}

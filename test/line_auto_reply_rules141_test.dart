import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/chat/line_auto_reply_rule.dart';
import 'package:sk_works/features/chat/line_auto_reply_rules_page.dart';
import 'package:sk_works/features/chat/line_auto_reply_rules_repository.dart';

const groups = <Map<String, dynamic>>[
  {
    'id': 'source',
    'name': 'すみだ建設(株)',
    'is_line_source': true,
    'can_post': true,
  },
  {'id': 'old', 'name': '(株)SK 出勤簿', 'is_line_source': true, 'can_post': true},
  {
    'id': 'test',
    'name': '出勤まとめ（テスト）',
    'is_line_source': false,
    'can_post': true,
  },
  {'id': 'live', 'name': '出勤まとめ', 'is_line_source': false, 'can_post': false},
];

class DraftStore implements LineAutoReplyRulesStore {
  List<LineAutoReplyRule> rules = [];
  LineAutoReplyRule? saved;
  bool failLoad = false, failSave = false;
  @override
  Future<LineAutoReplyWorkspace> load() async {
    if (failLoad) throw StateError('denied');
    return LineAutoReplyWorkspace(groups: groups, rules: rules);
  }

  @override
  Future<LineAutoReplyWorkspace> save(LineAutoReplyRule rule) async {
    if (failSave) throw StateError('conflict');
    saved = rule;
    rules = [
      ...rules.where((r) => r.id != rule.id),
      LineAutoReplyRule.fromJson({
        'id': rule.id,
        'revision': rule.revision + 1,
        'state': 'draft',
        'config': rule.toConfig(),
      }),
    ];
    return load();
  }
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('SkoWebUI')
      ..addFont(rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'));
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  test(
    'preset selects exact new LINE source and test target, never production',
    () {
      const workspace = LineAutoReplyWorkspace(groups: groups, rules: []);
      final rule = workspace.initialRule();
      expect(rule.sourceGroupId, 'source');
      expect(rule.targetGroupId, 'test');
      expect(rule.startDate, '2026-12-01');
      expect(rule.validate(), isNull);
      expect(rule.instructions, contains('報告がない人を定時・欠勤扱いにしない'));
      expect(rule.instructions, contains('SKOに登録済みの出勤データで補完しない'));
      expect(rule.instructions, contains('出勤者全員'));
      expect(rule.toConfig().containsKey('enabled'), false);
      expect(rule.toConfig().containsKey('state'), false);
    },
  );

  test('missing or ambiguous exact source/target requires selection', () {
    final missing = LineAutoReplyWorkspace(
      groups: groups.sublist(1),
      rules: [],
    ).initialRule();
    expect(missing.sourceGroupId, '');
    expect(missing.validate(), isNotNull);
    final ambiguous = LineAutoReplyWorkspace(
      groups: [...groups, groups.first],
      rules: [],
    ).initialRule();
    expect(ambiguous.sourceGroupId, '');
    final noTest = LineAutoReplyWorkspace(
      groups: groups.where((g) => g['id'] != 'test').toList(),
      rules: [],
    ).initialRule();
    expect(noTest.targetGroupId, '');
  });

  test('rejects same talk, invalid date, unsupported active response', () {
    final same = LineAutoReplyRule.attendance(
      sourceGroupId: 'a',
      targetGroupId: 'a',
    );
    expect(same.validate(), contains('別のトーク'));
    final config = LineAutoReplyRule.attendance(
      sourceGroupId: 'a',
      targetGroupId: 'b',
    ).toConfig();
    config['start_date'] = '2026-02-31';
    final invalidDate = LineAutoReplyRule.fromJson({
      'id': 'x',
      'revision': 1,
      'state': 'draft',
      'config': config,
    });
    expect(invalidDate.validate(), contains('開始日'));
    expect(
      () => LineAutoReplyWorkspace.fromJson({
        'version': 1,
        'can_edit': true,
        'runtime_enabled': true,
        'groups': groups,
        'rules': [],
      }),
      throwsFormatException,
    );
  });

  test('draft IDs remain stable across unknown acknowledgement retries', () {
    final a = LineAutoReplyRule.attendance(),
        b = LineAutoReplyRule.attendance();
    expect(a.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(a.id, isNot(b.id));
    final stored = LineAutoReplyRule.fromJson({
      'id': a.id,
      'revision': 1,
      'state': 'draft',
      'config': a.toConfig(),
    });
    expect(stored.id, a.id);
    expect(stored.toConfig(), a.toConfig());
  });

  test(
    'monthly note has month heading, site totals, overall totals and no money',
    () {
      final rule = const LineAutoReplyWorkspace(
        groups: groups,
        rules: [],
      ).initialRule(kind: LineAutoReplyKind.monthlyNote);
      expect(rule.name, startsWith('その2'));
      expect(rule.kind, LineAutoReplyKind.monthlyNote);
      expect(rule.instructions, contains('その月の最終日を過ぎ'));
      expect(rule.instructions, contains('全日分の〆がそろったら'));
      expect(rule.instructions, contains('金額は載せない'));
      expect(rule.messageFormat, contains('{年}年{月}月分の集計'));
      for (final label in ['出勤：', '残業：', '早出：', '手当：', '夜勤：', '【総合計】']) {
        expect(rule.messageFormat, contains(label));
      }
      expect(rule.messageFormat, contains('{全現場の手当回数}回'));
      expect(rule.messageFormat, isNot(contains('円')));
      expect(rule.toConfig()['kind'], 'monthly_note');
      expect(
        LineAutoReplyRule.fromJson({
          'id': rule.id,
          'revision': 1,
          'state': 'draft',
          'config': rule.toConfig(),
        }).kind,
        LineAutoReplyKind.monthlyNote,
      );
    },
  );

  testWidgets('second rule selects note and persists monthly mode separately', (
    tester,
  ) async {
    final store = DraftStore();
    await store.save(
      const LineAutoReplyWorkspace(groups: groups, rules: []).initialRule(),
    );
    await tester.pumpWidget(
      MaterialApp(home: LineAutoReplyRulesPage(store: store)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('その2・月ごと'));
    await tester.pumpAndSettle();
    expect(find.textContaining('手当は回数、金額は載せません'), findsOneWidget);
    final save = find.widgetWithText(FilledButton, '下書きを保存');
    // Drag the page margin; the long condition/template editors scroll internally.
    for (var i = 0; i < 15 && save.hitTestable().evaluate().isEmpty; i++) {
      await tester.dragFrom(const Offset(5, 500), const Offset(0, -350));
      await tester.pumpAndSettle();
    }
    expect(save.hitTestable(), findsOneWidget);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(store.saved?.kind, LineAutoReplyKind.monthlyNote);
    expect(store.rules.length, 2);
    expect(store.rules.map((r) => r.kind).toSet().length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small phone opens, edits, saves and reloads a disabled draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DraftStore();
    await tester.pumpWidget(
      MaterialApp(home: LineAutoReplyRulesPage(store: store)),
    );
    await tester.pumpAndSettle();
    expect(find.text('この下書きの自動投稿：OFF'), findsOneWidget);
    expect(find.text('すみだ建設(株)'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '出勤まとめのルール');
    final save = find.widgetWithText(FilledButton, '下書きを保存');
    await tester.scrollUntilVisible(
      save,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(store.saved?.name, '出勤まとめのルール');
    expect(store.saved?.sourceGroupId, 'source');
    expect(store.saved?.targetGroupId, 'test');
    expect(find.text('下書きを保存しました。稼働中のルールにはまだ反映していません。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('save conflict keeps input and does not claim success', (
    tester,
  ) async {
    final store = DraftStore()..failSave = true;
    await tester.pumpWidget(
      MaterialApp(home: LineAutoReplyRulesPage(store: store)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '変更内容を保持');
    final save = find.widgetWithText(FilledButton, '下書きを保存');
    await tester.scrollUntilVisible(
      save,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.textContaining('保存結果を確認できませんでした'), findsOneWidget);
    expect(store.saved, isNull);
    for (
      var i = 0;
      i < 15 &&
          find
              .byKey(const ValueKey('rule-name'))
              .hitTestable()
              .evaluate()
              .isEmpty;
      i++
    ) {
      await tester.dragFrom(const Offset(5, 150), const Offset(0, 350));
      await tester.pumpAndSettle();
    }
    expect(find.text('変更内容を保持'), findsOneWidget);
  });

  testWidgets('unavailable workspace fails closed without save controls', (
    tester,
  ) async {
    final store = DraftStore()..failLoad = true;
    await tester.pumpWidget(
      MaterialApp(home: LineAutoReplyRulesPage(store: store)),
    );
    await tester.pumpAndSettle();
    expect(find.text('下書きを保存'), findsNothing);
    expect(find.text('再読み込み'), findsOneWidget);
  });

  testWidgets('saved draft can add another rule without dropdown assertion', (
    tester,
  ) async {
    final store = DraftStore();
    final rule = const LineAutoReplyWorkspace(
      groups: groups,
      rules: [],
    ).initialRule();
    await store.save(rule);
    await tester.pumpWidget(
      MaterialApp(home: LineAutoReplyRulesPage(store: store)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ルールを追加'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('この下書きの自動投稿：OFF'), findsOneWidget);
  });

  testWidgets('settings page preview', (tester) async {
    tester.view.physicalSize = const Size(430, 1450);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('preview'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'SkoWebUI',
            colorSchemeSeed: const Color(0xff2b59b8),
          ),
          home: LineAutoReplyRulesPage(store: DraftStore()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('preview')),
      matchesGoldenFile(
        'goldens141/${Platform.isLinux ? 'linux/' : ''}rules-page.png',
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('monthly rule settings preview', (tester) async {
    tester.view.physicalSize = const Size(430, 1950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('preview-monthly'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'SkoWebUI',
            colorSchemeSeed: const Color(0xff2b59b8),
          ),
          home: LineAutoReplyRulesPage(store: DraftStore()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('その2・月ごと'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('preview-monthly')),
      matchesGoldenFile(
        'goldens141/${Platform.isLinux ? 'linux/' : ''}monthly-rules-page.png',
      ),
    );
    expect(tester.takeException(), isNull);
  });
}

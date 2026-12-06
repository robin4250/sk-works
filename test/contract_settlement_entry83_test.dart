import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/core/language_pack.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// ignore: depend_on_referenced_packages
import 'package:yet_another_json_isolate/yet_another_json_isolate.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'package:sk_works/features/payroll/contract_settlement_page.dart';

class _Entry extends CommonAllowanceEntryAccess {
  _Entry(SupabaseClient client) : super(client, 'issuer');
  bool open = true;
  @override
  bool get isOpen => open;
  void revoke() {
    open = false;
    notifyListeners();
  }
}

class _Repo extends ContractSettlementRepository {
  _Repo(SupabaseClient c, CommonAllowanceEntryAccess e, String partner)
    : super(c, e, 'issuer', partner, null, selectableTargets: true);
  @override
  bool get current => entry.isOpen;
  int reads = 0, saves = 0;
  bool failRead = false, failSave = false;
  Completer<Map<String, dynamic>>? pending;
  List<Map<String, dynamic>> stored = [];
  Map<String, dynamic> result(DateTime month) => {
    'worker_id': workerId,
    'rules': stored,
    'workers': [
      {'id': 'worker', 'name': '対象の従業員'},
    ],
    'custom_options': [],
    'write_revision': 0,
    'can_edit': true,
    'target_locked': false,
  };
  @override
  Future<Map<String, dynamic>> request(
    DateTime m, {
    List<Map<String, dynamic>>? rules,
    int? revision,
  }) async {
    if (rules == null) {
      reads++;
      if (pending != null) return pending!.future;
      if (failRead) throw StateError('offline');
    } else {
      saves++;
      if (failSave) throw StateError('unknown write');
      stored = rules.map((r) => Map<String, dynamic>.from(r)).toList();
    }
    return result(m);
  }
}

Future<({SupabaseClient client, YAJsonIsolate isolate})> fixture(
  WidgetTester t,
) async {
  late SupabaseClient client;
  late YAJsonIsolate isolate;
  await t.runAsync(() async {
    isolate = YAJsonIsolate();
    await isolate.initialize();
    client = SupabaseClient(
      'https://fixture.invalid',
      'synthetic',
      isolate: isolate,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  addTearDown(() async {
    await t.runAsync(() async {
      await client.dispose();
      await isolate.dispose();
    });
  });
  return (client: client, isolate: isolate);
}

Widget _app(_Repo r, String name) => MaterialApp(
  home: ContractSettlementPage(
    repository: r,
    companyName: name,
    initialMonth: DateTime(2026, 12),
  ),
);
Future<void> visible(WidgetTester t, String text) async {
  await t.scrollUntilVisible(
    find.text(text),
    200,
    scrollable: find.byType(Scrollable).last,
  );
}

void main() {
  testWidgets(
    'one initial read, normal target route, fixed-only save, no hidden second fetch',
    (t) async {
      final f = await fixture(t);
      final r = _Repo(f.client, _Entry(f.client), 'partner');
      await t.pumpWidget(_app(r, '一般の協力会社'));
      await t.pumpAndSettle();
      expect(r.reads, 1);
      await t.tap(find.text('固定額のみ（対象者なし）'));
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('対象の従業員'), findsOneWidget);
      await t.tap(find.text('対象の従業員'));
      await t.pumpAndSettle();
      expect(r.workerId, 'worker');
      expect(r.reads, 2);
      await visible(t, '精算項目を追加');
      await t.tap(find.text('精算項目を追加'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField).at(0), '契約費用');
      await t.enterText(find.byType(TextFormField).at(1), '契約で合意した費用');
      await t.enterText(find.byType(TextFormField).last, '1200');
      await visible(t, 'この項目を使用');
      await t.tap(find.text('この項目を使用'));
      await t.pumpAndSettle();
      await visible(t, 'この月からの設定を保存');
      await t.tap(find.text('この月からの設定を保存'));
      await t.pumpAndSettle();
      expect(r.saves, 1);
      expect(r.stored.single['amount_yen'], 1200);
      expect(r.reads, 2);
    },
  );
  testWidgets(
    'uncertain save cannot resend; reload gets fresh data and enables retry',
    (t) async {
      final f = await fixture(t);
      final r = _Repo(f.client, _Entry(f.client), 'partner')..failSave = true;
      await t.pumpWidget(_app(r, '会社'));
      await t.pumpAndSettle();
      await visible(t, 'この月からの設定を保存');
      await t.tap(find.text('この月からの設定を保存'));
      await t.pumpAndSettle();
      expect(r.saves, 1);
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'この月からの設定を保存'),
            )
            .onPressed,
        isNull,
      );
      r.failSave = false;
      await visible(t, '再読み込み');
      await t.tap(find.text('再読み込み'));
      await t.pumpAndSettle();
      expect(r.reads, 2);
      await visible(t, 'この月からの設定を保存');
      await t.tap(find.text('この月からの設定を保存'));
      await t.pumpAndSettle();
      expect(r.saves, 2);
    },
  );
  testWidgets(
    'company swap rejects late response and grant revocation hides target names',
    (t) async {
      final f = await fixture(t);
      final old = _Repo(f.client, _Entry(f.client), 'old')
        ..pending = Completer();
      await t.pumpWidget(_app(old, '旧会社'));
      await t.pump();
      final entry = _Entry(f.client);
      final next = _Repo(f.client, entry, 'next');
      await t.pumpWidget(_app(next, '新会社'));
      await t.pumpAndSettle();
      old.pending!.complete({
        ...old.result(DateTime(2026, 12)),
        'worker_id': 'old-worker',
      });
      await t.pumpAndSettle();
      expect(find.text('新会社'), findsOneWidget);
      expect(next.workerId, isNull);
      expect(next.reads, 1);
      await t.tap(find.text('固定額のみ（対象者なし）'));
      await t.pumpAndSettle();
      expect(find.text('対象の従業員'), findsOneWidget);
      entry.revoke();
      await t.pumpAndSettle();
      expect(find.text('対象の従業員'), findsNothing);
    },
  );
  testWidgets(
    'failed read retries and month change performs a fresh authoritative read',
    (t) async {
      final f = await fixture(t);
      final r = _Repo(f.client, _Entry(f.client), 'partner')..failRead = true;
      await t.pumpWidget(_app(r, '会社'));
      await t.pumpAndSettle();
      expect(r.reads, 1);
      r.failRead = false;
      await visible(t, '再読み込み');
      await t.tap(find.text('再読み込み'));
      await t.pumpAndSettle();
      expect(r.reads, 2);
      await t.scrollUntilVisible(
        find.byIcon(Icons.chevron_right).first,
        -250,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(find.byIcon(Icons.chevron_right).first);
      await t.pumpAndSettle();
      expect(r.reads, 3);
      expect(find.text('2027年1月から適用'), findsOneWidget);
    },
  );

  testWidgets(
    'English narrow screen keeps warnings and full-page target controls reachable',
    (t) async {
      final oldPack = SkoLanguageController.pack.value;
      final strings = Map<String, String>.from(
        jsonDecode(
              File(
                'test/fixtures/contract_settlement83/translations83.json',
              ).readAsStringSync(),
            )
            as Map,
      );
      SkoLanguageController.pack.value = LanguagePack(
        languageCode: 'en',
        fallbackLanguageCode: 'ja',
        strings: strings,
      );
      addTearDown(() => SkoLanguageController.pack.value = oldPack);
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final f = await fixture(t);
      final entry = _Entry(f.client);
      final r = _Repo(f.client, entry, 'partner');
      await t.pumpWidget(_app(r, 'Example partner'));
      await t.pumpAndSettle();
      expect(find.text('Contract settlement items'), findsOneWidget);
      expect(find.text('Applies from 2026-12'), findsOneWidget);
      await visible(t, 'Fixed amounts only (no person)');
      await t.tap(find.text('Fixed amounts only (no person)'));
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Statement source person'), findsOneWidget);
      entry.revoke();
      await t.pumpAndSettle();
      expect(
        find.text('Your authentication changed. Reopen this page.'),
        findsWidgets,
      );
      expect(t.takeException(), isNull);
    },
  );
}

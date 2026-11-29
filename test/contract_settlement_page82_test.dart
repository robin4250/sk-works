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

class _Repository extends ContractSettlementRepository {
  _Repository(SupabaseClient client, CommonAllowanceEntryAccess entry)
    : super(client, entry, 'issuer', 'partner', 'worker');
  @override
  bool get current => entry.isOpen;
  List<Map<String, dynamic>>? saved;
  @override
  Future<Map<String, dynamic>> request(
    DateTime month, {
    List<Map<String, dynamic>>? rules,
    int? revision,
  }) async {
    saved = rules;
    return {
      'rules':
          rules ??
          [
            {
              'name': '本人分保険料',
              'reason': '契約に基づく精算',
              'source': 'payroll_social',
            },
            {
              'name': '会社負担保険料',
              'reason': '契約に基づく精算',
              'source': 'payroll_employer_social',
            },
            {
              'name': 'SKB会費',
              'reason': '親睦活動費',
              'source': 'fixed',
              'amount_yen': 10000,
            },
          ],
      'custom_options': [],
      'write_revision': rules == null ? 1 : 2,
      'can_edit': true,
    };
  }
}

void main() {
  testWidgets(
    'narrow settings preserve selected sources, save and hide on grant revocation',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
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
      final entry = _Entry(client);
      final repo = _Repository(client, entry);
      await t.pumpWidget(
        MaterialApp(
          home: ContractSettlementPage(
            repository: repo,
            companyName: '設定先の協力会社',
            initialMonth: DateTime(2026, 12),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('2026年12月から適用'), findsOneWidget);
      expect(find.text('会社負担保険料'), findsNothing);
      await t.scrollUntilVisible(find.text('月次業務支援費精算').first, 120, scrollable: find.byType(Scrollable).last);
      await t.tap(find.text('月次業務支援費精算').first);
      await t.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, '月次業務支援費精算'), findsOneWidget);
      expect(find.text('会社負担保険料'), findsNothing);
      await t.scrollUntilVisible(find.text('この項目を使用'), 160, scrollable: find.byType(Scrollable).last);
      await t.tap(find.text('この項目を使用'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('SKB会費'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(find.text('SKB会費'));
      await t.pumpAndSettle();
      expect(find.text('10000'), findsOneWidget);
      await t.enterText(find.byType(TextFormField).at(1), '旅行・食事会等の親睦活動費');
      await t.scrollUntilVisible(
        find.text('この項目を使用'),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(find.text('この項目を使用'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('この月からの設定を保存'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(find.text('この月からの設定を保存'));
      await t.pumpAndSettle();
      expect(repo.saved!.length, 3);
      expect(repo.saved![1]['name'], '会社負担保険料');
      expect(repo.saved![1]['source'], 'payroll_employer_social');
      expect(repo.saved![2]['amount_yen'], 10000);
      expect(repo.saved![2]['reason'], '旅行・食事会等の親睦活動費');
      expect(
        repo.saved!.take(2).every((r) => !r.containsKey('amount_yen')),
        true,
      );
      expect(t.takeException(), isNull);
      entry.revoke();
      await t.pumpAndSettle();
      expect(find.text('設定先の協力会社'), findsNothing);
      expect(find.textContaining('認証状態が変わりました'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(() async {
        await client.dispose();
        await isolate.dispose();
      });
      entry.dispose();
    },
  );
}

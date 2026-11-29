// Synthetic HTTP fixture for the production prior.items identity rule.
// Permissions are not mocked as real-GoTrue proof.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/payroll_unit_conditions_page.dart';
import 'package:sk_works/features/payroll/payroll_unit_conditions_repository.dart';
import 'package:sk_works/features/payroll/payroll_unit_item_editor.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_gateway88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/worker_basis_contract88.dart';
import 'payroll_monthly_timeline87_test.dart' show MonthlyTimelineApi87, row;
import 'basis_worker88_test.dart' as f;

const familyId89 = 'aaaaaaaa-0000-4000-8000-000000000001';
const roleId89 = 'aaaaaaaa-0000-4000-8000-000000000002';

class MonthlyScope89 implements BasisWorkerGateway88 {
  MonthlyScope89(this.api);
  final MonthlyTimelineApi87 api;
  bool classified = false, current = true;
  @override
  String get companyId => f.cid88;
  @override
  bool currentForWorker(BasisWorkerWorkspace88 value) => current;
  @override
  Future<BasisWorkerWorkspace88> loadWorker(
    String workerId,
    String month,
  ) async {
    final w = f.workerWire88()
      ..['month'] = month
      ..['unit_version'] = api.versions[month] ?? 0;
    w['items'] = [
      for (final raw in api.items(month))
        f.itemWire88(
            raw['id'] as String,
            classified && raw['id'] == familyId89
                ? 'basic_pay'
                : 'separate_allowance',
            rate: raw['rate_yen'] as int,
          )
          ..['name'] = raw['name']
          ..['unit'] = 'month'
          ..['quantity_source'] = 'monthly_fixed'
          ..['quantity'] = 1
          ..['manual_quantity'] = null
          ..['amount_yen'] = raw['rate_yen'],
    ];
    return BasisWorkerWorkspace88.fromJson(
      w,
      companyId: f.cid88,
      workerId: f.wid88,
      actorId: f.aid88,
      sessionId: f.sid88,
      month: month,
    );
  }

  @override
  Future<BasisWorkerSaveReceipt88> saveWorker(
    BasisWorkerWorkspace88 value,
    List<Map<String, dynamic>> items,
  ) async => throw StateError('Legacy copy uses the original unit writer');
}

void main() {
  late MonthlyTimelineApi87 api;
  late SupabaseClient client;
  late PayrollUnitConditionsRepository repository;
  late MonthlyScope89 scope;
  setUp(() {
    api = MonthlyTimelineApi87(companyId: f.cid88, workerId: f.wid88);
    api.snapshots
      ..clear()
      ..addAll({
        '2026-10-01': [row(familyId89, '家族手当', 'month', 15000)],
        '2026-11-01': [row(roleId89, '役職手当', 'month', 3000)],
      });
    client = SupabaseClient(
      'https://monthly-carry-fixture.invalid',
      'synthetic-publishable',
      httpClient: MockClient(api.handle),
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repository = PayrollUnitConditionsRepository.forTesting(
      client,
      () => f.aid88,
    );
    scope = MonthlyScope89(api);
  });
  tearDown(() async => client.dispose());
  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: PayrollUnitConditionsPage(
          repository: repository,
          companyId: f.cid88,
          workerId: f.wid88,
          section: PayrollItemSection.earning,
          unit: PayrollItemUnit.month,
          basisGateway88: scope,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> target(WidgetTester t, String month) async {
    for (var n = 0; n < 36 && api.calls.last['p_month'] != month; n++) {
      final current = api.calls.last['p_month'] as String;
      final icon = find
          .byIcon(
            current.compareTo(month) > 0
                ? Icons.chevron_left
                : Icons.chevron_right,
          )
          .first;
      await t.ensureVisible(icon);
      await t.pumpAndSettle();
      await t.tap(icon);
      await t.pumpAndSettle();
      await t.tap(find.text('月を変更'));
      await t.pumpAndSettle();
    }
    expect(api.calls.last['p_month'], month);
  }

  test(
    'unknown prior UUID is rejected without mutating target data, matching the production guard',
    () async {
      final v = await repository.load(f.cid88, f.wid88, '2026-11-01');
      final before = jsonEncode(api.snapshots);
      await expectLater(
        repository.save(f.cid88, f.wid88, v, [
          ...v.items,
          const PayrollUnitItemDraft(
            id: familyId89,
            section: PayrollItemSection.earning,
            unit: PayrollItemUnit.month,
            name: '家族手当',
            rate: '15000',
            source: 'monthly_fixed',
          ),
        ]),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'SQLSTATE', '22023'),
        ),
      );
      expect(jsonEncode(api.snapshots), before);
    },
  );
  test(
    'a stale target version is rejected before any item or version is changed',
    () async {
      final value = await repository.load(f.cid88, f.wid88, '2026-11-01');
      api.versions['2026-11-01'] = value.version + 1;
      final before = jsonEncode(api.snapshots);
      await expectLater(
        repository.save(f.cid88, f.wid88, value, value.items),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'SQLSTATE', '40001'),
        ),
      );
      expect(jsonEncode(api.snapshots), before);
      expect(api.versions['2026-11-01'], value.version + 1);
    },
  );
  testWidgets(
    'verified ordinary monthly copy submits null new ID and preserves the original source and other target items',
    (t) async {
      await open(t);
      await target(t, '2026-10-01');
      await target(t, '2026-11-01');
      final copy = find.byKey(const ValueKey('copy-saved-monthly-items'));
      await t.ensureVisible(copy);
      await t.pumpAndSettle();
      await t.tap(copy);
      await t.pumpAndSettle();
      expect(find.text('保存済みの月額を参考に新しく追加しますか？'), findsOneWidget);
      await t.tap(find.text('この月に新しく追加'));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('new-unit-item-carry-0-0-rate')),
        findsOneWidget,
      );
      final register = find.widgetWithText(FilledButton, '登録');
      await t.ensureVisible(register);
      await t.pumpAndSettle();
      await t.tap(register);
      await t.pumpAndSettle();
      final saved = api.calls.lastWhere(
        (v) => v['function'] == 'save_payroll_unit_conditions',
      );
      expect((saved['p_items'] as List).last['id'], isNull);
      final targetRows = api.snapshots['2026-11-01']!;
      expect(targetRows.length, 2);
      expect(
        targetRows.singleWhere((v) => v['id'] == roleId89)['rate_yen'],
        3000,
      );
      expect(
        targetRows.singleWhere((v) => v['name'] == '家族手当')['id'],
        isNot(familyId89),
      );
      expect(api.snapshots['2026-10-01']!.single['rate_yen'], 15000);
    },
  );
  testWidgets(
    'target same name and unit with a different ID prevents a duplicate addition',
    (t) async {
      api.snapshots['2026-11-01'] = [row(roleId89, '家族手当', 'month', 20000)];
      await open(t);
      await target(t, '2026-10-01');
      await target(t, '2026-11-01');
      expect(
        find.byKey(const ValueKey('copy-saved-monthly-items')),
        findsNothing,
      );
      expect(api.snapshots['2026-11-01']!.single['rate_yen'], 20000);
    },
  );
  testWidgets(
    'classified basic-pay monthly items are not cloned into the ordinary writer',
    (t) async {
      scope.classified = true;
      await open(t);
      await target(t, '2026-10-01');
      await target(t, '2026-11-01');
      expect(
        find.byKey(const ValueKey('copy-saved-monthly-items')),
        findsNothing,
      );
      expect(
        api.calls.where((v) => v['function'] == 'save_payroll_unit_conditions'),
        isEmpty,
      );
    },
  );
  testWidgets(
    'classification changed after visiting the source month blocks a stale copy before registration',
    (t) async {
      await open(t);
      await target(t, '2026-10-01');
      await target(t, '2026-11-01');
      scope.classified = true;
      final copy = find.byKey(const ValueKey('copy-saved-monthly-items'));
      await t.ensureVisible(copy);
      await t.pumpAndSettle();
      await t.tap(copy);
      await t.pumpAndSettle();
      expect(find.textContaining('追加元の月額設定を確認できません'), findsOneWidget);
      expect(find.text('この月に新しく追加'), findsNothing);
      expect(
        api.calls.where((v) => v['function'] == 'save_payroll_unit_conditions'),
        isEmpty,
      );
    },
  );
}

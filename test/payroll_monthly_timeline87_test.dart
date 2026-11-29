import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/individual_payroll_settings_page.dart';
import 'package:sk_works/features/payroll/individual_payroll_settings_repository.dart';
import 'package:sk_works/features/payroll/payroll_unit_conditions_page.dart';
import 'package:sk_works/features/payroll/payroll_unit_conditions_repository.dart';
import 'package:sk_works/features/payroll/resident_tax_capability.dart';

Map<String, Object?> row(String id, String name, String unit, int rate) => {
  'id': id,
  'section': 'earning',
  'unit': unit,
  'name': name,
  'rate_yen': rate,
  'source': unit == 'month' ? 'monthly_fixed' : 'attendance_days',
  'quantity': null,
};

// Models the production prior.items identity restriction; not an Auth fixture.
class MonthlyTimelineApi87 {
  MonthlyTimelineApi87({
    this.companyId = 'company-a',
    this.workerId = 'worker-a',
  });
  final String companyId, workerId;
  final snapshots = <String, List<Map<String, Object?>>>{
    '2026-10-01': [row('daily-oct', '日手当', 'day', 1000)],
    '2026-11-01': [
      row('daily-nov', '日手当', 'day', 2000),
      row('role', '別の月額', 'month', 3000),
    ],
  };
  final calls = <Map<String, dynamic>>[];
  final received = <String>[];
  final versions = <String, int>{};
  bool canEdit = true;
  int generated = 0;
  List<Map<String, Object?>> items(String month) {
    final keys =
        snapshots.keys.where((key) => key.compareTo(month) <= 0).toList()
          ..sort();
    return keys.isEmpty ? [] : snapshots[keys.last]!;
  }

  Future<http.Response> handle(http.Request request) async {
    final function = request.url.pathSegments.last;
    received.add(request.url.toString());
    if (function == 'payroll_unit_conditions_contract_version') {
      return http.Response(
        '1',
        200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }
    final body = Map<String, dynamic>.from(jsonDecode(request.body) as Map);
    calls.add({'function': function, ...body});
    final month = body['p_month'] as String;
    if (function == 'save_payroll_unit_conditions') {
      expect(body['p_company_id'], companyId);
      expect(body['p_worker_id'], workerId);
      if (body['p_expected_version'] != (versions[month] ?? 0)) {
        return http.Response(
          jsonEncode({'code': '40001', 'message': 'stale payroll version'}),
          409,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }
      final prior = items(month);
      for (final raw in body['p_items'] as List) {
        final id = raw['id'];
        if (id != null &&
            !prior.any(
              (p) =>
                  p['id'] == id &&
                  p['section'] == raw['section'] &&
                  p['unit'] == raw['unit'] &&
                  p['name'] == raw['name'] &&
                  p['source'] == raw['source'],
            )) {
          return http.Response(
            jsonEncode({
              'code': '22023',
              'message': 'unknown payroll item identity',
            }),
            400,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
      }
      snapshots[month] = [
        for (final raw in body['p_items'] as List)
          {
            ...Map<String, Object?>.from(raw as Map),
            'id':
                raw['id'] ??
                'aaaaaaaa-aaaa-4aaa-8aaa-${(generated++).toString().padLeft(12, '0')}',
            'source': raw['unit'] == 'month'
                ? 'monthly_fixed'
                : 'attendance_days',
          },
      ];
      versions[month] = (versions[month] ?? 0) + 1;
    }
    return http.Response(
      jsonEncode({
        'version': versions[month] ?? 0,
        'month': month,
        'can_edit': canEdit,
        'items': items(month),
      }),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

class _Repository extends IndividualPayrollSettingsRepository {
  // ignore: use_super_parameters
  _Repository(
    SupabaseClient client,
    this.units, {
    this.edit = true,
    this.initial,
  }) : super.forTesting(client);
  final PayrollUnitConditionsRepository units;
  final bool edit;
  final Map<String, dynamic>? initial;
  final saves = <Map<String, dynamic>>[];
  @override
  PayrollUnitConditionsRepository get unitConditions => units;
  @override
  Future<IndividualPayrollWorkspace> loadWorkspace() async =>
      IndividualPayrollWorkspace(
        companyId: 'company-a',
        canView: true,
        canEdit: edit,
        isAdmin: edit,
        workers: const [IndividualPayrollWorker(id: 'worker-a', name: 'テスト社員')],
      );
  @override
  Future<bool> supportsPaidLeaveWages() async => false;
  @override
  Future<ResidentTaxCapability> residentTaxCapability() async =>
      ResidentTaxCapability.legacy;
  @override
  Future<IndividualPayrollSetting> loadSetting(String workerId) async =>
      IndividualPayrollSetting(
        workerId: workerId,
        values: {
          'company_id': 'company-a',
          'pay_type': 'daily',
          'day_daily': 10000,
          'custom_earnings': [
            {'name': '従来の月額', 'amount_yen': 500},
          ],
          'custom_deductions': <Object>[],
          ...?initial,
        },
      );
  @override
  Future<void> saveSetting({
    required String workerId,
    required Map<String, dynamic> values,
  }) async {
    expect(workerId, 'worker-a');
    saves.add(Map.of(values));
  }
}

void main() {
  late MonthlyTimelineApi87 api;
  late SupabaseClient client;
  late _Repository repository;
  setUp(() {
    api = MonthlyTimelineApi87();
    client = SupabaseClient(
      'https://synthetic.invalid',
      'synthetic-anon',
      httpClient: MockClient(api.handle),
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repository = _Repository(
      client,
      PayrollUnitConditionsRepository.forTesting(client, () => 'actor-a'),
    );
  });
  tearDown(() async => client.dispose());
  final add = find.byKey(const ValueKey('individual-payroll-add'));
  final save = find.byKey(const ValueKey('individual-payroll-register'));
  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(home: IndividualPayrollSettingsPage(repository: repository)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> move(WidgetTester tester, int offset) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final icon = find.descendant(
      of: find.byType(PayrollUnitConditionsPage),
      matching: find.byIcon(
        offset < 0 ? Icons.chevron_left : Icons.chevron_right,
      ),
    );
    await tester.ensureVisible(icon);
    await tester.tap(icon);
    await tester.pumpAndSettle();
    await tester.tap(find.text('月を変更'));
    await tester.pumpAndSettle();
  }

  Future<void> target(WidgetTester tester, int year, int month) async {
    var current = DateTime.now();
    expect(
      api.calls,
      isNotEmpty,
      reason:
          'requests ${api.received}; panel ${find.byType(PayrollUnitConditionsPage).evaluate().length}; texts ${tester.widgetList<Text>(find.byType(Text)).map((x) => x.data).whereType<String>().where((x) => x.contains("取得") || x.contains("準備"))}',
    );
    final load = api.calls.lastWhere(
      (x) => x['function'] == 'payroll_unit_conditions',
    );
    current = DateTime.parse(load['p_month'] as String);
    var distance = (year - current.year) * 12 + month - current.month;
    while (distance != 0) {
      await move(tester, distance.sign);
      distance -= distance.sign;
    }
  }

  Future<void> register(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'historical monthly add uses October RPC and keeps November and daily snapshots',
    (tester) async {
      await open(tester);
      await target(tester, 2026, 10);
      final november = jsonEncode(api.snapshots['2026-11-01']);
      expect(find.text('対象月を登録'), findsOneWidget);
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('new-unit-item-0-name')),
        '期間家族手当',
      );
      await tester.enterText(
        find.byKey(const ValueKey('new-unit-item-0-rate')),
        '15000',
      );
      await register(tester);
      final call = api.calls.lastWhere(
        (x) => x['function'] == 'save_payroll_unit_conditions',
      );
      expect(call['p_month'], '2026-10-01');
      expect((call['p_items'] as List).length, 2);
      expect(
        api.snapshots['2026-10-01']!.first,
        row('daily-oct', '日手当', 'day', 1000),
      );
      expect(jsonEncode(api.snapshots['2026-11-01']), november);
      expect(
        repository.saves,
        isEmpty,
        reason: 'monthly timeline never changes current worker settings',
      );
      final family = api.snapshots['2026-10-01']!.last;
      expect(family['rate_yen'], 15000);
      expect(family['unit'], 'month');
      // A later explicit version cannot accept an absent historical UUID.
      // Without classification evidence this legacy route offers normal add/edit.
      await target(tester, 2026, 11);
      expect(
        find.byKey(const ValueKey('copy-saved-monthly-items')),
        findsNothing,
      );
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('new-unit-item-0-name')),
        '期間家族手当',
      );
      await tester.enterText(
        find.byKey(const ValueKey('new-unit-item-0-rate')),
        '15000',
      );
      await register(tester);
      final novemberFamily = api.snapshots['2026-11-01']!.last;
      expect(novemberFamily['id'], isNot(family['id']));
      final novemberSaved = jsonEncode(api.snapshots['2026-11-01']);
      final newCall = api.calls.lastWhere(
        (x) => x['function'] == 'save_payroll_unit_conditions',
      );
      expect((newCall['p_items'] as List).last['id'], isNull);
      await target(tester, 2027, 1);
      expect(
        find.byKey(const ValueKey('copy-saved-monthly-items')),
        findsNothing,
      );
      final rate = find.byKey(ValueKey('${novemberFamily['id']}-rate'));
      await tester.ensureVisible(rate);
      await tester.enterText(rate, '0');
      await register(tester);
      final january = api.snapshots['2027-01-01']!;
      expect(
        january.singleWhere((x) => x['id'] == novemberFamily['id'])['rate_yen'],
        0,
      );
      expect(
        january.singleWhere((x) => x['id'] == 'daily-nov'),
        row('daily-nov', '日手当', 'day', 2000),
      );
      expect(
        january.singleWhere((x) => x['id'] == 'role'),
        row('role', '別の月額', 'month', 3000),
      );
      expect(jsonEncode(api.snapshots['2026-11-01']), novemberSaved);
      expect(api.snapshots['2026-10-01']!.last['rate_yen'], 15000);
      expect(
        api.calls.lastWhere(
          (x) => x['function'] == 'save_payroll_unit_conditions',
        )['p_month'],
        '2027-01-01',
      );
      expect(repository.saves, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'legacy current monthly custom save is explicit and uses only existing worker writer',
    (tester) async {
      await open(tester);
      final mode = find.byKey(const ValueKey('monthly-payroll-storage-mode'));
      await tester.ensureVisible(mode);
      await tester.tap(
        find.descendant(of: mode, matching: find.text('従来の現在設定')),
      );
      await tester.pumpAndSettle();
      final amount = find.widgetWithText(TextFormField, '支給1 金額');
      await tester.ensureVisible(amount);
      await tester.enterText(amount, '789');
      await register(tester);
      await tester.tap(find.text('確定して保存'));
      await tester.pumpAndSettle();
      expect(repository.saves.length, 1);
      expect(repository.saves.single['custom_earnings'], [
        {'name': '従来の月額', 'amount_yen': 789},
      ]);
      expect(
        api.calls.where((x) => x['function'] == 'save_payroll_unit_conditions'),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'empty past monthly panel stays visible and read-only cannot add/save',
    (tester) async {
      api.snapshots.clear();
      api.canEdit = false;
      repository = _Repository(
        client,
        PayrollUnitConditionsRepository.forTesting(client, () => 'actor-a'),
        edit: false,
      );
      await open(tester);
      await target(tester, 2026, 10);
      expect(find.text('2026/10 給与の確認月'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(add).onPressed, isNull);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(
        find.byKey(const ValueKey('copy-saved-monthly-items')),
        findsNothing,
      );
      expect(
        api.calls.where((x) => x['function'] == 'save_payroll_unit_conditions'),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'saved legacy summary shows family/transport and excludes zero and unsaved inputs',
    (tester) async {
      repository = _Repository(
        client,
        PayrollUnitConditionsRepository.forTesting(client, () => 'actor-a'),
        initial: {
          'family_monthly': 15000,
          'transport_monthly': 3000,
          'custom_earnings': [
            {'name': '登録済み任意', 'amount_yen': 800},
            {'name': '0円候補', 'amount_yen': 0},
          ],
        },
      );
      await open(tester);
      final card = find.byKey(const ValueKey('saved-legacy-monthly-支給'));
      await tester.ensureVisible(card);
      expect(
        find.descendant(of: card, matching: find.text('保存済みの従来月額：正数項目3件')),
        findsOneWidget,
      );
      for (final text in ['家族手当：15000円', '交通費：3000円', '登録済み任意：800円']) {
        expect(
          find.descendant(of: card, matching: find.text(text)),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(of: card, matching: find.textContaining('0円候補')),
        findsNothing,
      );
      expect(
        find.descendant(of: card, matching: find.textContaining('二重加算')),
        findsOneWidget,
      );
      final review = find.byKey(const ValueKey('review-legacy-monthly-支給'));
      await tester.ensureVisible(review);
      await tester.tap(review);
      await tester.pumpAndSettle();
      final amount = find.widgetWithText(TextFormField, '支給1 金額');
      await tester.ensureVisible(amount);
      await tester.enterText(amount, '99999');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final mode = find.byKey(const ValueKey('monthly-payroll-storage-mode'));
      await tester.ensureVisible(mode);
      await tester.tap(
        find.descendant(of: mode, matching: find.text('対象月別の手当')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.text('登録済み任意：800円')),
        findsOneWidget,
        reason: 'summary comes from saved values, not unsaved form controllers',
      );
      expect(repository.saves, isEmpty);
      expect(
        api.calls.where((x) => x['function'] == 'save_payroll_unit_conditions'),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'zero initial monthly suggestions are not presented as registered positive settings',
    (tester) async {
      repository = _Repository(
        client,
        PayrollUnitConditionsRepository.forTesting(client, () => 'actor-a'),
        initial: {
          'family_monthly': 0,
          'transport_monthly': 0,
          'custom_earnings': null,
        },
      );
      await open(tester);
      final card = find.byKey(const ValueKey('saved-legacy-monthly-支給'));
      await tester.ensureVisible(card);
      expect(
        find.descendant(of: card, matching: find.text('保存済みの従来月額：正数項目0件')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.textContaining('家族手当：')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('review-legacy-monthly-支給')),
        findsOneWidget,
      );
      expect(repository.saves, isEmpty);
      expect(
        api.calls.where((x) => x['function'] == 'save_payroll_unit_conditions'),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/payroll_formula_repository85.dart';
import 'package:sk_works/features/payroll/payroll_formula_page85.dart';
import 'package:sk_works/features/payroll/payroll_unit_conditions_repository.dart';
import 'package:sk_works/features/payroll/payroll_unit_item_editor.dart';
import 'package:sk_works/features/payroll/individual_allowance_rows.dart';

Map<String, dynamic> workspace({
  String month = '2027-01-01',
  bool canEdit = true,
  bool company = true,
}) => {
  'contract_version': 1, 'company_id': 'c', 'worker_id': 'w', 'month': month,
  'actor_id': 'actor',
  'session_id': 'sid-a',
  'company_policy': {
    'company_id': 'c',
    'worker_id': null,
    'starts_on': month,
    'hours_per_day': 7,
    'inherit_company': false,
  },
  'can_edit': canEdit,
  'can_edit_company': company,
  'source_token': 'source-v1',
  // Explicit hypothetical 7-hour fixture, not a scheduled user setting.
  'effective': {
    'hours_per_day': 7,
    'scope': 'company',
    'starts_on': '2027-01-01',
    'rounding': 'final_yen',
    'premium_scope': 'normal_day_only',
  },
  'supported_quantities': [
    'attendance_days',
    'paid_leave_days',
    'overtime_hours',
    'early_hours',
  ],
};
Map<String, dynamic> forecast() => {
  'contract_version': 1,
  'company_id': 'c',
  'worker_id': 'w',
  'month': '2027-01-01',
  'source_token': 'source-v1',
  'actor_id': 'actor',
  'session_id': 'sid-a',
  'forecast': true,
  'writes_performed': false,
  'gross_pay': 569643,
  'deductions': null,
  'net_pay': null,
  'tax_status': 'unavailable',
  'warnings': <String>[],
  'items': [
    {'name': '基本給', 'amount_yen': 325000},
  ],
};
void main() {
  test(
    'unsupported calculations explain limitations instead of blaming authentication',
    () {
      for (final code in [
        'forecast_legacy_custom_earnings_unsupported',
        'forecast_company_common_quantities_unsupported',
        'forecast_checkout_allowance_quantities_unsupported',
        'hour_item_forecast_quantity_unavailable',
      ]) {
        final text = payrollFormulaErrorMessage85(
          PostgrestException(message: code, code: '22023'),
          forecast: true,
        );
        expect(text, contains('未対応項目を省いた金額は表示しません'));
        expect(text, isNot(contains('認証')));
      }
      expect(
        payrollFormulaErrorMessage85(
          const PostgrestException(
            message: 'forecast_duplicate_family_source',
            code: '22023',
          ),
        ),
        contains('家族手当'),
      );
      expect(
        payrollFormulaErrorMessage85(
          const PostgrestException(
            message: 'selected_daily_premium_non_day_unsupported',
            code: '22023',
          ),
        ),
        contains('夜勤・休日'),
      );
      final safe = payrollFormulaErrorMessage85(
        const PostgrestException(
          message: 'SQL sensitive-test-detail',
          code: '57014',
        ),
        forecast: true,
      );
      expect(safe, contains('入力内容と保存済み条件'));
      expect(safe, isNot(contains('認証')));
      expect(safe, isNot(contains('sensitive-test-detail')));
      expect(
        payrollFormulaErrorMessage85(
          const PostgrestException(message: 'denied', code: '42501'),
        ),
        contains('認証と権限'),
      );
    },
  );

  test(
    'day flags retain defaults and reject malformed and wrong-scope true',
    () {
      final item = {
        'id': 'i',
        'name': '日手当',
        'section': 'earning',
        'unit': 'day',
        'rate_yen': 2000,
      };
      Map<String, dynamic> response(Map item) => {
        'version': 1,
        'month': '2026-10-01',
        'can_edit': true,
        'day_basis_contract_version': 1,
        'items': [item],
      };
      final old = PayrollUnitConditions.fromJson(response(item));
      expect(old.items.single.includePaidLeave, false);
      final changed = PayrollUnitConditions.fromJson(
        response({
          ...item,
          'include_paid_leave': true,
          'include_in_overtime_base': true,
        }),
      );
      expect(changed.items.single.includePaidLeave, true);
      expect(changed.items.single.includeInOvertimeBase, true);
      expect(
        () => PayrollUnitConditions.fromJson(
          response({...item, 'include_paid_leave': 'true'}),
        ),
        throwsStateError,
      );
      expect(
        () => PayrollUnitConditions.fromJson(
          response({
            ...item,
            'unit': 'month',
            'include_in_overtime_base': true,
          }),
        ),
        throwsStateError,
      );
      expect(samePayrollUnitItems(old.items, changed.items), false);
    },
  );
  test(
    'future reads and forecasts call only read endpoints, preserve selected month',
    () async {
      final calls = <String>[];
      final repo = PayrollFormulaRepository85(
        sessionId: () => 'sid-a',
        actor: () => 'actor',
        rpc: (name, params) async {
          calls.add(name);
          expect(params['p_month'], '2027-01-01');
          return name == 'payroll_formula_workspace85'
              ? workspace()
              : forecast();
        },
      );
      final state = await repo.load('c', 'w', '2027-01-01');
      final result = await repo.preview(state, {
        'attendance_days': 23,
        'paid_leave_days': 2,
        'overtime_hours': 5,
        'early_hours': 0,
      });
      expect(result.gross, 569643);
      expect(result.net, isNull);
      expect(calls, [
        'payroll_formula_workspace85',
        'payroll_formula_preview85',
      ]);
    },
  );
  test(
    'January preserves saved eight hours without automatically reserving seven',
    () async {
      final calls = <String>[];
      final repo = PayrollFormulaRepository85(
        sessionId: () => 'sid-a',
        actor: () => 'actor',
        rpc: (name, params) async {
          calls.add(name);
          return {
            ...workspace(),
            'effective': {
              'hours_per_day': 8,
              'scope': 'legacy',
              'starts_on': null,
              'rounding': 'final_yen',
              'premium_scope': 'normal_day_only',
            },
          };
        },
      );
      final state = await repo.load('c', 'w', '2027-01-01');
      expect(state.hoursPerDay, 8);
      expect(calls, ['payroll_formula_workspace85']);
    },
  );
  test(
    'workspace scope, unknown quantities and actor changes fail closed',
    () async {
      expect(
        () => PayrollFormulaWorkspace85.parse(
          workspace(),
          'other',
          'w',
          '2027-01-01',
          'actor',
          'sid-a',
        ),
        throwsStateError,
      );
      expect(
        () => PayrollFormulaWorkspace85.parse(
          {
            ...workspace(),
            'supported_quantities': ['invented'],
          },
          'c',
          'w',
          '2027-01-01',
          'actor',
          'sid-a',
        ),
        throwsStateError,
      );
      String? actor = 'actor';
      final repo = PayrollFormulaRepository85(
        sessionId: () => 'sid-a',
        actor: () => actor,
        rpc: (name, params) async {
          actor = 'different';
          return workspace();
        },
      );
      await expectLater(repo.load('c', 'w', '2027-01-01'), throwsStateError);
    },
  );
  test(
    'future save is explicit, CAS and company permission are enforced',
    () async {
      final calls = <Map<String, dynamic>>[];
      final repo = PayrollFormulaRepository85(
        sessionId: () => 'sid-a',
        actor: () => 'actor',
        rpc: (name, params) async {
          calls.add({'name': name, ...params});
          return workspace();
        },
      );
      final noCompany = PayrollFormulaWorkspace85.parse(
        workspace(company: false),
        'c',
        'w',
        '2027-01-01',
        'actor',
        'sid-a',
      );
      await expectLater(
        repo.save(
          noCompany,
          hoursPerDay: 7,
          companyScope: true,
          inheritCompany: false,
        ),
        throwsStateError,
      );
      expect(calls, isEmpty);
      final state = PayrollFormulaWorkspace85.parse(
        workspace(),
        'c',
        'w',
        '2027-01-01',
        'actor',
        'sid-a',
      );
      await repo.save(
        state,
        hoursPerDay: 7,
        companyScope: true,
        inheritCompany: false,
      );
      expect(calls.single['p_expected_source'], 'source-v1');
      expect(calls.single['p_scope'], 'company');
      expect(calls.single['p_month'], '2027-01-01');
    },
  );
  test(
    'save rejects a response that did not save the requested policy',
    () async {
      final current = PayrollFormulaWorkspace85.parse(
        workspace(),
        'c',
        'w',
        '2027-01-01',
        'actor',
        'sid-a',
      );
      final repo = PayrollFormulaRepository85(
        sessionId: () => 'sid-a',
        actor: () => 'actor',
        rpc: (name, params) async => {
          ...workspace(),
          'company_policy': {
            'company_id': 'c',
            'worker_id': null,
            'starts_on': '2027-01-01',
            'hours_per_day': 8,
            'inherit_company': false,
          },
        },
      );
      await expectLater(
        repo.save(
          current,
          hoursPerDay: 7,
          companyScope: true,
          inheritCompany: false,
        ),
        throwsStateError,
      );
    },
  );
  test(
    'session claims require a readable nonempty SID without exposing values',
    () {
      String token(Object claims) =>
          'synthetic.${base64Url.encode(utf8.encode(jsonEncode(claims)))}.synthetic';
      expect(
        payrollFormulaSessionId85(token({'session_id': 'sid-a'})),
        'sid-a',
      );
      for (final input in [
        null,
        'bad',
        'a.bad.c',
        token({}),
        token({'session_id': ''}),
        token({'session_id': 3}),
      ]) {
        expect(payrollFormulaSessionId85(input), isNull);
      }
    },
  );
  test(
    'foreign SID in workspace save and forecast responses is rejected',
    () async {
      var endpoint = 'load';
      final repo = PayrollFormulaRepository85(
        actor: () => 'actor',
        sessionId: () => 'sid-a',
        rpc: (name, params) async => {
          ...(endpoint == 'preview' ? forecast() : workspace()),
          'session_id': 'foreign-sid',
        },
      );
      await expectLater(repo.load('c', 'w', '2027-01-01'), throwsStateError);
      final current = PayrollFormulaWorkspace85.parse(
        workspace(),
        'c',
        'w',
        '2027-01-01',
        'actor',
        'sid-a',
      );
      endpoint = 'save';
      await expectLater(
        repo.save(
          current,
          hoursPerDay: 7,
          companyScope: true,
          inheritCompany: false,
        ),
        throwsStateError,
      );
      endpoint = 'preview';
      await expectLater(
        repo.preview(current, {'attendance_days': 23}),
        throwsStateError,
      );
    },
  );
  test(
    'same UID new SID invalidates old workspace before making an RPC',
    () async {
      String? sid = 'sid-b';
      final calls = <String>[];
      final repo = PayrollFormulaRepository85(
        actor: () => 'actor',
        sessionId: () => sid,
        rpc: (name, params) async {
          calls.add(name);
          return workspace();
        },
      );
      final current = PayrollFormulaWorkspace85.parse(
        workspace(),
        'c',
        'w',
        '2027-01-01',
        'actor',
        'sid-a',
      );
      await expectLater(
        repo.save(
          current,
          hoursPerDay: 7,
          companyScope: true,
          inheritCompany: false,
        ),
        throwsStateError,
      );
      await expectLater(
        repo.preview(current, {'attendance_days': 23}),
        throwsStateError,
      );
      expect(calls, isEmpty);
      sid = null;
      await expectLater(repo.load('c', 'w', '2027-01-01'), throwsStateError);
      expect(calls, isEmpty);
    },
  );
  test('same UID session changes during an RPC reject late results', () async {
    String? sid = 'sid-a';
    final repo = PayrollFormulaRepository85(
      actor: () => 'actor',
      sessionId: () => sid,
      rpc: (name, params) async {
        sid = 'sid-b';
        return name == 'payroll_formula_preview85' ? forecast() : workspace();
      },
    );
    final current = PayrollFormulaWorkspace85.parse(
      workspace(),
      'c',
      'w',
      '2027-01-01',
      'actor',
      'sid-a',
    );
    await expectLater(repo.load('c', 'w', '2027-01-01'), throwsStateError);
    sid = 'sid-a';
    await expectLater(
      repo.save(
        current,
        hoursPerDay: 7,
        companyScope: true,
        inheritCompany: false,
      ),
      throwsStateError,
    );
    sid = 'sid-a';
    await expectLater(
      repo.preview(current, {'attendance_days': 23}),
      throwsStateError,
    );
  });
  test('changed forecast conditions and unsupported scope fail closed', () {
    final state = PayrollFormulaWorkspace85.parse(
      workspace(),
      'c',
      'w',
      '2027-01-01',
      'actor',
      'sid-a',
    );
    expect(
      () => PayrollFormulaForecast85.parse({
        ...forecast(),
        'source_token': 'changed',
      }, state),
      throwsStateError,
    );
    expect(
      () => PayrollFormulaWorkspace85.parse(
        {
          ...workspace(),
          'supported_quantities': ['night_days'],
        },
        'c',
        'w',
        '2027-01-01',
        'actor',
        'sid-a',
      ),
      throwsStateError,
    );
  });
  test('unknown deductions never become zero or a false net', () {
    final state = PayrollFormulaWorkspace85.parse(
      workspace(),
      'c',
      'w',
      '2027-01-01',
      'actor',
      'sid-a',
    );
    expect(
      () =>
          PayrollFormulaForecast85.parse({...forecast(), 'net_pay': 0}, state),
      throwsStateError,
    );
    expect(
      () => PayrollFormulaForecast85.parse({
        ...forecast(),
        'writes_performed': true,
      }, state),
      throwsStateError,
    );
    expect(
      () => PayrollFormulaForecast85.parse({
        ...forecast(),
        'tax_status': 'calculated',
      }, state),
      throwsStateError,
    );
  });
  testWidgets('phone forecast is visibly provisional and cannot save payroll', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final calls = <String>[];
    final repo = PayrollFormulaRepository85(
      sessionId: () => 'sid-a',
      actor: () => 'actor',
      rpc: (name, params) async {
        calls.add(name);
        return name == 'payroll_formula_workspace85' ? workspace() : forecast();
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PayrollFormulaPage85(
          repository: repo,
          companyId: 'c',
          workerId: 'w',
          workerName: 'テスト社員',
          initialMonth: DateTime(2027, 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final preview = find.byKey(const ValueKey('formula-preview'));
    await tester.ensureVisible(preview);
    await tester.pumpAndSettle();
    await tester.tap(preview);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('税・保険料はこの予定試算では未算定のため、差引額は表示しません。'));
    await tester.pumpAndSettle();
    expect(find.text('予定の試算結果'), findsOneWidget);
    expect(find.text('税・保険料はこの予定試算では未算定のため、差引額は表示しません。'), findsOneWidget);
    expect(calls, ['payroll_formula_workspace85', 'payroll_formula_preview85']);
    expect(tester.takeException(), isNull);
  });
  testWidgets('day inclusion checkboxes preserve payment rows independently', (
    tester,
  ) async {
    List<PayrollUnitItemDraft>? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PayrollUnitItemEditor(
            initialItems: const [
              PayrollUnitItemDraft(
                id: 'i',
                section: PayrollItemSection.earning,
                unit: PayrollItemUnit.day,
                name: '支給手当',
                rate: '2000',
              ),
            ],
            section: PayrollItemSection.earning,
            unit: PayrollItemUnit.day,
            canEdit: true,
            enableDayBasis: true,
            onRegister: (items) async {
              saved = items;
            },
            showDailyReportOption: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('i-paid-leave')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('i-overtime-base')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('登録'));
    await tester.pumpAndSettle();
    expect(saved!.single.rate, '2000');
    expect(saved!.single.includePaidLeave, true);
    expect(saved!.single.includeInOvertimeBase, true);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'legacy checkout-selected allowance slots do not expose generic day flags',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PayrollUnitItemEditor(
              initialItems: const [
                PayrollUnitItemDraft(
                  id: 'worker-allowance-slot-1',
                  section: PayrollItemSection.earning,
                  unit: PayrollItemUnit.day,
                  name: 'PC',
                  rate: '1000',
                  source: 'selected_allowance_days',
                ),
              ],
              section: PayrollItemSection.earning,
              unit: PayrollItemUnit.day,
              canEdit: true,
              enableDayBasis: true,
              onRegister: (items) async {},
              showDailyReportOption: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('有給を含める'), findsNothing);
      expect(find.text('残業計算に含める'), findsNothing);
    },
  );
}

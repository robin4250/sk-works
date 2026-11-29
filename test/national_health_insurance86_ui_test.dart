import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/national_health_insurance_page86.dart';
import 'package:sk_works/features/payroll/payroll_tax_conditions_page.dart';

void main() {
  Future<void> show(
    WidgetTester t, {
    bool apply = false,
    ValueChanged<NationalHealthDraft86?>? done,
  }) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final result = await Navigator.of(c)
                    .push<NationalHealthDraft86>(
                      MaterialPageRoute(
                        builder: (_) => NationalHealthInsurancePage86(
                          initialMonth: DateTime(2026, 10),
                          canApply: apply,
                        ),
                      ),
                    );
                done?.call(result);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
  }

  Future<void> enter(WidgetTester t, String label, String value) async {
    final f = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    );
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.enterText(f, value);
    await t.pumpAndSettle();
  }

  Future<void> pick(WidgetTester t, String key, String label) async {
    final f = find.byKey(ValueKey(key));
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
    await t.tap(find.text(label).last);
    await t.pumpAndSettle();
  }

  Future<void> notice(WidgetTester t) async {
    await pick(t, 'national-provider', 'その他の国保組合（通知額）');
    await enter(t, '対象の保険月（YYYY-MM）', '2026-10');
    await enter(t, '保険者の正式名称', 'Example union');
    await enter(t, '通知書の名称・根拠', 'October notice');
    await enter(t, '当月の医療分・後期高齢者支援分（円）', '20000');
    await enter(t, '当月の介護分（円・対象外は0）', '3000');
    await enter(t, '当月の子ども・子育て支援分（円・対象外は0）', '400');
    final b = find.byKey(const ValueKey('national-calculate'));
    await t.ensureVisible(b);
    await t.pumpAndSettle();
    await t.tap(b);
    await t.pumpAndSettle();
  }

  testWidgets(
    'provider is unselected and Back preserves caller without saving',
    (t) async {
      var returned = false;
      NationalHealthDraft86? result;
      await show(
        t,
        done: (r) {
          returned = true;
          result = r;
        },
      );
      expect(find.byKey(const ValueKey('national-calculate')), findsNothing);
      expect(
        find.text('現在は試算のみです。対応した保存機能・編集権限・料率計算モードが必要です。'),
        findsOneWidget,
      );
      await t.pageBack();
      await t.pumpAndSettle();
      expect(returned, true);
      expect(result, isNull);
    },
  );
  testWidgets('notice is trial only when save capability is absent', (t) async {
    await show(t);
    await notice(t);
    final b = find.byKey(const ValueKey('national-apply'));
    await t.scrollUntilVisible(
      b,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(b);
    await t.pumpAndSettle();
    expect(t.widget<OutlinedButton>(b).onPressed, isNull);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'direct payment draft retains premiums but never converts all insurance to manual',
    (t) async {
      NationalHealthDraft86? result;
      await show(t, apply: true, done: (r) => result = r);
      await notice(t);
      await pick(t, 'national-payment', '本人が直接納付する');
      final b = find.byKey(const ValueKey('national-apply'));
      await t.ensureVisible(b);
      await t.pumpAndSettle();
      await t.tap(b);
      await t.pumpAndSettle();
      await t.tap(find.text('条件に入力'));
      await t.pumpAndSettle();
      expect(result!.value['payment_method'], 'direct_payment');
      expect(result!.value['employee_premiums'], {
        'health_insurance': 20000,
        'nursing_insurance': 3000,
        'child_support': 400,
      });
      expect(result!.value.containsKey('insurance_mode'), false);
      expect(result!.value.containsKey('pension'), false);
      expect(result!.value.containsKey('employment'), false);
    },
  );
  testWidgets('changing insurance month invalidates the old quote', (t) async {
    await show(t, apply: true);
    await notice(t);
    final apply = find.byKey(const ValueKey('national-apply'));
    await t.scrollUntilVisible(
      apply,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(apply, findsOneWidget);
    final month = find.byKey(const ValueKey('national-month'));
    await t.scrollUntilVisible(
      month,
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await enter(t, '対象の保険月（YYYY-MM）', '2026-11');
    // Return to the result location before asserting absence; a lazy unbuilt
    // offscreen result alone would not prove that the old quote was invalidated.
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('national-calculate')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(apply, findsNothing);
  });
  testWidgets('health enrollment can change without removing pension', (
    t,
  ) async {
    final conditions = {
      'insurance_mode': 'rates',
      'income_mode': 'fixed',
      'health': true,
      'pension': true,
      'employment': true,
      'nursing': true,
      'child_support': true,
      'birth_date': '1980-01-01',
      'health_base_yen': 220000,
      'pension_base_yen': 220000,
      'dependents': 0,
      'non_taxable_yen': 0,
      'employment_excluded_yen': 0,
      'additional_social_deduction_yen': 0,
    };
    await t.pumpWidget(
      MaterialApp(
        home: PayrollTaxConditionsPage(
          companyId: 'c',
          workerId: 'w',
          month: DateTime(2026, 10),
          rpc: (name, args) async => {
            'company_id': 'c',
            'worker_id': 'w',
            'can_edit': true,
            'items': [
              {'starts_on': '2026-10-01', 'version': 1, 'value': conditions},
            ],
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    final health = find.byKey(const ValueKey('health-enrollment')),
        pension = find.byKey(const ValueKey('pension-enrollment'));
    await t.ensureVisible(health);
    await t.pumpAndSettle();
    await t.tap(health);
    await t.pumpAndSettle();
    expect(t.widget<CheckboxListTile>(health).value, false);
    expect(t.widget<CheckboxListTile>(pension).value, true);
  });
  test(
    'national payload rejects missing amounts or an inferred manual mode',
    () {
      final payload = {
        'scheme': 'national_union',
        'payment_method': 'direct_payment',
        'insurance_month': '2026-10-01',
        'payroll_month': '2026-11-01',
        'employee_premiums': {
          'health_insurance': 20000,
          'nursing_insurance': 0,
          'child_support': 400,
        },
        'source': {
          'kind': 'notice',
          'reference': 'Notice',
          'calculation_version': 'notice-monthly-v1',
        },
      };
      expect(validNationalHealthValue86(payload), true);
      expect(
        validNationalHealthValue86({
          ...payload,
          'employee_premiums': {'health_insurance': 20000},
        }),
        false,
      );
      expect(
        validNationalHealthValue86({...payload, 'payment_method': null}),
        false,
      );
    },
  );
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/widgets/task_page.dart';
import 'package:sk_works/features/payroll/payroll_tax_conditions_page.dart';

void main() {
  final quote = <String, dynamic>{
    'scheme': 'national_union',
    'payment_method': 'payroll_deduction',
    'insurance_month': '2026-09-01',
    'payroll_month': '2026-10-01',
    'employee_premiums': {
      'health_insurance': 20000,
      'nursing_insurance': 3000,
      'child_support': 400,
    },
    'source': {
      'kind': 'notice',
      'reference': 'September notice',
      'calculation_version': 'notice-monthly-v1',
    },
  };
  Map<String, dynamic> base(Object? national) => {
    'insurance_mode': 'rates',
    'income_mode': 'fixed',
    'health': false,
    'pension': true,
    'employment': true,
    'nursing': false,
    'child_support': false,
    'birth_date': '1980-01-01',
    'health_base_yen': 0,
    'pension_base_yen': 220000,
    'dependents': 0,
    'non_taxable_yen': 0,
    'employment_excluded_yen': 0,
    'additional_social_deduction_yen': 0,
    'national_health': national,
  };
  Future<void> save(WidgetTester t) async {
    final button = find.widgetWithText(FilledButton, '確認して保存');
    await t.scrollUntilVisible(
      button,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await t.pumpAndSettle();
    expect(find.byType(TaskPage), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, '確認して保存').last);
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, 5000));
    await t.pumpAndSettle();
  }

  for (final incomeOnly in [false, true]) {
    testWidgets(
      'saved nonnull national quote roundtrips with income-only edit=$incomeOnly',
      (t) async {
        var saved = base(jsonDecode(jsonEncode(quote)));
        var version = 4;
        final writes = <Map<String, dynamic>>[];
        await t.pumpWidget(
          MaterialApp(
            home: PayrollTaxConditionsPage(
              companyId: 'c',
              workerId: 'w',
              month: DateTime(2026, 10),
              rpc: (name, params) async {
                if (name.startsWith('save_')) {
                  writes.add(
                    Map<String, dynamic>.from(params['p_value'] as Map),
                  );
                  final next = Map<String, dynamic>.from(
                    jsonDecode(jsonEncode(params['p_value'])) as Map,
                  );
                  // Match the existing backend's preservation contract, not a permissive echo.
                  if (!next.containsKey('national_health')) {
                    next['national_health'] = saved['national_health'];
                  }
                  saved = next;
                  version++;
                }
                return {
                  'company_id': 'c',
                  'worker_id': 'w',
                  'can_edit': true,
                  'national_health_contract_version': 1,
                  'items': [
                    {
                      'starts_on': '2026-10-01',
                      'version': version,
                      'value': saved,
                    },
                  ],
                };
              },
            ),
          ),
        );
        await t.pumpAndSettle();
        if (incomeOnly) {
          final details = find.text('所得税の詳細');
          await t.scrollUntilVisible(
            details,
            400,
            scrollable: find.byType(Scrollable).first,
          );
          await t.ensureVisible(details);
          await t.pumpAndSettle();
          await t.tap(details);
          await t.pumpAndSettle();
          final mode = find.byKey(const ValueKey('income-fixed'));
          await t.ensureVisible(mode);
          await t.pumpAndSettle();
          await t.tap(mode);
          await t.pumpAndSettle();
          await t.tap(find.text('自動計算・月額表甲欄').last);
          await t.pumpAndSettle();
        }
        await save(t);
        expect(writes.single['national_health'], quote);
        expect(writes.single['income_mode'], incomeOnly ? 'koh' : 'fixed');
        expect(saved['pension'], true);
        expect(saved['employment'], true);
        expect(find.text('保存しました。対象の未確定給与へ反映しました。'), findsOneWidget);
        expect(find.textContaining('保存結果を確認できません'), findsNothing);
      },
    );
  }
  testWidgets('known prior null roundtrip does not send a new clear command', (
    t,
  ) async {
    var saved = base(null);
    var version = 1;
    Map<String, dynamic>? sent;
    await t.pumpWidget(
      MaterialApp(
        home: PayrollTaxConditionsPage(
          companyId: 'c',
          workerId: 'w',
          month: DateTime(2026, 10),
          rpc: (name, params) async {
            if (name.startsWith('save_')) {
              sent = Map<String, dynamic>.from(params['p_value'] as Map);
              saved = Map<String, dynamic>.from(
                jsonDecode(jsonEncode(sent)) as Map,
              )..putIfAbsent('national_health', () => null);
              version++;
            }
            return {
              'company_id': 'c',
              'worker_id': 'w',
              'can_edit': true,
              'national_health_contract_version': 1,
              'items': [
                {'starts_on': '2026-10-01', 'version': version, 'value': saved},
              ],
            };
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    await save(t);
    expect(sent!.containsKey('national_health'), false);
    expect(sent!.containsKey('national_health_clear_confirmed'), false);
    expect(find.text('保存しました。対象の未確定給与へ反映しました。'), findsOneWidget);
  });
  testWidgets(
    'a changed nested quote in the receipt still fails strict equality',
    (t) async {
      var saved = base(jsonDecode(jsonEncode(quote)));
      var version = 1;
      await t.pumpWidget(
        MaterialApp(
          home: PayrollTaxConditionsPage(
            companyId: 'c',
            workerId: 'w',
            month: DateTime(2026, 10),
            rpc: (name, params) async {
              if (name.startsWith('save_')) {
                saved = Map<String, dynamic>.from(
                  jsonDecode(jsonEncode(params['p_value'])) as Map,
                );
                ((saved['national_health'] as Map)['employee_premiums']
                        as Map)['health_insurance'] =
                    20001;
                version++;
              }
              return {
                'company_id': 'c',
                'worker_id': 'w',
                'can_edit': true,
                'national_health_contract_version': 1,
                'items': [
                  {
                    'starts_on': '2026-10-01',
                    'version': version,
                    'value': saved,
                  },
                ],
              };
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      await save(t);
      expect(find.textContaining('保存結果を確認できません'), findsOneWidget);
      expect(find.text('保存しました。対象の未確定給与へ反映しました。'), findsNothing);
    },
  );
  testWidgets(
    'a saved direct-payment quote remains an unchanged reference in a later payroll month',
    (t) async {
      final direct = Map<String, dynamic>.from(
        jsonDecode(jsonEncode(quote)) as Map,
      )..['payment_method'] = 'direct_payment';
      var saved = base(direct);
      var version = 1;
      Map<String, dynamic>? sent;
      await t.pumpWidget(
        MaterialApp(
          home: PayrollTaxConditionsPage(
            companyId: 'c',
            workerId: 'w',
            month: DateTime(2026, 11),
            rpc: (name, params) async {
              if (name.startsWith('save_')) {
                sent = Map<String, dynamic>.from(params['p_value'] as Map);
                saved = Map<String, dynamic>.from(
                  jsonDecode(jsonEncode(sent)) as Map,
                );
                version++;
                expect(params['p_starts_on'], '2026-11-01');
              }
              return {
                'company_id': 'c',
                'worker_id': 'w',
                'can_edit': true,
                'national_health_contract_version': 1,
                'items': [
                  {
                    'starts_on': '2026-11-01',
                    'version': version,
                    'value': saved,
                  },
                ],
              };
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      await save(t);
      expect(sent!['national_health'], direct);
      expect((sent!['national_health'] as Map)['payroll_month'], '2026-10-01');
      expect(
        (sent!['national_health'] as Map)['insurance_month'],
        '2026-09-01',
      );
      expect(find.text('保存しました。対象の未確定給与へ反映しました。'), findsOneWidget);
    },
  );
}

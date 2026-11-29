import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/payroll_unit_item_editor.dart';
import 'package:sk_works/features/payroll/payroll_unit_conditions_repository.dart';
import 'package:sk_works/features/payroll/individual_allowance_rows.dart';

Map<String, dynamic> item({
  bool night = false,
  String unit = 'day',
  String section = 'earning',
}) => {
  'id': 'daily',
  'name': 'Daily allowance',
  'rate_yen': 1000,
  'section': section,
  'unit': unit,
  'include_in_night_daily_base': night,
};
Map<String, dynamic> conditions({
  bool capability = true,
  Map<String, dynamic>? row,
}) => {
  'version': 1,
  'month': '2026-10-01',
  'can_edit': true,
  'day_basis_contract_version': 1,
  if (capability) 'night_daily_basis_contract_version': 1,
  'items': [row ?? item()],
};
void main() {
  test(
    'night base flag defaults false and is independent of paid leave and overtime',
    () {
      final off = PayrollUnitConditions.fromJson(conditions());
      final on = PayrollUnitConditions.fromJson(
        conditions(row: item(night: true)),
      );
      expect(on.supportsNightDailyBasis, true);
      expect(off.items.single.includeInNightDailyBase, false);
      expect(on.items.single.includeInNightDailyBase, true);
      expect(on.items.single.includePaidLeave, false);
      expect(on.items.single.includeInOvertimeBase, false);
      expect(samePayrollUnitItems(off.items, on.items), false);
      expect(
        () => PayrollUnitConditions.fromJson(
          conditions(row: {...item(), 'include_in_night_daily_base': 'true'}),
        ),
        throwsStateError,
      );
      for (final row in [
        item(night: true, unit: 'month'),
        item(night: true, section: 'deduction'),
      ]) {
        expect(
          () => PayrollUnitConditions.fromJson(conditions(row: row)),
          throwsStateError,
        );
      }
    },
  );
  test(
    'night flag save echoes exact values; missing capability cannot silently clear or enable it',
    () async {
      final bodies = <Map<String, dynamic>>[];
      var response = conditions(row: item(night: true));
      final client = SupabaseClient(
        'https://night-daily.synthetic.invalid',
        'synthetic',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          bodies.add(Map<String, dynamic>.from(jsonDecode(r.body)));
          return http.Response(
            jsonEncode(response),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      addTearDown(() => client.dispose());
      final repo = PayrollUnitConditionsRepository.forTesting(
        client,
        () => 'actor',
      );
      final current = PayrollUnitConditions.fromJson(
        conditions(row: item(night: true)),
      );
      await repo.save('c', 'w', current, current.items);
      expect(
        (bodies.last['p_items'] as List).single['include_in_night_daily_base'],
        true,
      );
      expect(
        (bodies.last['p_items'] as List).single['include_in_overtime_base'],
        false,
      );
      response = conditions(row: item());
      await expectLater(
        repo.save('c', 'w', current, current.items),
        throwsStateError,
      );
      final old = PayrollUnitConditions.fromJson(conditions(capability: false));
      final count = bodies.length;
      await expectLater(
        repo.save('c', 'w', old, current.items),
        throwsStateError,
      );
      expect(bodies.length, count);
      response = conditions(capability: false);
      await repo.save('c', 'w', old, old.items);
      expect(
        (bodies.last['p_items'] as List).single.containsKey(
          'include_in_night_daily_base',
        ),
        false,
      );
    },
  );
  for (final capability in [false, true]) {
    testWidgets('phone night checkbox is gated independently: $capability', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      List<PayrollUnitItemDraft>? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PayrollUnitItemEditor(
              initialItems: const [
                PayrollUnitItemDraft(
                  id: 'daily',
                  name: 'Daily allowance',
                  rate: '1000',
                  unit: PayrollItemUnit.day,
                  section: PayrollItemSection.earning,
                ),
              ],
              section: PayrollItemSection.earning,
              unit: PayrollItemUnit.day,
              canEdit: true,
              enableDayBasis: true,
              enableNightDailyBasis: capability,
              showDailyReportOption: false,
              onRegister: (items) async {
                saved = items;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final night = find.byKey(const ValueKey('daily-night-daily-base'));
      expect(night, capability ? findsOneWidget : findsNothing);
      if (capability) {
        await tester.ensureVisible(night);
        await tester.pumpAndSettle();
        await tester.tap(night);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('登録'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('登録'));
        await tester.pumpAndSettle();
        expect(saved!.single.includeInNightDailyBase, true);
        expect(saved!.single.includeInOvertimeBase, false);
        expect(saved!.single.includePaidLeave, false);
        expect(saved!.single.rate, '1000');
      }
      expect(tester.takeException(), isNull);
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/payroll_company_common_card.dart';
import 'package:sk_works/features/payroll/payroll_unit_item_editor.dart';

void main() {
  for (final unit in PayrollItemUnit.values) {
    testWidgets('current price is read only for ${unit.name}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PayrollCompanyRegisteredNamesCard(
              unit: unit,
              items: [
                PayrollRegisteredAllowanceName(
                  key: 'current',
                  name: '現在手当',
                  section: PayrollItemSection.earning,
                  unit: unit,
                  displayUnit: '対象単位',
                  currentRateYen: 2300,
                ),
                PayrollRegisteredAllowanceName(
                  key: 'unknown',
                  name: '未確認手当',
                  section: PayrollItemSection.earning,
                  unit: unit,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('2300円／対象単位'), findsOneWidget);
      expect(find.text('単価未確認'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });
  }
  testWidgets(
    'company registration details stay folded beside employee rates',
    (tester) async {
      var opens = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PayrollCompanyRegisteredNamesCard(
              initiallyCollapsed: true,
              onOpenSettings: () async {
                opens++;
              },
              items: const [
                PayrollRegisteredAllowanceName(
                  key: 'current',
                  name: 'PC',
                  section: PayrollItemSection.earning,
                  unit: PayrollItemUnit.day,
                  displayUnit: '日',
                  currentRateYen: 2500,
                ),
                PayrollRegisteredAllowanceName(
                  key: 'unknown',
                  name: '未確認手当',
                  section: PayrollItemSection.earning,
                  unit: PayrollItemUnit.day,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('PC'), findsNothing);
      expect(find.text('2500円／日'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(opens, 0);
      await tester.tap(
        find.byKey(const ValueKey('company-registration-details90')),
      );
      await tester.pumpAndSettle();
      expect(find.text('PC'), findsOneWidget);
      expect(find.text('2500円／日'), findsOneWidget);
      expect(find.text('単価未確認'), findsOneWidget);
      expect(opens, 0);
      await tester.tap(
        find.byKey(const ValueKey('open-company-common-settings')),
      );
      await tester.pumpAndSettle();
      expect(opens, 1);
    },
  );
}

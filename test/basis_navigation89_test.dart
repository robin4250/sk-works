// Presentation-only routes and month arrays; no Auth or financial-engine proof.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_page88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_adoption_page88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_people_page88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/worker_basis_page88.dart';
import 'package:sk_works/features/payroll/payroll_unit_item_editor.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

import 'basis_hub88_test.dart' show Hub;
import 'basis_worker88_test.dart' as fixture;

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.scrollUntilVisible(f, 180, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'company card opens the same full settings page and back retains work month',
    (t) async {
      final g = Hub();
      await t.pumpWidget(
        MaterialApp(
          home: CompanyBasisPage88(
            gateway: g,
            initialMonth: DateTime(2026, 10),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(ExpansionTile), findsNothing);
      await tapKey(t, 'basis-company-settings-entry89');
      expect(find.byType(ExpansionTile), findsNWidgets(3));
      expect(find.text('2026-10'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.byType(ExpansionTile), findsNothing);
      await t.scrollUntilVisible(
        find.text('2026-10'),
        -180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('2026-10'), findsOneWidget);
      expect(g.calls, isEmpty);
    },
  );
  testWidgets(
    'migration card uses the permitted employee then opens the existing comparison directly',
    (t) async {
      final g = Hub();
      await t.pumpWidget(
        MaterialApp(
          home: CompanyBasisPage88(
            gateway: g,
            initialMonth: DateTime(2026, 10),
          ),
        ),
      );
      await t.pumpAndSettle();
      await tapKey(t, 'basis-migration-entry89');
      expect(find.byType(BasisPeoplePage88), findsOneWidget);
      await t.tap(find.text('検証社員'));
      await t.pumpAndSettle();
      expect(find.byType(BasisAdoptionPage88), findsOneWidget);
      expect(find.byType(WorkerBasisPage88), findsNothing);
      expect(find.text('比較する勤務月'), findsOneWidget);
      expect(find.text('2026年10月'), findsOneWidget);
      expect(g.comparedMonths, isNull);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('検証社員'), findsOneWidget);
      expect(g.workerGateway.saved, isNull);
    },
  );
  testWidgets(
    'read-only worker cannot open migration and stale scope does not open an editor',
    (t) async {
      final g = Hub()..workerGateway.data['can_edit'] = false;
      await t.pumpWidget(
        MaterialApp(
          home: BasisPeoplePage88(
            gateway: g,
            month: '2026-10-01',
            migration: true,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('検証社員'));
      await t.pumpAndSettle();
      expect(find.byType(BasisAdoptionPage88), findsNothing);
      expect(find.textContaining('この社員の対象項目を確認できません'), findsOneWidget);
      g.current = false;
      await t.tap(find.text('検証社員'));
      await t.pumpAndSettle();
      expect(find.byType(WorkerBasisPage88), findsNothing);
      expect(find.textContaining('状態が変わりました'), findsOneWidget);
    },
  );
  testWidgets(
    'month-only selection and named previous month produce sorted first-day dates across years',
    (t) async {
      final g = Hub();
      final items = fixture
          .workerParse88(g.workerGateway.data)
          .items
          .where((i) => i.section == PayrollItemSection.earning)
          .toList();
      await t.pumpWidget(
        MaterialApp(
          home: BasisAdoptionPage88(
            gateway: g,
            items: items,
            initialMonth: '2026-01-01',
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('2025年12月を追加'), findsOneWidget);
      await tapKey(t, 'basis-add-previous-month89');
      expect(find.text('2025年12月'), findsOneWidget);
      await tapKey(t, 'basis-add-month89');
      expect(find.byType(CalendarDatePicker), findsNothing);
      expect(
        t
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('basis-month-2026-1')),
            )
            .onPressed,
        isNull,
      );
      await t.tap(find.byKey(const ValueKey('basis-month-previous-year89')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('basis-month-2025-10')));
      await t.pumpAndSettle();
      expect(find.text('2025年10月'), findsOneWidget);
      await t.tap(find.text('表示中の元項目を全て選択'));
      await t.pumpAndSettle();
      final calc = find.text('変更前後を計算して確認');
      await t.ensureVisible(calc);
      await t.tap(calc);
      await t.pumpAndSettle();
      expect(g.comparedMonths, ['2025-10-01', '2025-12-01', '2026-01-01']);
    },
  );
  testWidgets(
    'three clear actions fit Japanese and English at 320px with enlarged text',
    (t) async {
      t.view.physicalSize = const Size(320, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(
        () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          'ja',
        ),
      );
      for (final lang in ['ja', 'en']) {
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(lang);
        await t.pumpWidget(
          MaterialApp(
            key: ValueKey(lang),
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(
                c,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: CompanyBasisPage88(
              gateway: Hub(),
              initialMonth: DateTime(2026, 10),
            ),
          ),
        );
        await t.pumpAndSettle();
        for (final k in [
          'basis-company-settings-entry89',
          'basis-personal-amounts-entry88',
          'basis-migration-entry89',
        ]) {
          await t.scrollUntilVisible(
            find.byKey(ValueKey(k)),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.byKey(ValueKey(k)), findsOneWidget);
          expect(t.takeException(), isNull);
        }
      }
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/payroll/payroll_insurance_basis_reference.dart';
import 'package:sk_works/features/payroll/payroll_insurance_basis_section.dart';

void main() {
  setUp(() => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en'));
  tearDown(() => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'));
  for (final source in ['manual', 'actual_available', 'actual_complete']) {
    testWidgets('insurance source $source translates without altering its reference or input', (tester) async {
      final reference = PayrollInsuranceBasisReference(
        from: '2026-07-01', to: '2026-09-01', averageMonthlyIncomeYen: 480000,
        source: source, observedMonths: source == 'manual' ? 0 : 2,
        historyFingerprint: source == 'manual' ? null : 'a' * 64,
      );
      PayrollInsuranceBasisReference? changed;
      await tester.pumpWidget(ValueListenableBuilder(
        valueListenable: SkoLanguageController.pack,
        builder: (_, pack, _) => MaterialApp(
          locale: Locale(pack.languageCode),
          supportedLocales: const [Locale('ja'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(body: Form(child: ListView(children: [
            PayrollInsuranceBasisSection(
              month: '2026-10-01', supported: false, enabled: true,
              initialReference: reference,
              readHistory: (_, _) async => throw StateError('No read expected'),
              onChanged: (value) => changed = value,
            ),
          ]))),
        ),
      ));
      await tester.pumpAndSettle();
      final average = find.byKey(const ValueKey('insurance-reference-average'));
      final english = switch (source) {
        'actual_available' => 'Actual-income average selected (2 months)',
        'actual_complete' => 'Period average selected (2 months)',
        _ => SkoLanguageController.tr('手動入力'),
      };
      expect(find.text(english), findsOneWidget);
      expect(tester.widget<TextFormField>(average).controller!.text, '480000');
      expect(changed, isNull);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
      await tester.pumpAndSettle();
      expect(find.text(switch (source) {
        'actual_available' => '実績平均候補を選択（2か月）',
        'actual_complete' => '期間平均候補を選択（2か月）',
        _ => '手動入力',
      }), findsOneWidget);
      expect(tester.widget<TextFormField>(average).controller!.text, '480000');
      expect(changed, isNull);
      expect(reference.source, source);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pumpAndSettle();
      expect(find.text(english), findsOneWidget);
      await tester.enterText(average, '490000');
      await tester.pump();
      expect(changed!.source, 'manual');
      expect(changed!.averageMonthlyIncomeYen, 490000);
      expect(changed!.from, '2026-07-01');
      expect(changed!.to, '2026-09-01');
      expect(tester.takeException(), isNull);
    });
  }
}

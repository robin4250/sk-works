import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/payroll_adjustment_page.dart';
import 'package:sk_works/features/payroll/payroll_adjustment_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

class _Repository implements PayrollAdjustmentRepository {
  _Repository(this.label);
  final String label;
  int loads = 0;
  @override
  Future<PayrollAdjustmentAccess> loadAccess() async {
    loads++;
    return PayrollAdjustmentAccess(
      pageLabel: label,
      canView: true,
      canManage: true,
      canRename: false,
    );
  }

  @override
  Future<List<PayrollAdjustmentWorker>> loadWorkers() async => const [];
  @override
  Future<List<PayrollAdjustmentTypeOption>> loadTypes() async => const [];
  @override
  Future<List<PayrollAdjustmentListItem>> loadAdjustments({
    String? workerId,
    DateTime? start,
    DateTime? end,
  }) async => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final original = SkoLanguageController.pack.value;
  tearDown(() => SkoLanguageController.pack.value = original);
  for (final saved in ['給与調整', '前借り\n(給与調整)', 'Custom payroll adjustments']) {
    testWidgets(
      'saved payroll title switches languages without reloading or changing data: $saved',
      (tester) async {
        final repository = _Repository(saved);
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
        await tester.pumpWidget(
          ValueListenableBuilder(
            valueListenable: SkoLanguageController.pack,
            builder: (_, language, _) => MaterialApp(
              locale: Locale(language.languageCode),
              supportedLocales: const [Locale('ja'), Locale('en')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: PayrollAdjustmentPage(repository: repository),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final title = find.descendant(
          of: find.byType(AppBar),
          matching: find.text(saved),
        );
        expect(title, findsOneWidget);
        expect(repository.loads, 1);
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(
              saved.startsWith('Custom') ? saved : 'Payroll adjustments',
            ),
          ),
          findsOneWidget,
        );
        expect(
          repository.loads,
          1,
          reason: 'Changing language must not repeat requests.',
        );
        expect(repository.label, saved);
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
        await tester.pumpAndSettle();
        expect(title, findsOneWidget);
        expect(repository.loads, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

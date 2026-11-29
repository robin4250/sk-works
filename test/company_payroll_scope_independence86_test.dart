import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/settings/company_payroll_rates_page.dart';
import 'features/settings/company_payroll_rates_page_test.dart' as fixtures;

class _CompanyScopedRepository86 extends fixtures.FakeRatesRepository {
  final byCompany = <String, Map<String, dynamic>>{
    'other-company': {
      'insurer': 'kyokai',
      'prefecture': '大阪府',
      'employment_business': 'construction',
    },
  };
  final writtenCompanies = <String>[];
  @override
  Future<void> saveScope({
    required String companyId,
    required int expectedVersion,
    required Map<String, dynamic> value,
  }) async {
    writtenCompanies.add(companyId);
    await super.saveScope(
      companyId: companyId,
      expectedVersion: expectedVersion,
      value: value,
    );
    byCompany[companyId] = Map<String, dynamic>.from(value);
  }
}

void main() {
  Future<void> pick(WidgetTester t, String key, String label) async {
    final field = find.byKey(ValueKey(key));
    await t.ensureVisible(field);
    await t.pumpAndSettle();
    await t.tap(field);
    await t.pumpAndSettle();
    final option = find.text(label);
    if (option.evaluate().isEmpty) {
      await t.scrollUntilVisible(
        option,
        200,
        scrollable: find.byType(Scrollable).last,
        maxScrolls: 50,
      );
    }
    await t.ensureVisible(option.last);
    await t.pumpAndSettle();
    await t.tap(option.last);
    await t.pumpAndSettle();
  }

  Future<void> edit(WidgetTester t) async {
    final button = find.text('会社の適用条件を編集');
    await fixtures.reveal(t, button);
    await t.tap(button);
    await t.pumpAndSettle();
  }

  for (final business in payrollScopeBusinesses.entries) {
    testWidgets(
      'unconfigured company selects ${business.key} without changing insurer, prefecture or another company',
      (t) async {
        final repository = _CompanyScopedRepository86();
        final originalOther = Map<String, dynamic>.from(
          repository.byCompany['other-company']!,
        );
        await fixtures.openPage(t, repository);
        expect(repository.data.companyScope, isNull);
        await edit(t);
        expect(find.text('健康保険の加入先と、雇用保険の事業区分は別の設定です。'), findsOneWidget);
        expect(
          t
              .widget<DropdownButtonFormField<String>>(
                find.byKey(const ValueKey('scope-insurer')),
              )
              .initialValue,
          'unconfigured',
        );
        for (var attempt = 0; attempt < 2; attempt++) {
          await pick(t, 'scope-insurer', '健康保険組合');
          await pick(t, 'scope-prefecture', '東京都');
          await pick(t, 'scope-business', business.value);
          expect(
            t
                .widget<DropdownButtonFormField<String>>(
                  find.byKey(const ValueKey('scope-insurer')),
                )
                .initialValue,
            'union',
          );
          expect(
            t
                .widget<DropdownButtonFormField<String>>(
                  find.byKey(const ValueKey('scope-prefecture')),
                )
                .initialValue,
            '東京都',
          );
          expect(repository.scopes, isEmpty);
          await t.tap(find.text('会社条件を確認'));
          await t.pumpAndSettle();
          if (attempt == 0) {
            await t.tap(find.text('キャンセル'));
            await t.pumpAndSettle();
            expect(repository.data.companyScope, isNull);
            expect(repository.writtenCompanies, isEmpty);
            expect(repository.byCompany['other-company'], originalOther);
            await edit(t);
          } else {
            await t.tap(find.text('確認して保存'));
            await t.pumpAndSettle();
          }
        }
        expect(repository.writtenCompanies, ['company']);
        expect(repository.byCompany['company'], {
          'insurer': 'union',
          'prefecture': '東京都',
          'employment_business': business.key,
        });
        expect(repository.byCompany['other-company'], originalOther);
        expect(repository.saved, isEmpty);
        expect(repository.applied, isEmpty);
      },
    );
  }
}

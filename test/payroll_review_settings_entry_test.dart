import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/payroll_review_page.dart';
import 'package:sk_works/features/home/company_payroll_rates_home_entry.dart';
import 'package:sk_works/features/payroll/payroll_review_repository.dart';

class _ReviewRepository implements PayrollReviewRepository {
  _ReviewRepository(this.role, {this.adminFlag = false});
  final String role;
  final bool adminFlag;
  @override
  Future<PayrollReviewWorkspace> loadWorkspace(DateTime month) async =>
      PayrollReviewWorkspace(
        role: role,
        companyName: 'Test',
        isAdmin: adminFlag,
        canConfirm: false,
        periodStart: month,
        items: const [],
        workers: const [
          PayrollReviewWorkerVisibility(
            workerId: 'worker',
            workerName: '社員A',
            visibleToManager: false,
          ),
        ],
      );
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected payroll write');
}

void main() {
  for (final role in ['owner', 'admin', 'manager', 'viewer']) {
    testWidgets(
      '$role only sees the employee visibility control when administrator',
      (t) async {
        final admin = role == 'owner' || role == 'admin';
        await t.pumpWidget(
          MaterialApp(
            home: PayrollReviewPage(
              repository: _ReviewRepository(role, adminFlag: true),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('給料一覧'), findsOneWidget);
        expect(
          find.text('サブ管理者に見せない従業員'),
          admin ? findsOneWidget : findsNothing,
        );
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'payroll list has equal-width entries and opens the existing tax page',
    (t) async {
      t.view.physicalSize = const Size(320, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var individual = 0;
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => PayrollReviewPage(
              onOpenSettings: () {
                individual++;
              },
              onOpenTaxRates: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CompanyPayrollRatesHomePage(),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final tax = find.byKey(const ValueKey('payroll-tax-rates-entry'));
      final settings = find.byKey(
        const ValueKey('payroll-individual-settings-entry'),
      );
      expect(t.getSize(tax), t.getSize(settings));
      expect(t.getTopLeft(tax).dy, t.getTopLeft(settings).dy);
      expect(t.getTopLeft(tax).dx, lessThan(t.getTopLeft(settings).dx));
      expect(find.text('個別給料設定'), findsOneWidget);
      await t.tap(settings);
      expect(individual, 1);
      await t.tap(tax);
      await t.pumpAndSettle();
      expect(find.byType(CompanyPayrollRatesHomePage), findsOneWidget);
      expect(find.text('再試行'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.byType(PayrollReviewPage), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'an unavailable permission keeps the corresponding entry disabled',
    (t) async {
      await t.pumpWidget(
        MaterialApp(home: PayrollReviewPage(onOpenSettings: () {})),
      );
      await t.pumpAndSettle();
      expect(
        t
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('payroll-tax-rates-entry')),
            )
            .onPressed,
        isNull,
      );
      expect(
        t
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('payroll-individual-settings-entry')),
            )
            .onPressed,
        isNotNull,
      );
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'standalone basic-pay hub entry is third, responsive, and absent without a valid caller scope',
    (t) async {
      t.view.physicalSize = const Size(320, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var opened = 0;
      await t.pumpWidget(
        MaterialApp(
          home: PayrollReviewPage(
            repository: _ReviewRepository('owner'),
            onOpenSettings: () {},
            onOpenCommonAllowances: () {},
            onOpenBasisEarnings: () => opened++,
          ),
        ),
      );
      await t.pumpAndSettle();
      final tax = find.byKey(const ValueKey('payroll-tax-rates-entry'));
      final common = find.byKey(
        const ValueKey('payroll-common-allowances-entry'),
      );
      final basis = find.byKey(const ValueKey('payroll-basis-earnings-entry'));
      final individual = find.byKey(
        const ValueKey('payroll-individual-settings-entry'),
      );
      expect(t.getTopLeft(tax).dy, t.getTopLeft(common).dy);
      expect(t.getTopLeft(basis).dy, t.getTopLeft(individual).dy);
      expect(t.getTopLeft(basis).dy, greaterThan(t.getTopLeft(common).dy));
      expect(t.getTopLeft(basis).dx, lessThan(t.getTopLeft(individual).dx));
      await t.tap(basis);
      expect(opened, 1);
      expect(t.takeException(), isNull);
      await t.pumpWidget(
        MaterialApp(
          home: PayrollReviewPage(
            repository: _ReviewRepository('owner'),
            onOpenSettings: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('payroll-basis-earnings-entry')),
        findsNothing,
      );
    },
  );
  test(
    'the tax route is nested under payroll and requires the tax card grant',
    () {
      final app = File('lib/app_v2.dart').readAsStringSync();
      expect(
        app,
        contains("onOpenTaxRates: _identity.can('can_view_company_tax_rates')"),
      );
      expect(
        app,
        contains("onOpenSettings: _canOpenIndividualPayrollSettings"),
      );
      expect(
        app,
        contains(
          "if (!_nestedActionKeys.contains('company_tax_rates')) return",
        ),
      );
      expect(app, isNot(contains("_MenuAction(key: 'company_tax_rates'")));
      expect(app, contains("page = const CompanyPayrollRatesHomePage()"));
    },
  );
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/home/initial_company_rates_card.dart';
import 'package:sk_works/features/settings/company_payroll_rates_repository.dart';
import 'package:sk_works/features/settings/initial_official_company_rates.dart';

class Access implements InitialCompanyRatesAccess {
  @override
  String? actor = 'owner';
  @override
  Object? session = Object();
  int reads = 0, initializations = 0;
  InitialOfficialRateResult initializeResult =
      InitialOfficialRateResult.initialized;
  bool editable = true, failRead = false, failWrite = false;
  int saved = 5;
  CompanyPayrollRateScope? scope = const CompanyPayrollRateScope(
    version: 1,
    value: {
      'insurer': 'kyokai',
      'prefecture': '東京都',
      'employment_business': 'construction',
    },
    updatedBy: 'owner',
    updatedAt: '',
  );
  Completer<CompanyPayrollRatesData>? delayed;
  @override
  Future<String?> company() async => 'company';
  CompanyPayrollRatesData get data => CompanyPayrollRatesData(
    canEdit: editable,
    companyScope: scope,
    items: [
      for (var i = 0; i < saved; i++)
        CompanyPayrollRateItem(
          id: 'saved-$i',
          version: 1,
          origin: 'manual',
          value: const {
            'source': {
              'applicability': {'confirmed': 'yes'},
            },
          },
        ),
    ],
    candidates: [],
    history: [],
  );
  @override
  Future<CompanyPayrollRatesData> read(String companyId) async {
    reads++;
    if (delayed != null) return delayed!.future;
    if (failRead) throw StateError('transient read');
    return data;
  }

  @override
  Future<InitialOfficialRateResult> initialize(
    String companyId,
    bool Function() isCurrent,
  ) async {
    expect(isCurrent(), true);
    initializations++;
    if (failWrite) throw StateError('unknown write response');
    return initializeResult;
  }
}

Widget page(Access access, InitialCompanyRatesAttempts attempts) => MaterialApp(
  home: Scaffold(
    body: InitialCompanyRatesCard(access: access, attempts: attempts),
  ),
);
Future<void> mount(
  WidgetTester tester,
  Access a,
  InitialCompanyRatesAttempts attempts,
) async {
  await tester.pumpWidget(page(a, attempts));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('latest scope replaces missing-setup guidance after remount', (
    tester,
  ) async {
    final a = Access()
      ..saved = 0
      ..scope = null
      ..initializeResult = InitialOfficialRateResult.requiresRateReview;
    final attempts = InitialCompanyRatesAttempts();
    await mount(tester, a, attempts);
    expect(find.text('会社の加入先・業種を選択してください'), findsOneWidget);
    expect(a.initializations, 0);
    a.scope = const CompanyPayrollRateScope(
      version: 1,
      value: {
        'insurer': 'kyokai',
        'prefecture': '東京都',
        'employment_business': 'general',
      },
      updatedBy: 'owner',
      updatedAt: '',
    );
    await tester.pumpWidget(const SizedBox());
    await mount(tester, a, attempts);
    expect(find.text('会社の加入先・業種を選択してください'), findsNothing);
    expect(find.text('会社に適用する料率を確認してください'), findsOneWidget);
    expect(a.initializations, 1);
    a.scope = const CompanyPayrollRateScope(
      version: 2,
      value: {
        'insurer': 'kyokai',
        'prefecture': '東京都',
        'employment_business': 'agriculture_forestry_fisheries_sake',
      },
      updatedBy: 'owner',
      updatedAt: '',
    );
    await tester.pumpWidget(const SizedBox());
    await mount(tester, a, attempts);
    expect(a.initializations, 2);
    expect(find.text('初期料率の保存結果を確認できません'), findsNothing);
  });
  testWidgets(
    'return from settings rereads selected scope without side-effect initialization',
    (tester) async {
      final a = Access()
        ..saved = 0
        ..scope = null;
      final attempts = InitialCompanyRatesAttempts();
      await mount(tester, a, attempts);
      await tester.tap(find.text('税率設定で加入先・業種を選ぶ'));
      await tester.pumpAndSettle();
      a.scope = const CompanyPayrollRateScope(
        version: 1,
        value: {
          'insurer': 'kyokai',
          'prefecture': '東京都',
          'employment_business': 'general',
        },
        updatedBy: 'owner',
        updatedAt: '',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(a.reads, 2);
      expect(a.initializations, 0);
      expect(attempts.contains('owner', 'company'), false);
      expect(find.text('会社の加入先・業種を選択してください'), findsNothing);
      expect(find.text('会社に適用する料率を確認してください'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'changed scope never releases an unknown financial-write attempt',
    (tester) async {
      final a = Access()
        ..saved = 0
        ..failWrite = true;
      final attempts = InitialCompanyRatesAttempts();
      await mount(tester, a, attempts);
      expect(a.initializations, 1);
      a.scope = const CompanyPayrollRateScope(
        version: 2,
        value: {
          'insurer': 'kyokai',
          'prefecture': '東京都',
          'employment_business': 'general',
        },
        updatedBy: 'owner',
        updatedAt: '',
      );
      await tester.pumpWidget(const SizedBox());
      await mount(tester, a, attempts);
      expect(a.initializations, 1);
      expect(find.text('初期料率の保存結果を確認できません'), findsOneWidget);
    },
  );

  testWidgets(
    'known official-fetch review waits across remount without false uncertainty or replay',
    (tester) async {
      final a = Access()
        ..saved = 0
        ..initializeResult = InitialOfficialRateResult.requiresRateReview;
      final attempts = InitialCompanyRatesAttempts();
      await mount(tester, a, attempts);
      expect(find.text('会社に適用する料率を確認してください'), findsOneWidget);
      expect(find.text('初期料率の保存結果を確認できません'), findsNothing);
      expect(a.initializations, 1);
      await tester.pumpWidget(const SizedBox());
      await mount(tester, a, attempts);
      expect(find.text('会社に適用する料率を確認してください'), findsOneWidget);
      expect(find.text('初期料率の保存結果を確認できません'), findsNothing);
      expect(a.initializations, 1);
      expect(a.reads, 2);
    },
  );

  testWidgets(
    'unconfigured new company shows setup entry without initialization or attempt claim',
    (tester) async {
      final a = Access()
        ..saved = 0
        ..scope = null;
      final attempts = InitialCompanyRatesAttempts();
      await mount(tester, a, attempts);
      expect(find.text('会社の加入先・業種を選択してください'), findsOneWidget);
      expect(find.text('税率設定で加入先・業種を選ぶ'), findsOneWidget);
      expect(a.reads, 1);
      expect(a.initializations, 0);
      expect(attempts.contains('owner', 'company'), false);
      expect(a.scope, isNull);
      await tester.pumpWidget(const SizedBox());
      await mount(tester, a, attempts);
      expect(a.reads, 2);
      expect(a.initializations, 0);
      expect(attempts.contains('owner', 'company'), false);
    },
  );
  testWidgets(
    'English unconfigured setup guidance is explicit and write-free',
    (tester) async {
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      final a = Access()
        ..saved = 0
        ..scope = null;
      await mount(tester, a, InitialCompanyRatesAttempts());
      expect(
        find.text('Choose your company insurer and business category'),
        findsOneWidget,
      );
      expect(
        find.text('Choose insurer and business in Tax rates'),
        findsOneWidget,
      );
      expect(a.initializations, 0);
    },
  );

  setUp(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );
  testWidgets('English read failure and readonly retry are translated', (
    tester,
  ) async {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    final a = Access()..failRead = true;
    await mount(tester, a, InitialCompanyRatesAttempts());
    expect(find.text('Could not read the initial rates'), findsOneWidget);
    expect(find.text('Check saved settings again'), findsOneWidget);
    expect(find.text('初期料率を読み取れませんでした'), findsNothing);
    a.failRead = false;
    await tester.tap(find.text('Check saved settings again'));
    await tester.pumpAndSettle();
    expect(a.initializations, 0);
    expect(a.saved, 5);
    expect(find.byType(Card), findsNothing);
  });
  testWidgets(
    'transient read failure can reread five existing values with no initialization',
    (tester) async {
      final a = Access()..failRead = true;
      final attempts = InitialCompanyRatesAttempts();
      await mount(tester, a, attempts);
      expect(find.text('初期料率を読み取れませんでした'), findsOneWidget);
      a.failRead = false;
      await tester.tap(find.text('保存済みの設定を再確認'));
      await tester.pumpAndSettle();
      expect(a.reads, 2);
      expect(a.initializations, 0);
      expect(a.saved, 5);
      expect(find.byType(Card), findsNothing);
    },
  );

  testWidgets('disposing a pending read does not poison the remounted card', (
    tester,
  ) async {
    final a = Access();
    final attempts = InitialCompanyRatesAttempts();
    final pending = Completer<CompanyPayrollRatesData>();
    a.delayed = pending;
    await tester.pumpWidget(page(a, attempts));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    a.delayed = null;
    await mount(tester, a, attempts);
    pending.complete(a.data);
    await tester.pumpAndSettle();
    expect(a.reads, 2);
    expect(a.initializations, 0);
    expect(a.saved, 5);
    expect(find.byType(Card), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'unknown initialization response is only reread and never replayed on retry or remount',
    (tester) async {
      final a = Access()
        ..saved = 0
        ..failWrite = true;
      final attempts = InitialCompanyRatesAttempts();
      await mount(tester, a, attempts);
      expect(find.text('初期料率の保存結果を確認できません'), findsOneWidget);
      await tester.tap(find.text('保存済みの設定を再確認'));
      await tester.pumpAndSettle();
      expect(a.initializations, 1);
      await tester.pumpWidget(const SizedBox());
      a.session = Object();
      await mount(tester, a, attempts);
      expect(a.initializations, 1);
      a.saved = 5;
      await tester.tap(find.text('保存済みの設定を再確認'));
      await tester.pumpAndSettle();
      expect(a.initializations, 1);
      expect(a.saved, 5);
      expect(find.byType(Card), findsNothing);
    },
  );

  testWidgets('session change after read cancels initialization', (
    tester,
  ) async {
    final a = Access()..saved = 0;
    final attempts = InitialCompanyRatesAttempts();
    final pending = Completer<CompanyPayrollRatesData>();
    a.delayed = pending;
    await tester.pumpWidget(page(a, attempts));
    await tester.pump();
    a.session = Object();
    pending.complete(a.data);
    await tester.pumpAndSettle();
    expect(a.initializations, 0);
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('unmount before an empty read finishes prevents writes', (
    tester,
  ) async {
    final a = Access()..saved = 0;
    final attempts = InitialCompanyRatesAttempts();
    final pending = Completer<CompanyPayrollRatesData>();
    a.delayed = pending;
    await tester.pumpWidget(page(a, attempts));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    pending.complete(a.data);
    await tester.pumpAndSettle();
    expect(a.initializations, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'signed out and nonediting access remain hidden without initialization',
    (tester) async {
      final a = Access()
        ..actor = null
        ..session = null;
      await mount(tester, a, InitialCompanyRatesAttempts());
      expect(a.reads, 0);
      expect(find.byType(Card), findsNothing);
      await tester.pumpWidget(const SizedBox());
      final viewer = Access()
        ..editable = false
        ..saved = 0;
      await mount(tester, viewer, InitialCompanyRatesAttempts());
      expect(viewer.initializations, 0);
      expect(find.byType(Card), findsNothing);
    },
  );

  testWidgets('two visible cards cannot start duplicate initialization', (
    tester,
  ) async {
    final a = Access()..saved = 0;
    final attempts = InitialCompanyRatesAttempts();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              InitialCompanyRatesCard(access: a, attempts: attempts),
              InitialCompanyRatesCard(access: a, attempts: attempts),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(a.initializations, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'empty rates with explicitly configured company scope initialize once, never repeat',
    (tester) async {
      final a = Access()..saved = 0;
      final attempts = InitialCompanyRatesAttempts();
      await mount(tester, a, attempts);
      expect(a.initializations, 1);
      expect(find.text('公式料率で初期設定しました'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await mount(tester, a, attempts);
      expect(a.initializations, 1);
    },
  );
}

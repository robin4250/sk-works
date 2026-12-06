import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/auth/admin_initial_setup_page.dart';
import 'package:sk_works/features/auth/admin_initial_setup_repository.dart';
import 'package:sk_works/features/auth/secure_onboarding_pages.dart';
import 'package:sk_works/features/auth/secure_onboarding_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

class _SetupRepository extends Fake implements AdminInitialSetupRepository {
  int loads = 0;
  final marked = <String>[];
  @override
  Future<AdminInitialSetupState> loadState() async {
    loads++;
    return const AdminInitialSetupState(
      required: true,
      completed: false,
      personalProfileCompleted: true,
      companyProfileCompleted: true,
      companyDocumentsReviewed: false,
      qualificationSettingsReviewed: false,
      employeeRegistrationReviewed: false,
      initialRegistrationReviewed: false,
    );
  }

  @override
  Future<void> markStep(String step) async => marked.add(step);
}

class _PasswordRepository extends Fake implements SecureOnboardingRepository {
  int saves = 0;
  String? saved;
  @override
  User? get currentUser => null;
  @override
  Future<void> setSecondaryPassword(
    String password, {
    String? accessToken,
  }) async {
    saves++;
    saved = password;
  }
}

Widget host(Widget child) => ValueListenableBuilder(
  valueListenable: SkoLanguageController.pack,
  builder: (_, pack, _) => MaterialApp(
    locale: Locale(pack.languageCode),
    supportedLocales: const [Locale('ja'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, nested) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: const TextScaler.linear(1.3)),
      child: nested!,
    ),
    home: child,
  ),
);

final japanese = RegExp(r'[ぁ-んァ-ヶ一-龠]');
void expectTranslated(String source) {
  final result = SkoLanguageController.tr(source);
  expect(
    japanese.hasMatch(result),
    isFalse,
    reason: 'Missing English UI: $source',
  );
  expect(find.text(result), findsOneWidget);
}

Future<void> language(WidgetTester tester, String code) async {
  final control = find.byKey(ValueKey('sko-language-$code'));
  expect(control.hitTestable(), findsOneWidget);
  await tester.tap(control);
  await tester.pumpAndSettle();
  expect(SkoLanguageController.languageCode, code);
  expect(tester.takeException(), isNull);
}

void surface(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 950);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );

  testWidgets(
    'all six administrator steps translate without reloading or changing completed state',
    (tester) async {
      surface(tester);
      final repository = _SetupRepository();
      var completed = 0, signedOut = 0;
      final page = AdminInitialSetupWizardPage(
        repositoryForTesting: repository,
        onCompleted: () => completed++,
        onSignOut: () async => signedOut++,
      );
      await tester.pumpWidget(host(page));
      await tester.pumpAndSettle();
      final state = tester.state(find.byType(AdminInitialSetupWizardPage));
      await language(tester, 'en');
      final titles = ['個人情報登録', '会社情報登録', '提出書類登録', '資格設定', '従業員登録', '初回登録'];
      final bodies = [
        '管理者本人の氏名・電話番号などを登録します。',
        '会社名・住所・連絡先などの会社基本情報を登録します。',
        '会社として提出・保管する書類を確認・登録します。',
        '会社で使う資格種類・資格情報を確認し、必要な資格を設定します。',
        '従業員の名前と携帯電話番号を先に登録します。',
        '登録済み従業員へ、端末に合った案内と本人専用の初回ログイン情報を送ります。',
      ];
      for (var i = 0; i < titles.length; i++) {
        final label = '${i + 1}. ${SkoLanguageController.tr(titles[i])}';
        expect(japanese.hasMatch(label), isFalse);
        await tester.scrollUntilVisible(find.text(label), 180);
        await tester.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
        expectTranslated(bodies[i]);
        final tile = tester.widget<ListTile>(
          find.ancestor(of: find.text(label), matching: find.byType(ListTile)),
        );
        if (i < 2) {
          expect((tile.trailing as Icon).icon, Icons.check_circle_outline);
        } else {
          final button = tile.trailing! as FilledButton;
          expect(button.onPressed, isNotNull);
        }
      }
      expectTranslated('送信へ');
      await language(tester, 'ja');
      expect(find.text('6. 初回登録'), findsOneWidget);
      expect(find.text('送信へ'), findsOneWidget);
      await language(tester, 'en');
      expect(
        tester.state(find.byType(AdminInitialSetupWizardPage)),
        same(state),
      );
      expect(repository.loads, 1);
      expect(repository.marked, isEmpty);
      expect(completed, 0);
      expect(signedOut, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'company information section headings translate while entered person and company names remain unchanged',
    (tester) async {
      surface(tester);
      var completed = 0, deferred = 0, signedOut = 0;
      final page = CompanyProfileSetupPage(
        onCompleted: () => completed++,
        onDeferred: () => deferred++,
        onSignOut: () async => signedOut++,
      );
      await tester.pumpWidget(host(page));
      await tester.pumpAndSettle();
      final state = tester.state(find.byType(CompanyProfileSetupPage));
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '検証本人');
      await tester.enterText(fields.at(1), '株式会社検証会社');
      final person = tester.widget<TextField>(fields.at(0)).controller!;
      final company = tester.widget<TextField>(fields.at(1)).controller!;
      for (final code in ['en', 'ja', 'en']) {
        await language(tester, code);
        if (code == 'en') {
          const headings = ['本人情報', '会社情報（請求書に記載）', '振込先金融機関（請求書に記載）'];
          for (var i = 0; i < headings.length; i++) {
            await tester.scrollUntilVisible(
              find.text(SkoLanguageController.tr(headings[i])),
              i == 0 ? -300 : 300,
              scrollable: find
                  .byWidgetPredicate(
                    (widget) =>
                        widget is Scrollable &&
                        widget.axisDirection == AxisDirection.down,
                  )
                  .first,
            );
            await tester.pumpAndSettle();
            expectTranslated(headings[i]);
            if (i == 2) {
              final accountType = tester
                  .widget<DropdownButtonFormField<String>>(
                    find.byType(DropdownButtonFormField<String>),
                  );
              expect(accountType.initialValue, '普通');
            }
          }
        }
        await tester.scrollUntilVisible(
          find.text(SkoLanguageController.tr('本人情報')),
          -300,
          scrollable: find
              .byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(tester.state(find.byType(CompanyProfileSetupPage)), same(state));
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is TextField && identical(widget.controller, person),
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is TextField && identical(widget.controller, company),
          ),
          findsOneWidget,
        );
        expect(person.text, '検証本人');
        expect(company.text, '株式会社検証会社');
      }
      expect(completed + deferred + signedOut, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'second-password setup retains input and completed guidance translates all four login methods',
    (tester) async {
      surface(tester);
      const channel = MethodChannel('plugins.flutter.io/local_auth');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async =>
            call.method == 'getAvailableBiometrics' ? <String>[] : false,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final repository = _PasswordRepository();
      var continued = 0, deferred = 0, signedOut = 0;
      final page = SecondaryPasswordSetupPage(
        repositoryForTesting: repository,
        onContinue: () => continued++,
        onDeferred: () => deferred++,
        onSignOut: () async => signedOut++,
      );
      await tester.pumpWidget(host(page));
      await tester.pumpAndSettle();
      final state = tester.state(find.byType(SecondaryPasswordSetupPage));
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Synthetic!Setup47');
      await tester.enterText(fields.at(1), 'Synthetic!Setup47');
      final first = tester.widget<TextField>(fields.at(0)).controller!;
      final second = tester.widget<TextField>(fields.at(1)).controller!;
      for (final code in ['en', 'ja', 'en']) {
        await language(tester, code);
        expect(
          tester.state(find.byType(SecondaryPasswordSetupPage)),
          same(state),
        );
        expect(first.text, 'Synthetic!Setup47');
        expect(second.text, 'Synthetic!Setup47');
        expect(repository.saves, 0);
      }
      final register = find.widgetWithText(
        FilledButton,
        SkoLanguageController.tr('第2パスワードを登録'),
      );
      await tester.ensureVisible(register);
      await tester.tap(register);
      await tester.pumpAndSettle();
      expect(repository.saves, 1);
      expect(repository.saved, 'Synthetic!Setup47');
      for (final text in [
        '通常ログイン',
        '重要情報',
        '登録済みのGoogle・Apple、または確認済みの電話番号・メールと本パスワードを使います。',
        '第2パスワード。対応端末ではFace ID / Touch IDも利用できます。',
      ]) {
        expectTranslated(text);
      }
      await language(tester, 'ja');
      expect(find.text('通常ログイン'), findsOneWidget);
      await language(tester, 'en');
      expect(repository.saves, 1);
      final proceed = find.widgetWithText(
        FilledButton,
        SkoLanguageController.tr('ユーザー・会社情報登録へ'),
      );
      await tester.ensureVisible(proceed);
      await tester.tap(proceed);
      expect(continued, 1);
      expect(deferred + signedOut, 0);
      expect(tester.takeException(), isNull);
    },
  );
}

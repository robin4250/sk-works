import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/auth/secure_onboarding_repository.dart';
import 'package:sk_works/features/auth/auth_error_message.dart';
import 'package:sk_works/features/auth/employee_onboarding_pages.dart';
import 'package:sk_works/features/auth/secure_onboarding_pages.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/international/language_switcher.dart';

class _Host extends StatelessWidget {
  const _Host(this.home, {this.textScale = 1});
  final Widget home;
  final double textScale;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: SkoLanguageController.pack,
    builder: (_, pack, _) => MaterialApp(
      locale: Locale(pack.languageCode),
      supportedLocales: const [Locale('ja'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: home,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
}

class _RejectedSignIn implements SecureOnboardingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError(
    'Unexpected repository operation: ${invocation.memberName}',
  );
  int attempts = 0;
  String? phoneUsed;
  String? passwordUsed;
  @override
  Future<void> signInWithPhone({
    required String phone,
    required String password,
    String? captchaToken,
    String? employeeInviteId,
  }) async {
    attempts++;
    phoneUsed = phone;
    passwordUsed = password;
    throw const AuthException('Invalid login credentials');
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  tearDown(() {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });

  void surface(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> select(WidgetTester tester, String code) async {
    // A recipient who cannot read Japanese can still locate English by name.
    expect(
      find.byKey(const ValueKey('sko-language-ja')).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('sko-language-en')).hitTestable(),
      findsOneWidget,
    );
    expect(find.text('日本語'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('sko-language-$code')));
    await tester.pumpAndSettle();
    expect(SkoLanguageController.languageCode, code);
    expect(
      (await SharedPreferences.getInstance()).getString('sko_language_code'),
      code,
    );
    expect(tester.takeException(), isNull);
  }

  testWidgets('both language buttons are readable and operable at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const _Host(Scaffold(body: SkoLanguageSwitcher())));
    await select(tester, 'en');
    await select(tester, 'ja');
  });

  testWidgets(
    'employee sign-in keeps phone password controllers and route across switches',
    (tester) async {
      surface(tester);
      var authenticated = 0;
      await tester.pumpWidget(
        _Host(
          SecureAuthPage(
            onAuthenticated: () => authenticated++,
            employeeInvitationOnly: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final page = find.byType(SecureAuthPage);
      final state = tester.state(page);
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.at(0), '09012345678');
      await tester.enterText(fields.at(1), 'Synthetic!Temporary42');
      final phone = tester.widget<TextField>(fields.at(0)).controller!;
      final password = tester.widget<TextField>(fields.at(1)).controller!;
      final route = ModalRoute.of(tester.element(fields.at(0)));

      for (final code in ['en', 'ja']) {
        await select(tester, code);
        expect(
          tester.widget<TextField>(fields.at(1)).decoration?.labelText,
          code == 'en' ? 'First sign-in password' : '初回ログインパスワード',
        );
        expect(tester.state(page), same(state));
        expect(tester.widget<TextField>(fields.at(0)).controller, same(phone));
        expect(
          tester.widget<TextField>(fields.at(1)).controller,
          same(password),
        );
        expect(phone.text, '09012345678');
        expect(password.text, 'Synthetic!Temporary42');
        expect(ModalRoute.of(tester.element(fields.at(0))), same(route));
        expect(
          Localizations.localeOf(tester.element(fields.at(0))).languageCode,
          code,
        );
        expect(authenticated, 0);
      }
    },
  );

  testWidgets(
    'company invitation token survives language changes while registration is being entered',
    (tester) async {
      surface(tester);
      const token = 'abcdef0123456789abcdef0123456789abcdef0123456789';
      var authenticated = 0;
      await tester.pumpWidget(
        _Host(
          SecureAuthPage(
            onAuthenticated: () => authenticated++,
            companyInvitationCode: token,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final page = find.byType(SecureAuthPage);
      final state = tester.state(page);
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, '09087654321');
      final phone = tester.widget<TextField>(fields.first).controller!;
      await select(tester, 'en');
      expect(tester.state(page), same(state));
      expect(tester.widget<SecureAuthPage>(page).companyInvitationCode, token);
      expect(tester.widget<TextField>(fields.first).controller, same(phone));
      expect(phone.text, '09087654321');
      expect(authenticated, 0);
    },
  );

  testWidgets(
    'new sign-in password and confirmation survive English and Japanese',
    (tester) async {
      surface(tester);
      var completed = 0;
      await tester.pumpWidget(
        _Host(
          EmployeePrimaryPasswordPage(
            name: '検証 太郎',
            companyName: '株式会社検証',
            onCompleted: () => completed++,
            onSignOut: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final page = find.byType(EmployeePrimaryPasswordPage);
      final state = tester.state(page);
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.at(0), 'Synthetic!NewPassword42');
      await tester.enterText(fields.at(1), 'Synthetic!NewPassword42');
      final controllers = [
        for (final field in tester.widgetList<TextField>(fields))
          field.controller!,
      ];
      for (final code in ['en', 'ja']) {
        await select(tester, code);
        expect(tester.state(page), same(state));
        final current = tester.widgetList<TextField>(fields).toList();
        for (var i = 0; i < controllers.length; i++) {
          expect(current[i].controller, same(controllers[i]));
          expect(controllers[i].text, 'Synthetic!NewPassword42');
        }
        expect(find.textContaining('検証 太郎'), findsWidgets);
        expect(find.textContaining('株式会社検証'), findsWidgets);
        expect(completed, 0);
      }
    },
  );

  testWidgets(
    'profile input and claimed employee invite survive switches without submitting',
    (tester) async {
      surface(tester);
      const token = '10000000-0000-4000-8000-000000000042';
      var submitted = 0;
      await tester.pumpWidget(
        _Host(
          EmployeeProfileOnboardingPage(
            name: '検証 太郎',
            companyName: '株式会社検証',
            claimedInviteId: token,
            onSubmitted: () => submitted++,
            onSignOut: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final page = find.byType(EmployeeProfileOnboardingPage);
      final state = tester.state(page);
      final fields = find.byType(TextField);
      expect(fields.evaluate().length, greaterThanOrEqualTo(2));
      await tester.enterText(fields.at(0), '東京都 検証住所 1-2-3');
      await tester.enterText(fields.at(1), '検証家族情報');
      final address = tester.widget<TextField>(fields.at(0)).controller!;
      final family = tester.widget<TextField>(fields.at(1)).controller!;
      for (final code in ['en', 'ja']) {
        await select(tester, code);
        expect(tester.state(page), same(state));
        expect(
          tester.widget<EmployeeProfileOnboardingPage>(page).claimedInviteId,
          token,
        );
        expect(
          tester.widget<TextField>(fields.at(0)).controller,
          same(address),
        );
        expect(tester.widget<TextField>(fields.at(1)).controller, same(family));
        expect(address.text, '東京都 検証住所 1-2-3');
        expect(family.text, '検証家族情報');
        expect(find.textContaining('株式会社検証'), findsWidgets);
        expect(submitted, 0);
      }
    },
  );
  testWidgets(
    'a sign-in error changes language without retrying or clearing credentials',
    (tester) async {
      surface(tester);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      final repository = _RejectedSignIn();
      var authenticated = 0;
      await tester.pumpWidget(
        _Host(
          SecureAuthPage(
            repository: repository,
            employeeInvitationOnly: true,
            onAuthenticated: () => authenticated++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '09012345678');
      await tester.enterText(fields.at(1), 'Synthetic!Wrong42');
      final password = tester.widget<TextField>(fields.at(1)).controller!;
      final login = find.byWidgetPredicate(
        (widget) => widget is FilledButton && widget.onPressed != null,
      );
      expect(login, findsOneWidget);
      await tester.ensureVisible(login);
      await tester.tap(login);
      await tester.pumpAndSettle();
      final source = friendlyAuthErrorSource('Invalid login credentials');
      expect(find.text(SkoLanguageController.tr(source)), findsOneWidget);
      expect(repository.attempts, 1);
      await select(tester, 'ja');
      expect(find.text(source), findsOneWidget);
      expect(password.text, 'Synthetic!Wrong42');
      expect(repository.phoneUsed, '09012345678');
      expect(repository.passwordUsed, 'Synthetic!Wrong42');
      expect(repository.attempts, 1);
      expect(authenticated, 0);
    },
  );

  for (final entry in <(String, Widget Function())>[
    (
      'sign-in',
      () => SecureAuthPage(
        employeeInvitationOnly: true,
        onAuthenticated: () => fail('Language selection must not authenticate'),
      ),
    ),
    (
      'initial password',
      () => EmployeePrimaryPasswordPage(
        name: '検証 太郎',
        companyName: '株式会社検証',
        onCompleted: () => fail('Language selection must not save'),
        onSignOut: () async => fail('Language selection must not sign out'),
      ),
    ),
    (
      'profile',
      () => EmployeeProfileOnboardingPage(
        name: '検証 太郎',
        companyName: '株式会社検証',
        claimedInviteId: '10000000-0000-4000-8000-000000000042',
        onSubmitted: () => fail('Language selection must not submit'),
        onSignOut: () async => fail('Language selection must not sign out'),
      ),
    ),
  ]) {
    testWidgets(
      '${entry.$1} keeps both language choices visible at 360px and 130% text',
      (tester) async {
        tester.view.physicalSize = const Size(360, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(_Host(entry.$2(), textScale: 1.3));
        await tester.pumpAndSettle();
        final field = find.byType(TextField).first;
        await tester.enterText(field, 'SYNTHETIC retained input 42');
        final controller = tester.widget<TextField>(field).controller!;
        final state = tester.state(find.byType(TextField).first);
        await select(tester, 'en');
        expect(tester.widget<TextField>(field).controller, same(controller));
        expect(tester.state(field), same(state));
        expect(controller.text, 'SYNTHETIC retained input 42');
        await select(tester, 'ja');
        expect(controller.text, 'SYNTHETIC retained input 42');
      },
    );
  }
}

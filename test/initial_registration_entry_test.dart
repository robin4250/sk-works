import 'package:sk_works/features/auth/invited_first_access_page131.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/auth/secure_onboarding_pages.dart';
import 'package:sk_works/features/auth/secure_onboarding_repository.dart';
import 'package:sk_works/features/auth/existing_google_login.dart';
import 'package:sk_works/features/auth/invitation_flow_header.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/international/language_switcher.dart';

class _Repository extends Fake implements SecureOnboardingRepository {
  final registrations = <Map<String, String>>[];
  final phoneSignIns = <Map<String, String?>>[];
  final preparations = <Map<String, String>>[];
  @override
  Future<void> prepareInvitationRegistration131({
    required String phone,
    required String password,
    required String code,
  }) async {
    preparations.add({'phone': phone, 'password': password, 'code': code});
  }

  @override
  Future<void> registerApprovedPhone({
    required String phone,
    required String password,
    required String approvalCode,
  }) async {
    registrations.add({
      'phone': phone,
      'password': password,
      'approvalCode': approvalCode,
    });
  }

  @override
  Future<void> signInWithPhone({
    required String phone,
    required String password,
    String? captchaToken,
    String? employeeInviteId,
  }) async {
    phoneSignIns.add({
      'phone': phone,
      'password': password,
      'inviteId': employeeInviteId,
    });
  }
}

class _Google extends Fake implements ExistingGoogleLogin {}

Widget host(Widget child, {bool header = false, double scale = 1.3}) =>
    ValueListenableBuilder(
      valueListenable: SkoLanguageController.pack,
      builder: (_, pack, _) => MaterialApp(
        locale: Locale(pack.languageCode),
        supportedLocales: const [Locale('ja'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: page!,
        ),
        home: header
            ? SkoInvitationFlowScope(
                invitationSender: '株式会社招待元',
                invitationKind: 'SKO利用開始',
                child: Column(
                  children: [
                    const SkoInvitationFlowHeader(
                      invitationSender: '株式会社招待元',
                      invitationKind: 'SKO利用開始',
                    ),
                    Expanded(child: SkoLanguageControlScope(child: child)),
                  ],
                ),
              )
            : child,
      ),
    );
Future<void> language(WidgetTester tester, String code) async {
  final button = find.byKey(ValueKey('sko-language-$code'));
  expect(button.hitTestable(), findsOneWidget);
  await tester.tap(button);
  await tester.pumpAndSettle();
  expect(SkoLanguageController.languageCode, code);
  expect(tester.takeException(), isNull);
}

void surface(WidgetTester tester, [double width = 360]) {
  tester.view.physicalSize = Size(width, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void noNormalMethods() {
  for (final method in ['google', 'apple', 'phone', 'email']) {
    expect(find.byKey(ValueKey('login-method-$method')), findsNothing);
  }
}

void headerRetained(WidgetTester tester) {
  final heading = find.byKey(const ValueKey('invitation-context-heading'));
  expect(heading, findsOneWidget);
  expect(tester.widget<Text>(heading).data, contains('株式会社招待元'));
}

Future<void> openChoice(WidgetTester tester) async {
  final entry = find.byKey(const ValueKey('initial-registration-entry'));
  await tester.ensureVisible(entry);
  await tester.tap(entry);
  await tester.pumpAndSettle();
  expect(find.byType(InitialRegistrationChoicePage), findsOneWidget);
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
    'normal sign-in folds other methods and preserves controllers/header when initial access returns',
    (tester) async {
      surface(tester);
      final repository = _Repository();
      var done = 0;
      final normal = SecureAuthPage(
        repository: repository,
        googleLogin: _Google(),
        onAuthenticated: () => done++,
      );
      await tester.pumpWidget(host(normal, header: true));
      await tester.pumpAndSettle();
      noNormalMethods();
      await tester.tap(find.byKey(const ValueKey('other-login-methods131')));
      await tester.pumpAndSettle();
      for (final method in ['google', 'apple', 'phone', 'email']) {
        expect(find.byKey(ValueKey('login-method-$method')), findsOneWidget);
      }
      for (final text in ['③ 初回パスワードを貼り付け', '従業員登録QRでログイン', '管理者として初めて登録する']) {
        expect(find.text(text), findsNothing);
      }
      expect(
        find.byKey(const ValueKey('registration-approval-code')),
        findsNothing,
      );
      final state = tester.state(find.byType(SecureAuthPage));
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '09098765432');
      await tester.enterText(fields.at(1), 'Existing!48');
      final phone = tester.widget<TextField>(fields.at(0)).controller!,
          password = tester.widget<TextField>(fields.at(1)).controller!;
      await openChoice(tester);
      noNormalMethods();
      headerRetained(tester);
      expect(find.byType(InvitedFirstAccessPage131), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(3));
      await language(tester, 'en');
      headerRetained(tester);
      expect(find.text('Go to first-time setup'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      headerRetained(tester);
      expect(tester.state(find.byType(SecureAuthPage)), same(state));
      expect(tester.widget<TextField>(fields.at(0)).controller, same(phone));
      expect(tester.widget<TextField>(fields.at(1)).controller, same(password));
      expect(phone.text, '09098765432');
      expect(password.text, 'Existing!48');
      expect(repository.phoneSignIns, isEmpty);
      expect(repository.registrations, isEmpty);
      expect(done, 0);
    },
  );
  testWidgets(
    'administrator dedicated form retains approval registration contract and returns success once',
    (tester) async {
      surface(tester);
      final repository = _Repository();
      var done = 0;
      await tester.pumpWidget(
        host(
          SecureAuthPage(repository: repository, onAuthenticated: () => done++),
          header: true,
        ),
      );
      await tester.pumpAndSettle();
      await openChoice(tester);
      noNormalMethods();
      headerRetained(tester);
      final form = find.byType(InvitedFirstAccessPage131);
      final state = tester.state(form);
      final callback = tester
          .widget<InvitedFirstAccessPage131>(form)
          .onAuthenticated;
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(3));
      await tester.enterText(
        find.byKey(const ValueKey('first-access-code')),
        'a' * 48,
      );
      await tester.enterText(
        find.byKey(const ValueKey('first-access-phone')),
        '09012345678',
      );
      await tester.enterText(
        find.byKey(const ValueKey('first-access-password')),
        'New!Admin48',
      );
      await language(tester, 'en');
      expect(tester.state(form), same(state));
      expect(find.text('09012345678'), findsOneWidget);
      expect(find.text('New!Admin48'), findsOneWidget);
      await language(tester, 'ja');
      final submit = find.byKey(const ValueKey('first-access-submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.preparations, [
        {'phone': '09012345678', 'password': 'New!Admin48', 'code': 'a' * 48},
      ]);
      expect(repository.phoneSignIns, isEmpty);
      expect(repository.registrations, isEmpty);
      expect(done, 1);
      expect(find.byType(InitialRegistrationChoicePage), findsNothing);
      expect(
        find.byKey(const ValueKey('initial-registration-entry')),
        findsOneWidget,
      );
      callback();
      expect(done, 1);
      expect(tester.takeException(), isNull);
    },
  );
  for (final code in ['ja', 'en']) {
    testWidgets(
      'employee direct login has two inputs and one action in $code',
      (tester) async {
        surface(tester, 320);
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(code);
        final repository = _Repository();
        var done = 0;
        await tester.pumpWidget(
          host(
            SecureAuthPage(
              entry: SecureAuthEntry.employeeRegistration,
              repository: repository,
              onAuthenticated: () => done++,
            ),
            header: true,
            scale: 1.6,
          ),
        );
        await tester.pumpAndSettle();
        headerRetained(tester);
        noNormalMethods();
        final form = find.byKey(const ValueKey('employee-direct-login'));
        expect(
          find.descendant(of: form, matching: find.byType(TextField)),
          findsNWidgets(2),
        );
        expect(
          find.descendant(
            of: form,
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
          findsOneWidget,
        );
        expect(find.byType(InitialRegistrationChoicePage), findsNothing);
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), '09012345678');
        await tester.enterText(fields.at(1), 'SKO-B-TESTONLY55');
        expect(repository.phoneSignIns, isEmpty);
        final login = find.byKey(
          const ValueKey('employee-direct-login-submit'),
        );
        await tester.ensureVisible(login);
        await tester.tap(login);
        await tester.pumpAndSettle();
        expect(repository.phoneSignIns, [
          {
            'phone': '09012345678',
            'password': 'SKO-B-TESTONLY55',
            'inviteId': null,
          },
        ]);
        expect(repository.registrations, isEmpty);
        expect(done, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final kind in ['employee', 'administrator']) {
    testWidgets(
      'direct $kind invitation bypasses generic initial choice and cannot expose unrelated login methods',
      (tester) async {
        surface(tester);
        const code = 'abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef';
        await tester.pumpWidget(
          host(
            SecureAuthPage(
              repository: _Repository(),
              employeeInvitationOnly: kind == 'employee',
              companyInvitationCode: kind == 'administrator' ? code : null,
              onAuthenticated: () => fail('No submission'),
            ),
            header: true,
          ),
        );
        await tester.pumpAndSettle();
        noNormalMethods();
        headerRetained(tester);
        expect(find.byType(InitialRegistrationChoicePage), findsNothing);
        expect(
          find.byKey(const ValueKey('initial-registration-entry')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('initial-choice-administrator')),
          findsNothing,
        );
        await language(tester, 'en');
        headerRetained(tester);
        expect(
          tester
              .widget<SecureAuthPage>(find.byType(SecureAuthPage))
              .companyInvitationCode,
          kind == 'administrator' ? code : null,
        );
      },
    );
  }
  for (final size in [(320.0, 1.6), (360.0, 1.3)]) {
    testWidgets(
      'initial access fields remain readable at ${size.$1}px and ${size.$2} text',
      (tester) async {
        surface(tester, size.$1);
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
        await tester.pumpWidget(
          host(
            InitialRegistrationChoicePage(
              onAuthenticated: () => fail('No submission'),
            ),
            scale: size.$2,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('first-access-code')).hitTestable(),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('first-access-phone')).hitTestable(),
          findsOneWidget,
        );
        await language(tester, 'ja');
        await language(tester, 'en');
        expect(tester.takeException(), isNull);
      },
    );
  }
}

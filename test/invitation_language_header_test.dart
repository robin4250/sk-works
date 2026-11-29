import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/auth/invitation_flow_header.dart';
import 'package:sk_works/features/auth/secure_onboarding_pages.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/international/language_switcher.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );

  for (final kind in [
    '従業員登録',
    'サブ管理者としての従業員登録',
    '取引会社登録',
    '協力会社登録',
    'ワークパス登録',
    'SKO登録',
    'SKO利用開始',
  ]) {
    testWidgets(
      '$kind header translates while retaining sender, token and input',
      (tester) async {
        tester.view.physicalSize = const Size(360, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        const sender = '株式会社検証・日本語の招待元';
        const token = '0123456789abcdef0123456789abcdef0123456789abcdef';
        var authenticated = 0;
        final page = SecureAuthPage(
          companyInvitationCode: token,
          onAuthenticated: () => authenticated++,
        );
        await tester.pumpWidget(
          ValueListenableBuilder(
            valueListenable: SkoLanguageController.pack,
            builder: (_, pack, _) => MaterialApp(
              locale: Locale(pack.languageCode),
              supportedLocales: const [Locale('ja'), Locale('en')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 900),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: Scaffold(
                  body: Column(
                    children: [
                      SkoInvitationFlowHeader(
                        invitationSender: sender,
                        invitationKind: kind,
                      ),
                      Expanded(child: SkoLanguageControlScope(child: page)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('sko-language-en')).hitTestable(),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sko-language-ja')).hitTestable(),
          findsOneWidget,
        );
        final header = find.byKey(const ValueKey('invitation-context-heading'));
        expect(tester.widget<Text>(header).data, '$senderから$kindのご案内です');
        final state = tester.state(find.byType(SecureAuthPage));
        final phoneField = find.byType(TextField).first;
        await tester.enterText(phoneField, '09012345678');
        final controller = tester.widget<TextField>(phoneField).controller!;
        await tester.tap(find.byKey(const ValueKey('sko-language-en')));
        await tester.pumpAndSettle();
        final english = tester.widget<Text>(header).data!;
        expect(english, contains(sender));
        expect(english, isNot('$senderから$kindのご案内です'));
        expect(
          RegExp(
            r'[\u3040-\u30ff\u3400-\u9fff]',
          ).hasMatch(english.replaceAll(sender, '')),
          isFalse,
          reason: english,
        );
        expect(
          tester
              .widget<SecureAuthPage>(find.byType(SecureAuthPage))
              .companyInvitationCode,
          token,
        );
        expect(tester.state(find.byType(SecureAuthPage)), same(state));
        expect(
          tester.widget<TextField>(phoneField).controller,
          same(controller),
        );
        expect(controller.text, '09012345678');
        expect(
          find.byKey(const ValueKey('sko-language-en')).hitTestable(),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sko-language-ja')).hitTestable(),
          findsOneWidget,
        );
        expect(authenticated, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/member_card_permission.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  tearDown(() {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });

  for (final language in ['ja', 'en']) {
    testWidgets(
      'current card selectors and changes fit a narrow screen: $language',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final card in memberPermissionCards)
                        MemberCardAccessSelector(
                          card: card,
                          available: true,
                          access: MemberCardAccess.read,
                          onChanged: (_) {},
                        ),
                      MemberCardChangeSummary(
                        before: {
                          for (final c in memberPermissionCards)
                            c.key: MemberCardAccess.read,
                        },
                        after: {
                          for (final c in memberPermissionCards)
                            c.key: MemberCardAccess.edit,
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byType(DropdownButtonFormField<MemberCardAccess>),
          findsNWidgets(memberPermissionCards.length),
        );
        expect(
          find.text(language == 'en' ? 'Read only → Can edit' : '閲覧のみ → 編集OK'),
          findsNWidgets(memberPermissionCards.length),
        );
        if (language == 'en') {
          final japanese = RegExp(r'[ぁ-んァ-ヶ一-龠]');
          for (final text in tester.widgetList<Text>(find.byType(Text))) {
            expect(
              japanese.hasMatch(text.data ?? ''),
              isFalse,
              reason: text.data,
            );
          }
        }
      },
    );
  }

  test('new permission and compatibility errors have English translations', () {
    final pack = LanguagePackRegistry.resolve('en');
    SkoLanguageController.pack.value = pack;
    for (final source in [
      'この会社の管理者権限を確認できません',
      '機能の提供状態が変わりました。画面を開き直してください',
      'ログイン状態と会社を確認してください',
      'カードの権限が対象者と一致しません。',
    ]) {
      expect(pack.translate(source), isNot(source));
      expect(RegExp(r'[ぁ-んァ-ヶ一-龠]').hasMatch(pack.translate(source)), isFalse);
      expect(
        SkoLanguageController.trError('Bad state: $source'),
        pack.translate(source),
      );
    }
  });
}

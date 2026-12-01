import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/help/manual_content.dart';
import 'package:sk_works/features/help/menu_help_catalog.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  test(
    'invitation help separates registration preparation from final approval',
    () {
      final section = ManualContent.general.singleWhere(
        (section) => section.title == '招待コードで初回登録',
      );
      expect(section.steps.join(' '), contains('コードを貼り付け'));
      expect(section.steps.join(' '), contains('最終承認を待つ'));
      expect(section.support, contains('案内ページでは登録しません'));
      expect(section.support, contains('閲覧者は出勤登録不要'));
      final invitation = MenuHelpCatalog.items.singleWhere(
        (item) => item.key == 'initial_registration',
      );
      expect(invitation.details, contains('コードを自動発行'));
      expect(invitation.details, contains('準備完了の通知'));
      expect(invitation.details, contains('承認前は'));
      expect(invitation.details, isNot(contains('初回ログインQR')));
      final english = LanguagePackRegistry.resolve('en');
      expect(english.translate(section.summary), contains('final approval'));
      expect(
        english.translate(invitation.details),
        contains('automatically issues a code'),
      );
    },
  );
}

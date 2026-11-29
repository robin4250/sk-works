import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/help/manual_content.dart';
import 'package:sk_works/features/help/menu_help_catalog.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  test('every published manual and menu-help field has a complete English translation', () {
    final english = LanguagePackRegistry.resolve('en');
    final sources = <String>{
      for (final role in ManualRole.values) ManualContent.roleLabel(role),
      for (final sections in [
        for (final role in ManualRole.values) ManualContent.forRole(role),
        ManualContent.pamphlet,
      ])
        for (final section in sections)
          ...[section.title, section.summary, section.buttonLabel,
            section.support, ...section.steps],
      for (final item in MenuHelpCatalog.items)
        ...[item.label, item.purpose, item.destination, item.access, item.details],
    };
    final japanese = RegExp(r'[ぁ-んァ-ヶ一-龠]');
    for (final source in sources.where(japanese.hasMatch)) {
      final translated = english.translate(source);
      expect(translated, isNot(source), reason: 'Missing English help: $source');
      expect(japanese.hasMatch(translated), isFalse,
          reason: 'Japanese remains in English help: $source');
    }
  });
}

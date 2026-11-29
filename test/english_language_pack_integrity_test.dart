import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/international/languages/en/english_language_pack.dart';

void main() {
  final placeholders = RegExp(r'\{[A-Za-z][A-Za-z0-9_]*\}');
  final japanese = RegExp(r'[\u3040-\u30ff\u3400-\u9fff]');

  test('English resources preserve interpolation and contain no Japanese UI text', () {
    for (final entry in englishLanguagePack.strings.entries) {
      expect(entry.value.trim(), isNotEmpty, reason: entry.key);
      expect(japanese.hasMatch(entry.value), isFalse, reason: entry.key);
      final source = placeholders.allMatches(entry.key).map((m) => m[0]).toSet();
      final translated = placeholders.allMatches(entry.value).map((m) => m[0]).toSet();
      expect(translated, source, reason: entry.key);
    }
  });

  test('formatted English preserves user-entered company names and amounts', () {
    expect(
      englishLanguagePack.format('会社: {value0}', {'value0': '株式会社テスト'}),
      'Company: 株式会社テスト',
    );
    expect(
      englishLanguagePack.format('金額: {value0}円', {'value0': '12,500'}),
      contains('12,500'),
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  tearDown(() {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });

  test('known errors are localized without technical wrapper text', () {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    for (final prefix in ['', 'Bad state: ', 'Exception: ', 'FormatException: ']) {
      expect(SkoLanguageController.trError('${prefix}再読み込み'), 'Reload');
    }
  });

  test('unknown server details and names are preserved exactly', () {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    const unknown = 'Bad state: 株式会社テスト / unexpected_server_code_404';
    expect(SkoLanguageController.trError(unknown), unknown);
  });

  test('Japanese errors retain their original text and details', () {
    const source = 'Bad state: 再読み込み';
    expect(SkoLanguageController.trError(source), source);
  });
}

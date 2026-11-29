import 'package:flutter/material.dart';

import 'language_controller.dart';
import 'language_pack_registry.dart';

/// The surrounding invitation header already provides language controls.
class SkoLanguageControlScope extends InheritedWidget {
  const SkoLanguageControlScope({super.key, required super.child});

  static bool provided(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SkoLanguageControlScope>() !=
      null;

  @override
  bool updateShouldNotify(SkoLanguageControlScope oldWidget) => false;
}

/// Both language names remain readable before the recipient can read the page.
class SkoLanguageSwitcher extends StatefulWidget {
  const SkoLanguageSwitcher({super.key});

  @override
  State<SkoLanguageSwitcher> createState() => _SkoLanguageSwitcherState();
}

class _SkoLanguageSwitcherState extends State<SkoLanguageSwitcher> {
  bool _saving = false;

  Future<void> _select(String code) async {
    if (_saving || code == SkoLanguageController.languageCode) return;
    setState(() => _saving = true);
    try {
      await SkoLanguageController.setLanguage(code, saveCloud: false);
    } catch (_) {
      // A restricted browser must still allow the recipient to read this page.
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve(code);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr(
                '表示言語を切り替えました。この端末に保存できなかったため、次回はもう一度選んでください。',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (SkoLanguageControlScope.provided(context)) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder(
      valueListenable: SkoLanguageController.pack,
      builder: (context, language, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            minimumSize: WidgetStatePropertyAll(Size(0, 44)),
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 12),
            ),
          ),
          segments: const [
            ButtonSegment(
              value: 'ja',
              label: Text('日本語', key: ValueKey('sko-language-ja')),
              tooltip: '日本語で表示 / Show in Japanese',
            ),
            ButtonSegment(
              value: 'en',
              label: Text('English', key: ValueKey('sko-language-en')),
              tooltip: 'Switch to English',
            ),
          ],
          selected: {language.languageCode},
          onSelectionChanged: _saving
              ? null
              : (values) => _select(values.single),
        ),
      ),
    );
  }
}

/// Keep the language choice on its own row so translated actions and large text
/// cannot squeeze it out of a registration toolbar.
PreferredSizeWidget? skoLanguageAppBarBottom(BuildContext context) {
  // The owner of an arrow-body AppBar must also rebuild its translated title.
  SkoLanguageController.watch(context);
  if (SkoLanguageControlScope.provided(context)) return null;
  return const PreferredSize(
    preferredSize: Size.fromHeight(52),
    child: Padding(
      padding: EdgeInsets.fromLTRB(4, 0, 4, 4),
      child: Align(
        alignment: Alignment.centerRight,
        child: SkoLanguageSwitcher(),
      ),
    ),
  );
}

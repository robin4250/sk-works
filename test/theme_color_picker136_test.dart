import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/branding/sko_theme.dart';
import 'package:sk_works/branding/theme_color_settings133.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoThemeController.palette.value = SkoTheme.palettes.first;
  });
  tearDown(() => SkoThemeController.palette.value = SkoTheme.palettes.first);
  for (final language in ['ja', 'en']) {
    testWidgets(
      '$language tap palette and drag controls update visible sample before saving',
      (t) async {
        final before = SkoLanguageController.pack.value;
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        addTearDown(() => SkoLanguageController.pack.value = before);
        await t.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(
          const MaterialApp(home: Scaffold(body: ThemeColorSettings133())),
        );
        await t.tap(
          find.text(language == 'ja' ? '他の色を選ぶ' : 'Choose another color'),
        );
        await t.pumpAndSettle();
        final preview = find.byKey(const ValueKey('theme-color-preview136'));
        Color? sample() =>
            (t.widget<Container>(preview).decoration as BoxDecoration).color;
        final white = find.byKey(const ValueKey('theme-swatch136:#FFFFFF'));
        await t.ensureVisible(white);
        await t.tap(white);
        await t.pumpAndSettle();
        expect(sample(), Colors.white);
        expect(SkoThemeController.palette.value.key, 'sko_blue');
        final area = find.byKey(const ValueKey('theme-color-area136'));
        await t.ensureVisible(area);
        await t.pumpAndSettle();
        final rect = t.getRect(area);
        await t.tapAt(
          rect.topLeft + Offset(rect.width * .8, rect.height * .25),
        );
        await t.pumpAndSettle();
        final selected = sample();
        expect(selected, isNot(Colors.white));
        final hue = find.byType(Slider).first;
        await t.ensureVisible(hue);
        await t.pumpAndSettle();
        await t.tapAt(t.getCenter(hue));
        await t.pumpAndSettle();
        expect(sample(), isNot(selected));
        expect(preview.hitTestable(), findsOneWidget);
        expect(SkoThemeController.palette.value.key, 'sko_blue');
        final chosen = sample();
        await t.tap(find.text(language == 'ja' ? 'この色にする' : 'Use this color'));
        await t.pumpAndSettle();
        expect(
          SkoThemeController.palette.value.brand.toARGB32(),
          chosen!.toARGB32(),
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}

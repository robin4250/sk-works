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

  test('custom color persists, restores and can return to SKO', () async {
    await SkoThemeController.setCustomColor(const Color(0xffc3288f));
    SkoThemeController.palette.value = SkoTheme.palettes.first;
    await SkoThemeController.load();
    expect(SkoThemeController.palette.value.key, 'custom');
    expect(SkoThemeController.palette.value.brand, const Color(0xffc3288f));
    await SkoThemeController.setPalette('sko_blue');
    await SkoThemeController.load();
    expect(SkoThemeController.palette.value.key, 'sko_blue');
  });
  test(
    'old preset selections and invalid custom storage remain safe',
    () async {
      for (final palette in SkoTheme.palettes) {
        SharedPreferences.setMockInitialValues({
          'sko_theme_palette_v1': palette.key,
        });
        await SkoThemeController.load();
        expect(SkoThemeController.palette.value.key, palette.key);
      }
      SharedPreferences.setMockInitialValues({
        'sko_theme_palette_v1': 'custom',
        'sko_theme_custom_rgb133': 0x1000000,
      });
      await SkoThemeController.load();
      expect(SkoThemeController.palette.value.key, 'sko_blue');
    },
  );
  test(
    'pale and dark colors retain readable button text and white surfaces',
    () {
      for (final color in [
        Colors.white,
        Colors.black,
        Colors.yellow,
        const Color(0xff0d5dcc),
      ]) {
        final theme = SkoTheme.light(SkoTheme.custom(color));
        final fg = theme.colorScheme.onPrimary.computeLuminance();
        final bg = color.computeLuminance();
        final contrast = (fg > bg
            ? (fg + .05) / (bg + .05)
            : (bg + .05) / (fg + .05));
        expect(contrast, greaterThanOrEqualTo(4.5));
        expect(theme.colorScheme.surface, Colors.white);
      }
    },
  );
  Widget host() =>
      const MaterialApp(home: Scaffold(body: ThemeColorSettings133()));

  testWidgets(
    'current color is visible; cancel does not change the saved color',
    (t) async {
      await t.pumpWidget(host());
      expect(find.text('#0D5DCC'), findsOneWidget);
      expect(find.text('グリーン'), findsNothing);
      await t.tap(find.text('他の色を選ぶ'));
      await t.pumpAndSettle();
      expect(find.byType(Slider), findsNWidgets(3));
      await t.enterText(find.byType(TextFormField), '#AB3456');
      await t.tap(find.text('キャンセル'));
      await t.pumpAndSettle();
      expect(SkoThemeController.palette.value.key, 'sko_blue');
      expect(find.text('#0D5DCC'), findsOneWidget);
    },
  );
  testWidgets(
    'invalid code stays in picker; valid code updates current color',
    (t) async {
      await t.pumpWidget(host());
      await t.tap(find.text('他の色を選ぶ'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), '#xyz');
      await t.tap(find.text('この色にする'));
      await t.pumpAndSettle();
      expect(find.text('6桁のカラーコードを入力してください。'), findsOneWidget);
      expect(SkoThemeController.palette.value.key, 'sko_blue');
      await t.enterText(find.byType(TextFormField), '#21A5B7');
      await t.tap(find.text('この色にする'));
      await t.pumpAndSettle();
      expect(find.text('#21A5B7'), findsOneWidget);
      expect(SkoThemeController.palette.value.brand, const Color(0xff21a5b7));
    },
  );

  testWidgets('English picker scrolls on small screens with enlarged text', (
    t,
  ) async {
    final previous = SkoLanguageController.pack.value;
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    addTearDown(() => SkoLanguageController.pack.value = previous);
    t.view.physicalSize = const Size(320, 560);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: const Scaffold(body: ThemeColorSettings133()),
      ),
    );
    await t.tap(find.text('Choose another color'));
    await t.pumpAndSettle();
    await t.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -300),
    );
    await t.pumpAndSettle();
    expect(find.text('Use this color'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

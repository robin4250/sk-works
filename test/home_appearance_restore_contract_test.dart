import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('home appearance is personal and never allows zero opacity', () {
    final appearance =
        File('lib/features/home/home_appearance.dart').readAsStringSync();
    final home =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();
    final theme = File('lib/branding/sko_theme.dart').readAsStringSync();

    expect(appearance, source_match.code("sko_home_appearance_"));
    expect(appearance, source_match.code("defaults_20261003"));
    expect(appearance, source_match.code("setDouble(_key('wallpaper_opacity'), 1.0)"));
    expect(appearance, source_match.code("setDouble(_key('button_opacity'), 0.8)"));
    expect(appearance, source_match.code("setDouble(_key('card_button_opacity'), 1.0)"));
    expect(appearance, source_match.code("setDouble(_key('card_opacity'), 0.8)"));
    expect(appearance, source_match.code("setDouble(_key('header_opacity'), 0.8)"));
    expect(appearance, source_match.code("setDouble(_key('footer_opacity'), 0.8)"));
    expect(appearance, source_match.code('getApplicationSupportDirectory'));
    expect(appearance, source_match.code('min: 0.01'));
    expect(appearance, source_match.code('divisions: 99'));
    expect(appearance, source_match.literal('壁紙の透明度'));
    expect(appearance, source_match.literal('機能ボタンの透明度'));
    expect(appearance, source_match.literal('カードの透明度'));
    expect(appearance, source_match.literal('ヘッダーの透明度'));
    expect(appearance, source_match.literal('フッターの透明度'));
    expect(appearance, source_match.code('他ユーザーへ影響しません'));

    expect(home, source_match.code('appearance.wallpaperOpacity'));
    expect(home, source_match.code('appearance.buttonOpacity'));
    expect(home, source_match.code('appearance.cardOpacity'));
    expect(app, source_match.code('_homeAppearance.headerOpacity'));
    expect(app, source_match.code('_homeAppearance.footerOpacity'));
    expect(appearance, source_match.code('this.buttonOpacity = 0.8'));
    expect(appearance, source_match.code('this.cardOpacity = 0.8'));
    expect(appearance, source_match.code('this.headerOpacity = 0.8'));
    expect(appearance, source_match.code('this.footerOpacity = 0.8'));
    expect(appearance, source_match.code("buttonOpacity: _read(prefs, 'button_opacity', fallback: 0.8)"));
    expect(appearance, source_match.code("cardOpacity: _read(prefs, 'card_opacity', fallback: 0.8)"));
    expect(appearance, source_match.code("headerOpacity: _read(prefs, 'header_opacity', fallback: 0.8)"));
    expect(appearance, source_match.code("footerOpacity: _read(prefs, 'footer_opacity', fallback: 0.8)"));
    expect(app, source_match.code('Colors.white.withAlpha('));
    expect(app, source_match.code('_homeAppearance.headerOpacity'));
    expect(app, source_match.code('forceMaterialTransparency: true'));
    expect(theme, source_match.code('backgroundColor: Colors.white'));
    expect(app, source_match.code('Theme.of(context).scaffoldBackgroundColor'));
    expect(app, source_match.code('extendBodyBehindAppBar: true'));
    expect(app, source_match.code('MediaQuery.paddingOf(context).top + 72'));
    expect(app, isNot(source_match.code('colorScheme.surfaceContainerHighest')));
    expect(app, source_match.code('withValues(alpha: _homeAppearance.footerOpacity)'));
    expect(app, source_match.literal('背景・ヘッダー・フッター設定'));
  });
}

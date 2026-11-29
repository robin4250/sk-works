import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

void main() {
  test('home labels can be preconfigured with explicit two-line breaks', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final home =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();

    expect(app, source_match.code('sko_home_label_override_'));
    expect(app, source_match.code("labelText: SkoLanguageController.tr('1行目')"));
    expect(app, source_match.code("labelText: SkoLanguageController.tr('2行目（不要なら空欄）')"));
    expect(app, source_match.code("].join('\\n')"));
    expect(app, source_match.code("tooltip: SkoLanguageController.tr('2行表示時の改行位置')"));
    expect(home, source_match.code('final needsTwoLines = painter.width > constraints.maxWidth'));
    expect(home, source_match.code('maxLines: needsTwoLines ? visibleLines : 1'));
    expect(app, source_match.code('1行で収まる時は1行表示のままです'));
  });

  test('home access borders follow the restored four-level rule', () {
    final home =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();

    expect(home, source_match.code('HomeShortcutAccess.general'));
    expect(home, source_match.code('HomeShortcutAccess.subAdmin'));
    expect(home, source_match.code('HomeShortcutAccess.viewer'));
    expect(home, source_match.code('HomeShortcutAccess.admin'));
    expect(home, source_match.code('isAdmin ? 4.0'));
    expect(home, source_match.code('isSubAdmin || isViewer ? 1.8 : 0.0'));
    expect(home, source_match.code("if (hasDoubleBorder && item.key != 'employee_resources')"));
    expect(home, isNot(source_match.code('_ProfessionalAccessMark')));
  });

  test('home opacity changes persist immediately and reload after closing', () {
    final appearance =
        File('lib/features/home/home_appearance.dart').readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(appearance, source_match.code('Future<void> _persistCurrent()'));
    expect(appearance, source_match.code('onChangeEnd: (_) => _persistCurrent()'));
    expect(appearance, source_match.code("'ヘッダー透明度プレビュー'"));
    expect(appearance, source_match.code('Colors.white.withValues(alpha: opacity)'));
    expect(app, source_match.code('value ?? await HomeAppearanceRepository.load()'));
  });
}

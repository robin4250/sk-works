import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('device review admin home decisions stay fixed', () {
    final home = File(
      'lib/features/home/friendly_home_content.dart',
    ).readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(home, source_match.code("'本日の出勤'"));
    expect(home, isNot(source_match.code("'管理出勤'")));

    final attention = home.indexOf("'要対応'");
    expect(attention, greaterThanOrEqualTo(0));
    expect(RegExp(r"'要対応'").allMatches(home).length, equals(1));
    expect(home, source_match.code('_OrderedHomeContent'));
    expect(home, source_match.code('actionOrder'));
    expect(home, source_match.code('visibleHomeKeys'));

    expect(home, source_match.code("'本日の勤怠報告'"));
    expect(home, source_match.code("SkoLanguageController.tr('未対応')"));
    expect(home, source_match.code('Icons.notifications_active_outlined'));
    expect(home, source_match.code('widget.attention.unresolvedCount'));

    expect(
      File('lib/features/home/employee_resources_page.dart').readAsStringSync(),
      source_match.code("('people', '社員データ'"),
    );
    expect(app, source_match.code("SkoLanguageController.tr('現場管理')"));
    expect(home, source_match.code('HomeShortcutAccess.subAdmin'));
    expect(home, source_match.code('HomeShortcutAccess.viewer'));
    expect(home, source_match.code('HomeShortcutAccess.admin'));
    expect(home, isNot(source_match.code('_ProfessionalAccessMark')));
    expect(home, source_match.code('final borderWidth = isAdmin ? 4.0'));
    expect(
      home,
      source_match.code(
        "if (hasDoubleBorder && item.key != 'employee_resources')",
      ),
    );
    expect(home, source_match.code('padding: const EdgeInsets.all(3)'));
    expect(
      home,
      source_match.code('final background = scheme.surfaceContainerLowest;'),
    );
    expect(
      home,
      isNot(source_match.code('isSubAdmin ? scheme.primaryContainer')),
    );

    expect(app, isNot(source_match.code("label: '運用準備チェック'")));
    expect(app, source_match.code('_identity.companyName'));
    expect(app, source_match.code('_identity.displayName'));
    expect(app, source_match.code('now.year'));
    final homeStart = app.indexOf('Widget _homeDashboard()');
    final homeEnd = app.indexOf('List<_HomeLayoutItem> get _homeLayoutItems');
    expect(homeStart, greaterThanOrEqualTo(0));
    expect(homeEnd, greaterThan(homeStart));
    final homeDashboard = app.substring(homeStart, homeEnd);
    expect(homeDashboard, source_match.code('extendBodyBehindAppBar: true'));
    expect(
      homeDashboard,
      source_match.code('preferredSize: const Size.fromHeight(64)'),
    );
    expect(homeDashboard, source_match.code('toolbarHeight: 64'));
    expect(
      homeDashboard,
      source_match.code('MediaQuery.paddingOf(context).top + 72'),
    );
    expect(homeDashboard, source_match.code('Stack('));
    expect(homeDashboard, source_match.code('Colors.white.withAlpha('));
    expect(homeDashboard, source_match.code('return Stack('));
    expect(
      homeDashboard,
      source_match.code('Theme.of(context).scaffoldBackgroundColor'),
    );
    expect(homeDashboard, isNot(source_match.code('surfaceContainerHighest')));
    expect(
      homeDashboard,
      source_match.code(
        'bodyAppearance = _homeAppearance.copyWith(clearWallpaper: true)',
      ),
    );
    expect(homeDashboard, source_match.code('_homeAppearance.headerOpacity'));
    expect(
      homeDashboard,
      source_match.code('backgroundColor: Colors.transparent'),
    );
    expect(homeDashboard, source_match.code('forceMaterialTransparency: true'));
    expect(
      homeDashboard,
      source_match.code('_homeAppearance.wallpaperOpacity'),
    );
    expect(homeDashboard, source_match.code('chromeVisible'));
    expect(homeDashboard, source_match.code('child: SkoStableScrollChrome('));
    expect(homeDashboard, source_match.code('visible: chromeVisible'));
    expect(homeDashboard, isNot(source_match.code('AnimatedContainer(')));
  });
}

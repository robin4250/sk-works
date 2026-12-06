import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('full-size attendance home cards keep size and support drag reorder', () {
    final home = File(
      'lib/features/home/friendly_home_content.dart',
    ).readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(home, source_match.code("_DraggableHomeCard("));
    expect(home, source_match.code("keyName: 'attendance_verify'"));
    expect(home, source_match.code("keyName: 'attendance_today'"));
    expect(home, source_match.code('LongPressDraggable<String>'));
    expect(home, source_match.code('DragTarget<String>'));
    expect(home, source_match.code('_PersonalAttendanceCard('));
    expect(home, source_match.code('_TodayAttendanceHomeCard('));

    // These two remain full-width cards and are not converted into grid tiles.
    expect(
      RegExp(
        r"_HomeAction\(\s*'attendance_verify'",
        multiLine: true,
      ).hasMatch(home),
      isFalse,
    );
    expect(
      RegExp(
        r"_HomeAction\(\s*'attendance_today'",
        multiLine: true,
      ).hasMatch(home),
      isFalse,
    );

    expect(app, source_match.code("key: 'attendance_verify'"));
    expect(app, source_match.code("key: 'attendance_today'"));
    expect(app, source_match.code('_reorderHomeActionByKey'));
    expect(app, source_match.code('newIndex > items.length'));
    expect(app, source_match.code('reorderHomeMenuActions(items.map((item) => item.key).toList()'));
    final policy = File(
      'lib/features/home/home_action_order_policy.dart',
    ).readAsStringSync();
    expect(policy, source_match.code('if (newIndex > oldIndex)'));
    expect(policy, source_match.code('newIndex--;'));
    expect(policy, source_match.code('newIndex > ordered.length'));
    expect(app, source_match.code('normalizeHomeActionOrder(_menuItems.map((item) => item.key).toList()'));
    expect(app, source_match.code("prefs.setStringList('sko_home_action_order'"));
  });
}

import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('home layout controls persist columns and long-press ordering', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final home =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();

    expect(app, source_match.code("sko_home_grid_columns"));
    expect(app, source_match.code("sko_home_action_order"));
    expect(app, source_match.code("ButtonSegment(value: 1"));
    expect(app, source_match.code("ButtonSegment(value: 2"));
    expect(app, source_match.code("ButtonSegment(value: 3"));
    expect(app, source_match.code("ButtonSegment(value: 4"));
    expect(app, source_match.code('ホーム表示・並び順・権限'));
    expect(app, source_match.code("key: 'attendance_verify'"));
    expect(app, source_match.code("SkoLanguageController.tr('本日の勤怠報告')"));
    expect(app, source_match.code("key: 'attendance_today'"));
    expect(app, source_match.code("SkoLanguageController.tr('本日の出勤')"));
    expect(app, source_match.code('homeEligible: false'));
    expect(home, source_match.code('showAttendanceReport'));
    expect(home, source_match.code('showTodayAttendance'));
    expect(app, source_match.code("_hiddenHomeActionKeys.contains('attendance_verify')"));
    expect(app, source_match.code("_hiddenHomeActionKeys.contains('attendance_today')"));
    expect(app, source_match.code('ReorderableListView.builder'));
    expect(app, source_match.code('onReorderItem: _reorderHomeAction'));
    expect(app, source_match.code('長押しして上下へドラッグ'));

    expect(home, source_match.code("final int gridColumns"));
    expect(home, source_match.code("final List<String> actionOrder"));
    expect(home, source_match.code("columns: columnCount"));
    expect(home, source_match.code("ordered.sort"));
    expect(home, source_match.code('width: metrics.tileWidth'));
    expect(home, source_match.code('height: metrics.height'));
    expect(home, source_match.code('child: Wrap('));

    expect(
      app,
      source_match.code('ホームとメニューを同じ一覧で管理します。'),
    );
  });
}

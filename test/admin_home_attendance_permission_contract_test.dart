import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all roles keep personal clock in/out while management stays permissioned', () {
    final source =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();

    expect(source, source_match.literal('本日の勤怠報告'));
    expect(source, source_match.code("onOpen('clock_in')"));
    expect(source, source_match.code("onOpen('clock_out')"));
    expect(source, source_match.code("onOpen('workplace_select')"));
    expect(source, source_match.code("onOpen('attendance_method_vehicle')"));
    expect(source, source_match.code("'選択中の出勤方法："));
    expect(source, source_match.code("'選択中の現場："));

    expect(source, isNot(source_match.code("identity.can('can_manage_attendance')")));
    expect(source, source_match.code("visibleHomeKeys.contains('attendance_today')"));
    expect(source, source_match.code('_TodayAttendanceHomeCard'));
    expect(source, source_match.code('出勤状況を確認'));
  });
}

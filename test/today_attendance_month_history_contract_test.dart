import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('today attendance shows yesterday-first one month history', () {
    final page = File('lib/features/attendance/today_attendance_page.dart').readAsStringSync();
    final repo = File('lib/features/attendance/today_attendance_repository.dart').readAsStringSync();
    expect(page, source_match.literal('月別の出勤・手当・早出残業'));
    expect(page, source_match.code('_HistoryDayCard'));
    expect(page, source_match.code('diff >= 1 && diff <= 7'));
    expect(repo, source_match.code('for (var offset = 1; offset <= todayStart.difference(historyStart).inDays; offset++)'));
    expect(repo, source_match.code('todayStart.subtract(Duration(days: offset))'));
    expect(page, source_match.code('partnerTab: _tabIndex == 1'));
  });
}

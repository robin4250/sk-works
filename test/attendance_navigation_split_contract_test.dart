import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('attendance sheet and today attendance stay on separate routes', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final home = File(
      'lib/features/home/friendly_home_content.dart',
    ).readAsStringSync();

    expect(app, source_match.code("key == 'attendance_today'"));
    expect(app, source_match.code('builder: (_) => TodayAttendancePage('));

    final pagesStart = app.indexOf('final pages = <Widget>[');
    expect(pagesStart, greaterThanOrEqualTo(0));
    final pagesBlock = app.substring(
      pagesStart,
      app.indexOf('return Scaffold(', pagesStart),
    );
    expect(
      pagesBlock,
      source_match.code(
        'WorkerAttendanceSheetPage(isActive: _selectedIndex == 1)',
      ),
    );
    expect(
      pagesBlock,
      isNot(
        source_match.code(
          "? const AttendanceCloudPage()\n              : const WorkerAttendanceSheetPage()",
        ),
      ),
    );

    expect(
      home,
      source_match.code("onPressed: () => onOpen('attendance_today')"),
    );
    expect(
      home,
      isNot(
        source_match.code(
          "onPressed: () => onOpen('attendance'),\n                  icon: const Icon(Icons.groups_outlined)",
        ),
      ),
    );
  });
}

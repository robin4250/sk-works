import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';

void main() {
  test('attendance restore keeps today summary allowance and A4 contracts', () {
    final page = File(
      'lib/features/attendance/worker_attendance_sheet_page.dart',
    ).readAsStringSync();
    final pdf = File(
      'lib/features/attendance/attendance_pdf_service.dart',
    ).readAsStringSync();

    expect(page, source_match.code('final isToday = date.year == now.year'));
    expect(page, source_match.code('width: isToday ? 2.5 : 1'));
    expect(
      WorkerAttendanceDay(date: DateTime(2026, 10, 26),
        allowanceUnits: const {'自由記入手当': '時間'})
          .allowanceDisplayText('自由記入手当'),
      '自由記入手当1時間',
    );
    expect(page, source_match.code('allowanceCounts'));
    expect(page, source_match.code('if (data.workedDays > 0)'));
    expect(page, source_match.code('if (data.overtimeHours > 0)'));
    expect(page, source_match.code('if (data.earlyHours > 0)'));
    expect(page, source_match.code('if (data.nightHours > 0)'));
    expect(page, source_match.code('day.overtimeHours'));
    expect(page, source_match.code('day.earlyHours'));
    expect(page, source_match.code('day.hasAllowance'));
    expect(page, source_match.code('final itemHeight ='));
    expect(page, source_match.code('(constraints.maxHeight - verticalPadding) / week.length'));
    expect(page, source_match.code('physics: const NeverScrollableScrollPhysics()'));
    // Long saved allowance names need natural row height; preserve the minimum
    // viewport allocation without clipping wrapped detail rows.
    expect(page, source_match.code('constraints: BoxConstraints(minHeight: itemHeight)'));
    expect(page, source_match.code('Wrap(spacing: 4, runSpacing: 3'));
    expect(page, isNot(source_match.code('itemExtent: itemHeight')));
    expect(page, source_match.code('padding: const EdgeInsets.fromLTRB(10, 5, 10, 5)'));
    expect(pdf, source_match.code('day.hasAllowance'));
    expect(pdf, source_match.code('day.allowanceNames'));
    expect(pdf, source_match.code("data.allowanceUnits[entry.key] ?? '回'"));
  });
}



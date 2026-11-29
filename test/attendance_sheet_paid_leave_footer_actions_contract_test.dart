import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('attendance sheet renders paid leave before ordinary rest labels', () {
    final page = File(
      'lib/features/attendance/worker_attendance_sheet_page.dart',
    ).readAsStringSync();
    final pdf = File(
      'lib/features/attendance/attendance_pdf_service.dart',
    ).readAsStringSync();

    expect(page, source_match.code("day.paidLeave"));
    expect(page, source_match.code("SkoLanguageController.tr('有給')"));
    expect(pdf, source_match.code("day.paidLeave"));
    expect(pdf, source_match.code("SkoLanguageController.tr('有給')"));
  });

  test('returning from month calendar restores shared footer chrome', () {
    final page = File(
      'lib/features/attendance/worker_attendance_sheet_page.dart',
    ).readAsStringSync();

    expect(page, source_match.code("import '../../widgets/sko_scroll_chrome.dart';"));
    expect(page, source_match.code('SkoScrollChromeController.visible.value = true;'));
    expect(page, source_match.code('_weekIndexContaining(_month, initial)'));
    expect(page, source_match.code('if (!mounted) return;\n    SkoScrollChromeController.visible.value = true;'));
  });

  test('paid leave and correction actions are obvious buttons', () {
    final page = File(
      'lib/features/attendance/worker_attendance_sheet_page.dart',
    ).readAsStringSync();

    expect(page, source_match.code('FilledButton.tonalIcon'));
    expect(page, source_match.code("SkoLanguageController.tr('有給申請')"));
    expect(page, source_match.code("SkoLanguageController.tr('勤務修正')"));
    expect(page, source_match.code('Icons.event_available_outlined'));
    expect(page, source_match.code('Icons.edit_calendar_outlined'));
  });

  test('off to paid leave correction is an obvious button', () {
    final page = File(
      'lib/features/attendance/bulk_attendance_correction_page.dart',
    ).readAsStringSync();

    expect(page, source_match.code('FilledButton.tonalIcon'));
    expect(page, source_match.code('Text(SkoLanguageController.tr("休み → 有給")'));
    expect(page, source_match.code('Icons.event_repeat_outlined'));
  });


  test('attendance correction explains the four-step flow', () {
    final page = File(
      'lib/features/attendance/bulk_attendance_correction_page.dart',
    ).readAsStringSync();

    expect(page, source_match.code('勤務修正の進め方'));
    expect(page, source_match.code('① 月を選ぶ'));
    expect(page, source_match.code('② 修正したい日を選ぶ'));
    expect(page, source_match.code('③「修正」から内容を直す'));
    expect(page, source_match.code('④ 最後にまとめてサイン'));
    expect(page, source_match.code('label: Text(SkoLanguageController.tr("修正"))'));
    expect(page, source_match.code('selectedCount'));
    expect(page, source_match.code('selectedChanged'));
  });

}

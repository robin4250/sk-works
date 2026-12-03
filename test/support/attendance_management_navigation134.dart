import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Legacy controls now live under the explicit detailed-input entry. Security
/// and precision regressions continue to exercise those same controls.
Future<void> openAttendanceDetails134(
  WidgetTester tester, {
  bool settle = true,
}) async {
  if (find.widgetWithText(Tab, '個別').evaluate().isNotEmpty) return;
  await tester.tap(find.widgetWithText(Tab, '詳細入力'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
  }
}

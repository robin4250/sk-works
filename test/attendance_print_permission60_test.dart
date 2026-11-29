import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_page.dart';
import 'attendance_shift_projection_pdf58_test.dart' as fixture;

void main() {
  testWidgets('a cached print preview rechecks access and reports revoked access', (tester) async {
    var checks=0;
    await tester.pumpWidget(MaterialApp(home: WorkerAttendancePrintPreviewPage(
      month: DateTime(2026,10),data:fixture.project(),
      reloadForPrint:()async {checks++;throw StateError('Attendance access revoked');},
    )));
    final button=find.byKey(const ValueKey('attendance-authorized-print'));
    await tester.scrollUntilVisible(button,500,scrollable:find.byType(Scrollable).first);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(checks,1);
    expect(find.textContaining('Attendance access revoked'),findsOneWidget);
  });
}

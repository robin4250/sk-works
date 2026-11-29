import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/employee_shift_capture58.dart';

void main() {
  const capability = EmployeeShiftCaptureCapability58(
    companyId: 'company',
    nightCapture: true,
  );
  test('foreign or incomplete server capability fails closed', () {
    for (final data in <Object?>[
      null,
      {'schema': 1, 'company_id': 'other'},
      {'schema': 1, 'company_id': 'company', 'night_capture': true},
    ]) {
      expect(
        () => EmployeeShiftCaptureCapability58.parse(data, 'company'),
        throwsStateError,
      );
    }
  });
  test('night cannot reuse GPS auto or an open day', () {
    expect(
      () => capability.clockInMetadata(
        EmployeeShiftKind58.night,
        verificationMode: 'gps_auto',
        hasOpenShift: false,
      ),
      throwsStateError,
    );
    expect(
      () => capability.clockInMetadata(
        EmployeeShiftKind58.night,
        verificationMode: 'location_photo',
        hasOpenShift: true,
      ),
      throwsStateError,
    );
    expect(
      capability.clockInMetadata(
        EmployeeShiftKind58.night,
        verificationMode: 'location_photo',
        hasOpenShift: false,
      ),
      {'work_category': 'night', 'shift_occurrence': 1},
    );
  });
  testWidgets(
    'night selection is explicit and preserves start-day explanation',
    (tester) async {
      var selected = EmployeeShiftKind58.day;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => EmployeeShiftChoice58(
                capability: capability,
                value: selected,
                onChanged: (value) => setState(() => selected = value),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('夜勤'));
      await tester.pumpAndSettle();
      expect(selected, EmployeeShiftKind58.night);
      expect(find.textContaining('翌朝の退勤'), findsOneWidget);
    },
  );
  testWidgets('unready server rollout never offers actionable night', (
    tester,
  ) async {
    var changes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmployeeShiftChoice58(
            capability: const EmployeeShiftCaptureCapability58(
              companyId: 'company',
              nightCapture: false,
            ),
            value: EmployeeShiftKind58.day,
            onChanged: (_) => changes++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('夜勤'));
    await tester.pump();
    expect(changes, 0);
  });
}

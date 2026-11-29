import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/employee_shift_capture58.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  tearDown(() {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  for (final width in [320.0, 390.0, 1440.0]) {
    for (final scale in [1.0, 1.6]) {
      for (final ready in [false, true]) {
        testWidgets('open shift selector ja/en width $width scale $scale ready $ready', (tester) async {
          tester.view.physicalSize = Size(width, 1000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
          await tester.pumpWidget(ValueListenableBuilder(
            valueListenable: SkoLanguageController.pack,
            builder: (context, language, child) => MaterialApp(
            locale: Locale(language.languageCode),
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(body: _ShiftHarness(ready: ready)),
            ),
          )));
          expect(find.text('日勤'), findsOneWidget);
          expect(find.text('夜勤'), findsOneWidget);
          await tester.tap(find.text('夜勤'));
          await tester.pumpAndSettle();
          final state = tester.state<_ShiftHarnessState>(find.byType(_ShiftHarness));
          expect(state.selected, ready ? EmployeeShiftKind58.night : EmployeeShiftKind58.day);
          SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
          await tester.pumpAndSettle();
          expect(find.text('Day shift'), findsOneWidget);
          expect(find.text('Night shift'), findsOneWidget);
          expect(find.text('日勤'), findsNothing);
          expect(find.text('夜勤'), findsNothing);
          if (ready) expect(find.textContaining('following morning'), findsOneWidget);
          expect(state.selected, ready ? EmployeeShiftKind58.night : EmployeeShiftKind58.day);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}

class _ShiftHarness extends StatefulWidget {
  const _ShiftHarness({required this.ready});
  final bool ready;
  @override
  State<_ShiftHarness> createState() => _ShiftHarnessState();
}

class _ShiftHarnessState extends State<_ShiftHarness> {
  EmployeeShiftKind58 selected = EmployeeShiftKind58.day;
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return EmployeeShiftChoice58(
      capability: EmployeeShiftCaptureCapability58(companyId: 'Synthetic QA', nightCapture: widget.ready),
      value: selected,
      english: SkoLanguageController.isEnglish,
      onChanged: (value) => setState(() => selected = value),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/registration_progress_gauge.dart';

void main() {
  testWidgets('unknown stage remains in denominator and cannot round to complete', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      RegistrationProgressGauge(english: false, steps: [
        RegistrationGaugeStep(label: '招待', complete: true),
        RegistrationGaugeStep(label: '本人情報', current: true),
        RegistrationGaugeStep(label: '承認', unknown: true),
      ]))));
    expect(find.text('登録の進み具合 33% (1/3)'), findsOneWidget);
    expect(find.textContaining('100%'), findsNothing);
  });
  testWidgets('confirmed current registration can be a complete single stage', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      RegistrationProgressGauge(english: true, steps: [
        RegistrationGaugeStep(label: 'Registration complete', complete: true),
      ]))));
    expect(find.text('Progress 100% (1/1)'), findsOneWidget);
  });
}

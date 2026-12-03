import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/daily_reports/personal_report_signature_store133.dart';
import 'package:sk_works/features/daily_reports/signature_capture_page.dart';
void main() {
  const ink = SignatureResult(signerName: '本人', canvasSize: Size(500, 150), strokes: [[Offset(.1, .2), Offset(.5, .6)]]);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('own signature survives reopen only for the same actor company and registered name', () async {
    final store = PersonalReportSignatureStore133(await SharedPreferences.getInstance());
    await store.save(actor: 'a', company: 'c', name: '本人', signature: ink);
    final reopened = PersonalReportSignatureStore133(await SharedPreferences.getInstance());
    expect(reopened.read(actor: 'a', company: 'c', name: '本人')?.canvasSize, const Size(500, 150));
    expect(reopened.read(actor: 'other', company: 'c', name: '本人'), isNull);
    expect(reopened.read(actor: 'a', company: 'other', name: '本人'), isNull);
    expect(reopened.read(actor: 'a', company: 'c', name: '別の人'), isNull);
    await expectLater(store.save(actor: 'a', company: 'c', name: '別の人', signature: ink), throwsFormatException);
    await expectLater(store.save(actor: 'a', company: 'c', name: '本人', signature: const SignatureResult(signerName: '本人', strokes: [])), throwsFormatException);
  });
  testWidgets('own-signature opt-in is shown only on the reporter registration path', (t) async {
    await t.pumpWidget(const MaterialApp(home: SignatureCapturePage(initialSignerName: '職長')));
    expect(find.byKey(const ValueKey('remember-own-report-signature')), findsNothing);
    await t.pumpWidget(const MaterialApp(home: SignatureCapturePage(initialSignerName: '本人', allowRememberOwnSignature: true)));
    expect(find.byKey(const ValueKey('remember-own-report-signature')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

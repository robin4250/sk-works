import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/daily_reports/signature_capture_page.dart';

void main() {
  for (final overlay in [false, true]) {
    testWidgets(
      'removing signing owner closes its review; unrelated route=$overlay',
      (t) async {
        final navigator = GlobalKey<NavigatorState>();
        late MaterialPageRoute<SignatureResult> capture;
        await t.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () {
                    capture = MaterialPageRoute<SignatureResult>(
                      builder: (_) => const SignatureCapturePage(
                        initialSignerName: '職長',
                        reviewText: 'PRIVATE REPORT REVIEW',
                      ),
                    );
                    Navigator.of(context).push(capture);
                  },
                  child: const Text('Open signing'),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('Open signing'));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('サインする日報を確認'));
        await t.pumpAndSettle();
        expect(find.text('PRIVATE REPORT REVIEW'), findsOneWidget);
        if (overlay) {
          navigator.currentState!.push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('Unrelated screen')),
            ),
          );
          await t.pumpAndSettle();
        }
        navigator.currentState!.removeRoute(capture);
        await t.pumpAndSettle();
        expect(
          find.text('PRIVATE REPORT REVIEW', skipOffstage: false),
          findsNothing,
        );
        expect(
          find.text(overlay ? 'Unrelated screen' : 'Open signing'),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
}

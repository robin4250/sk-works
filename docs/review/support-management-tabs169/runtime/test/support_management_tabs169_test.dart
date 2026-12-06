import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/support/issued_support_page147.dart';

void main() {
  testWidgets('tabs and swipes reach all pages and retain invitation drafts', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SupportManagementTabs169(
          viewerList: (_, invite) => Center(
            child: TextButton(
              onPressed: invite,
              child: const Text('Open invite'),
            ),
          ),
          viewerInvite: (_) => ListView(
            children: const [
              SizedBox(
                height: 60,
                child: TextField(key: ValueKey('draft-name')),
              ),
            ],
          ),
          issuedIds: (_) => const Center(child: Text('Issued content')),
          supportedCompanies: (_) =>
              const Center(child: Text('Companies content')),
        ),
      ),
    );
    expect(find.byType(Tab), findsNWidgets(4));
    await tester.tap(find.text('Open invite'));
    await tester.pumpAndSettle();
    expect(
      DefaultTabController.of(tester.element(find.byType(TabBar))).index,
      1,
    );
    await tester.enterText(
      find.byKey(const ValueKey('draft-name')),
      'Example adviser',
    );
    await tester.dragFrom(const Offset(700, 400), const Offset(-650, 0));
    await tester.pumpAndSettle();
    expect(
      DefaultTabController.of(tester.element(find.byType(TabBar))).index,
      2,
    );
    expect(find.text('Issued content'), findsOneWidget);
    await tester.dragFrom(const Offset(700, 400), const Offset(-650, 0));
    await tester.pumpAndSettle();
    expect(find.text('Companies content'), findsOneWidget);
    await tester.tap(find.widgetWithText(Tab, '閲覧者招待'));
    await tester.pumpAndSettle();
    expect(find.text('Example adviser'), findsOneWidget);
    await tester.tap(find.widgetWithText(Tab, '閲覧者一覧'));
    await tester.pumpAndSettle();
    expect(find.text('Open invite'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

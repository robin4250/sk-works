import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/widgets/deferred_details.dart';
import 'package:sk_works/widgets/task_page.dart';

void main() {
  testWidgets('optional details build on demand and drop old scoped content', (
    tester,
  ) async {
    var builds = 0;
    var scope = 'company A';
    Widget app() => MaterialApp(
      home: Scaffold(
        body: DeferredDetails(
          key: ValueKey(scope),
          title: const Text('Details'),
          builder: (_) {
            builds++;
            return Text(scope);
          },
        ),
      ),
    );
    await tester.pumpWidget(app());
    expect(builds, 0);
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(builds, 1);
    expect(find.text('company A'), findsOneWidget);
    scope = 'company B';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(builds, 1);
    expect(find.text('company A'), findsNothing);
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('company B'), findsOneWidget);
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('company B'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('task page uses normal Back and preserves typed submit results', (
    tester,
  ) async {
    int? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showTaskPage<int>(
                  context: context,
                  builder: (context) => TaskPage(
                    title: const Text('Edit'),
                    content: const SizedBox(width: 220, child: Text('Content')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(42),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.getSize(find.text('Content')).width, greaterThan(220));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(result, 42);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButtonIcon));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.text('Open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

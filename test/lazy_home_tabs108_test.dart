import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/lazy_home_tabs108.dart';

class _Page extends StatefulWidget {
  const _Page(this.name, this.started, this.disposed);
  final String name;
  final List<String> started, disposed;
  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  final input = TextEditingController();
  @override
  void initState() {
    super.initState();
    widget.started.add(widget.name);
  }

  @override
  void dispose() {
    widget.disposed.add(widget.name);
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Material(child: TextField(controller: input));
}

void main() {
  testWidgets(
    'TOP does not initialize hidden tabs; tab return preserves input',
    (tester) async {
      final started = <String>[], disposed = <String>[];
      Widget host(int tab, String scope) => MaterialApp(
        home: LazyHomeTabs108(
          index: tab,
          scopeKey: scope,
          children: [
            for (final name in ['TOP', 'attendance', 'sites', 'chat', 'menu'])
              _Page(name, started, disposed),
          ],
        ),
      );
      await tester.pumpWidget(host(0, 'user-a/company-a/owner'));
      expect(started, ['TOP']);
      await tester.pumpWidget(host(3, 'user-a/company-a/owner'));
      expect(started, ['TOP', 'chat']);
      await tester.enterText(find.byType(TextField), '入力途中 draft');
      await tester.pumpWidget(host(0, 'user-a/company-a/owner'));
      await tester.pumpWidget(host(3, 'user-a/company-a/owner'));
      expect(find.text('入力途中 draft'), findsOneWidget);
      expect(started, ['TOP', 'chat']);
      expect(disposed, isEmpty);
      await tester.pumpWidget(host(0, 'user-b/company-b/viewer'));
      expect(disposed, containsAll(['TOP', 'chat']));
      expect(started, ['TOP', 'chat', 'TOP']);
      expect(find.text('入力途中 draft', skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

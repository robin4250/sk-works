import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/widgets/horizontal_swipe133.dart';

void main() {
  for (final direction in [-1.0, 1.0]) {
    testWidgets('horizontal drag $direction opens only the adjacent destination', (t) async {
      var previous = 0, next = 0;
      await t.pumpWidget(MaterialApp(home: Scaffold(body: HorizontalSwipe133(
        onPrevious: () => previous++, onNext: () => next++,
        child: const SizedBox.expand(child: Text('content'))))));
      await t.drag(find.text('content'), Offset(direction * 130, 0));
      await t.pump();
      expect(previous, direction > 0 ? 1 : 0);
      expect(next, direction < 0 ? 1 : 0);
    });
  }
  testWidgets('vertical scroll and a short horizontal gesture do not switch pages', (t) async {
    var changed = 0;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: HorizontalSwipe133(
      onPrevious: () => changed++, onNext: () => changed++,
      child: ListView(children: List.generate(40, (i) => SizedBox(height: 60, child: Text('row $i'))))))));
    await t.drag(find.text('row 2'), const Offset(0, -140));
    await t.pump();
    await t.drag(find.text('row 4'), const Offset(25, 0));
    await t.pump();
    expect(changed, 0);
  });
  testWidgets('disabled navigation retains taps without recognizing a swipe', (t) async {
    var taps = 0;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: HorizontalSwipe133(
      child: TextButton(onPressed: () => taps++, child: const Text('Open'))))));
    await t.tap(find.text('Open'));
    expect(taps, 1);
    expect(find.byWidgetPredicate((widget) => widget is GestureDetector && widget.onHorizontalDragEnd != null), findsNothing);
  });
}

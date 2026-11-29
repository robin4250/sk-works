import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/widgets/sko_scroll_chrome.dart';

void main() {
  bottomGeometryTest();
  for (final kind in ['standard', 'with-bottom', 'explicit-height']) {
    testWidgets('$kind AppBar keeps touch-scroll viewport geometry stable', (
      tester,
    ) async {
      SkoScrollChromeController.visible.value = true;
      addTearDown(() => SkoScrollChromeController.visible.value = true);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = ScrollController(initialScrollOffset: 300);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => SkoGlobalScrollChrome(child: child!),
          home: Scaffold(
            appBar: AppBar(
              title: Text(kind),
              toolbarHeight: kind == 'explicit-height' ? 72 : null,
              bottom: kind == 'with-bottom'
                  ? const PreferredSize(
                      preferredSize: Size.fromHeight(48),
                      child: SizedBox(height: 48),
                    )
                  : null,
            ),
            body: ListView.builder(
              key: const ValueKey('viewport'),
              controller: controller,
              itemCount: 60,
              itemExtent: 80,
              itemBuilder: (_, i) => Text('Row $i'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final viewport = find.byKey(const ValueKey('viewport'));
      final before = tester.getRect(viewport);
      final beforeOffset = controller.offset;
      final gesture = await tester.startGesture(const Offset(195, 450));
      await gesture.moveBy(const Offset(0, -80));
      await tester.pump();
      final afterUp = tester.getRect(viewport);
      final upOffset = controller.offset;
      final hidden = !SkoScrollChromeController.visible.value;
      await gesture.moveBy(const Offset(0, 120));
      await tester.pump();
      final afterReverse = tester.getRect(viewport);
      final reverseOffset = controller.offset;
      await gesture.up();
      await tester.pumpAndSettle();
      // Diagnostic measurements come from real pointer gestures, not manually
      // manufactured ScrollNotifications.
      debugPrint(
        jsonEncode({
          'appBar': kind,
          'beforeTop': before.top,
          'upTop': afterUp.top,
          'reverseTop': afterReverse.top,
          'beforeHeight': before.height,
          'upHeight': afterUp.height,
          'reverseHeight': afterReverse.height,
          'beforeOffset': beforeOffset,
          'upOffset': upOffset,
          'reverseOffset': reverseOffset,
          'chromeHiddenDuringDrag': hidden,
        }),
      );
      expect(
        afterUp.top,
        before.top,
        reason: 'Hiding chrome must not move the active drag viewport',
      );
      expect(
        afterUp.height,
        before.height,
        reason: 'Scroll direction must not change the active viewport size',
      );
      expect(afterReverse.top, before.top);
      expect(tester.takeException(), isNull);
    });
  }
}

class _TrackingController extends ScrollController {
  final corrections = <Map<String, double>>[];
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _TrackingPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    onCorrection: (before, after) =>
        corrections.add({'before': before, 'after': after}),
  );
}

class _TrackingPosition extends ScrollPositionWithSingleContext {
  _TrackingPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
    required this.onCorrection,
  });
  final void Function(double before, double after) onCorrection;
  @override
  void correctPixels(double value) {
    if (hasPixels && pixels != value) onCorrection(pixels, value);
    super.correctPixels(value);
  }
}

void bottomGeometryTest() {
  testWidgets(
    'near-bottom touch does not trigger layout-driven pixel corrections',
    (tester) async {
      SkoScrollChromeController.visible.value = true;
      addTearDown(() => SkoScrollChromeController.visible.value = true);
      final controller = _TrackingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => SkoGlobalScrollChrome(child: child!),
          home: Scaffold(
            appBar: AppBar(title: const Text('Standard page')),
            body: ListView.builder(
              controller: controller,
              itemCount: 60,
              itemExtent: 80,
              itemBuilder: (_, i) => Text('Row $i'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      controller.jumpTo(controller.position.maxScrollExtent - 40);
      await tester.pumpAndSettle();
      controller.corrections.clear();
      final oldMax = controller.position.maxScrollExtent;
      final oldOffset = controller.offset;
      final gesture = await tester.startGesture(const Offset(300, 350));
      await gesture.moveBy(const Offset(0, -80));
      await tester.pump();
      final afterUp = controller.offset;
      final resizedMax = controller.position.maxScrollExtent;
      final corrections = List<Map<String, double>>.from(
        controller.corrections,
      );
      await gesture.moveBy(const Offset(0, 120));
      await tester.pump();
      final reversedOffset = controller.offset;
      await gesture.up();
      await tester.pumpAndSettle();
      debugPrint(
        jsonEncode({
          'nearBottom': true,
          'oldMax': oldMax,
          'resizedMax': resizedMax,
          'oldOffset': oldOffset,
          'afterUp': afterUp,
          'afterReverse': reversedOffset,
          'layoutCorrectionsWhileDragging': corrections,
        }),
      );
      expect(
        corrections,
        isEmpty,
        reason:
            'App chrome must not clamp an active drag by changing viewport height',
      );
      expect(resizedMax, oldMax);
    },
  );
}

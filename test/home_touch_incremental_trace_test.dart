import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/main.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/widgets/sko_scroll_chrome.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final columns in [1, 4]) {
    for (final freezeChrome in [false, true]) {
      testWidgets('$platform col$columns one continuous 25px-frame reverse drag (freeze=$freezeChrome)', (tester) async {
        SharedPreferences.setMockInitialValues({'sko_home_grid_columns': columns});
        SkoScrollChromeController.visible.value = true;
        addTearDown(() => SkoScrollChromeController.visible.value = true);
        await tester.binding.setSurfaceSize(const Size(466, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(const SkWorksApp(allowLocalFallback: true));
        await tester.pumpAndSettle();
        final home = find.byType(FriendlyHomeContent);
        Finder scrollable() => find.descendant(of: home, matching: find.byType(Scrollable)).first;
        ScrollableState state() => tester.state<ScrollableState>(scrollable());
        final initialPosition = state().position;
        initialPosition.jumpTo(math.min(1000, initialPosition.maxScrollExtent - 30));
        SkoScrollChromeController.visible.value = false;
        await tester.pump(const Duration(milliseconds: 200));
        final trace = <Map<String, Object?>>[];
        void record(int frame, String stage) {
          final current = state();
          final rect = tester.getRect(scrollable());
          trace.add({'frame': frame, 'stage': stage,
            'pixels': current.position.pixels,
            'maxExtent': current.position.maxScrollExtent,
            'viewportDimension': current.position.viewportDimension,
            'viewportTop': rect.top, 'viewportHeight': rect.height,
            'chromeVisible': SkoScrollChromeController.visible.value,
            'scrollableStateId': identityHashCode(current),
            'scrollPositionId': identityHashCode(current.position),
            'activity': current.position.activity.runtimeType.toString(),
            'footerPresent': find.byType(NavigationBar).evaluate().isNotEmpty});
        }
        record(-1, 'start');
        final before = state().position.pixels;
        final gesture = await tester.startGesture(const Offset(233, 420));
        for (var i = 0; i < 12; i++) {
          await gesture.moveBy(const Offset(0, 25));
          if (freezeChrome) SkoScrollChromeController.visible.value = false;
          await tester.pump(const Duration(milliseconds: 16));
          record(i, 'move');
        }
        final duringDragMovement = before - state().position.pixels;
        await gesture.up();
        await tester.pumpAndSettle();
        record(12, 'end');
        final traceDir = Directory('${Directory.current.parent.path}/local-test-artifacts60/home-touch');
        traceDir.createSync(recursive: true);
        final out = File('${traceDir.path}/home-touch60-${platform.name}-col$columns-$freezeChrome.json');
        out.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(trace));
        debugPrint(jsonEncode({'platform': platform.name, 'freezeChrome': freezeChrome, 'columns': columns, 'startingOffset': before,
          'requestedFingerMovement': 300, 'duringDragPixelMovement': duringDragMovement,
          'stateIds': trace.map((r) => r['scrollableStateId']).toSet().length,
          'positionIds': trace.map((r) => r['scrollPositionId']).toSet().length,
          'viewportSizes': trace.map((r) => r['viewportDimension']).toSet().toList(),
          'maxExtents': trace.map((r) => r['maxExtent']).toSet().toList()}));
        expect(duringDragMovement, greaterThanOrEqualTo(240),
          reason: 'An already scrolling page should track this single 300px finger movement.');
        expect(trace.map((r) => r['scrollableStateId']).toSet(), hasLength(1));
        expect(trace.map((r) => r['scrollPositionId']).toSet(), hasLength(1));
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant({platform}));
    }
    }
  }
}

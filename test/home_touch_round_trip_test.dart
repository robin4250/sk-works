import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/main.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/widgets/sko_scroll_chrome.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final columns in [1, 2, 3, 4]) {
      testWidgets('$platform $columns columns scroll from top to bottom and back by touch', (tester) async {
        SharedPreferences.setMockInitialValues({'sko_home_grid_columns': columns});
        SkoScrollChromeController.visible.value = true;
        addTearDown(() => SkoScrollChromeController.visible.value = true);
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(const SkWorksApp(allowLocalFallback: true));
        await tester.pumpAndSettle();
        final home = find.byType(FriendlyHomeContent);
        final list = find.descendant(of: home, matching: find.byType(Scrollable)).first;
        final position = tester.state<ScrollableState>(list).position;
        for (var step=0; step<60 && position.pixels < position.maxScrollExtent-1; step++) {
          await tester.timedDragFrom(const Offset(180, 620), const Offset(0, -360), const Duration(milliseconds: 300));
          await tester.pumpAndSettle();
        }
        expect(position.pixels, closeTo(position.maxScrollExtent, 1), reason: 'Touch must reach the last row.');
        for (var step=0; step<60 && position.pixels > position.minScrollExtent+1; step++) {
          await tester.timedDragFrom(const Offset(180, 220), const Offset(0, 360), const Duration(milliseconds: 300));
          await tester.pumpAndSettle();
        }
        expect(position.pixels, closeTo(position.minScrollExtent, 1), reason: 'Touch must return to the true top.');
        expect(SkoScrollChromeController.visible.value, isTrue);
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant({platform}));
    }
  }
}

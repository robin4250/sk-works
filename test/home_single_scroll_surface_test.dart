import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/features/home/home_attention_repository.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';

Widget dashboard({
  ScrollController? routeController,
  int columns = 3,
  ValueChanged<String>? opened,
}) => MaterialApp(
  theme: ThemeData(platform: TargetPlatform.android),
  home: PrimaryScrollController(
    controller: routeController ?? ScrollController(),
    child: Scaffold(
      body: FriendlyHomeContent(
        identity: const HomeIdentity(
          role: 'worker',
          companyName: 'QA company',
          displayName: 'QA worker',
        ),
        requiredDocumentAttention: const RequiredDocumentAttention(
          missingCount: 0,
          missingNames: [],
          needsLicense: false,
          needsQualification: false,
        ),
        moduleEnabled: (_) => true,
        gridColumns: columns,
        visibleHomeKeys: {
          'attendance_verify',
          'attendance_today',
          for (var i = 0; i < 30; i++) 'action-$i',
        },
        shortcuts: [
          for (var i = 0; i < 30; i++)
            HomeShortcut('action-$i', 'Action $i', Icons.work_outline),
        ],
        onOpen: (key) async {
          opened?.call(key);
        },
        onRefresh: () async {},
        onReorderAction: (_, __) async {},
      ),
    ),
  ),
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SkoLanguageController.setLanguage('ja', saveCloud: false);
  });

  testWidgets(
    'page-up from a home button reaches the dashboard rather than a disabled inner viewport',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(dashboard());
      await tester.pumpAndSettle();
      final outer = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(FriendlyHomeContent),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      outer.jumpTo(outer.maxScrollExtent);
      await tester.pumpAndSettle();
      final before = outer.pixels;
      final button = find.byKey(const ValueKey('home-button-action-28'));
      ScrollAction().invoke(
        const ScrollIntent(
          direction: AxisDirection.up,
          type: ScrollIncrementType.page,
        ),
        tester.element(button),
      );
      await tester.pumpAndSettle();
      expect(
        outer.pixels,
        lessThan(before),
        reason:
            'The focused home button must scroll its dashboard toward the top',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'dashboard starts at the top independently of inherited route scroll offset',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final routeController = ScrollController(initialScrollOffset: 420);
      addTearDown(routeController.dispose);
      await tester.pumpWidget(dashboard(routeController: routeController));
      await tester.pumpAndSettle();
      final outer = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(FriendlyHomeContent),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      expect(
        outer.pixels,
        0,
        reason:
            'Another route or menu scroll offset must not shift the beginning of TOP',
      );
      expect(tester.takeException(), isNull);
    },
  );
  for (final width in [360.0, 768.0]) {
    for (final language in ['ja', 'en']) {
      for (final columns in [1, 2, 3, 4]) {
        testWidgets(
          'TOP touch round trip and card tap $width / $language / $columns columns / 160%',
          (tester) async {
            await tester.binding.setSurfaceSize(Size(width, 800));
            tester.platformDispatcher.textScaleFactorTestValue = 1.6;
            addTearDown(() => tester.binding.setSurfaceSize(null));
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            await SkoLanguageController.setLanguage(language, saveCloud: false);
            final opened = <String>[];
            await tester.pumpWidget(
              dashboard(columns: columns, opened: opened.add),
            );
            await tester.pumpAndSettle();
            final scrollable = find
                .descendant(
                  of: find.byType(FriendlyHomeContent),
                  matching: find.byType(Scrollable),
                )
                .first;
            final position = tester.state<ScrollableState>(scrollable).position;
            for (
              var i = 0;
              i < 18 && position.pixels < position.maxScrollExtent;
              i++
            ) {
              await tester.timedDragFrom(
                Offset(width / 2, 650),
                const Offset(0, -450),
                const Duration(milliseconds: 240),
              );
              await tester.pumpAndSettle();
            }
            expect(position.pixels, closeTo(position.maxScrollExtent, 1));
            final bottom = position.pixels;
            await tester.pumpWidget(
              dashboard(columns: columns, opened: opened.add),
            );
            await tester.pumpAndSettle();
            expect(
              tester.state<ScrollableState>(scrollable).position,
              same(position),
            );
            expect(
              position.pixels,
              closeTo(bottom, 1),
              reason: 'Ordinary data rebuild keeps the owned scroll position',
            );
            for (var i = 0; i < 18 && position.pixels > 0; i++) {
              await tester.timedDragFrom(
                Offset(width / 2, 180),
                const Offset(0, 450),
                const Duration(milliseconds: 240),
              );
              await tester.pumpAndSettle();
            }
            expect(
              position.pixels,
              closeTo(0, 1),
              reason:
                  'Normal touch drags must return to the actual TOP beginning',
            );
            expect(
              opened,
              isEmpty,
              reason:
                  'Scrolling across menu button bodies must not activate them',
            );
            position.jumpTo(position.maxScrollExtent);
            await tester.pumpAndSettle();
            await tester.tap(
              find.byKey(const ValueKey('home-button-action-29')),
            );
            await tester.pump();
            expect(opened, [
              'action-29',
            ], reason: 'A normal card tap remains responsive after scroll');
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/help/floating_help_overlay.dart';
import 'package:sk_works/features/help/floating_help_controller.dart';
import 'package:sk_works/features/help/menu_help_catalog.dart';
import 'package:sk_works/features/help/manual_content.dart';
import 'package:sk_works/widgets/sko_scroll_chrome.dart';
import 'package:sk_works/widgets/task_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FloatingHelpController.currentFeatureKey.value = null;
    FloatingHelpController.role.value = ManualRole.admin;
    FloatingHelpController.visibleFeatureKeys.value = {
      MenuHelpCatalog.items
          .firstWhere((i) => i.roles.contains(ManualRole.admin))
          .key,
    };
  });
  tearDown(() {
    FloatingHelpController.currentFeatureKey.value = null;
    FloatingHelpController.visibleFeatureKeys.value = {};
    FloatingHelpController.role.value = ManualRole.general;
  });
  Future<void> open(WidgetTester t, {double textScale = 1}) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: SkoScrollChromeController.navigatorKey,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Stack(
          children: [
            Scaffold(body: Text('Fixture home')),
            FloatingHelpOverlay(),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.question_mark_rounded));
    await t.pumpAndSettle();
  }

  testWidgets(
    'real floating-help list has bounded height and searchable content',
    (t) async {
      final expected = FloatingHelpController.searchableItems().first.label;
      await open(t);
      expect(t.takeException(), isNull);
      expect(find.text(expected), findsOneWidget);
      expect(find.byType(CustomScrollView), findsOneWidget);
    },
  );
  testWidgets('real floating-help empty result remains visible after search', (
    t,
  ) async {
    await open(t);
    expect(t.takeException(), isNull);
    await t.enterText(find.byType(TextField), 'no-match-fixture-zzyyxx');
    await t.pumpAndSettle();
    expect(find.text('該当する説明がありません'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('real help large text keyboard search detail and back', (
    t,
  ) async {
    final expected = FloatingHelpController.searchableItems().first;
    await open(t, textScale: 1.6);
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(t.view.resetViewInsets);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.enterText(find.byType(TextField), expected.label);
    await t.pumpAndSettle();
    final tile = find.widgetWithText(ListTile, expected.label);
    await t.scrollUntilVisible(
      tile,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(t.element(tile), alignment: 0);
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: tile, matching: find.text(expected.label)));
    await t.pumpAndSettle();
    expect(find.text('何ができる？'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.byTooltip('戻る').first);
    await t.pumpAndSettle();
    expect(
      t.widget<EditableText>(find.byType(EditableText)).controller.text,
      expected.label,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('adaptive opaque form still scrolls with keyboard', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetViewInsets);
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showTaskPage<void>(
                context: context,
                builder: (_) =>
                    const TaskPage(title: Text('Form'), content: _OpaqueForm()),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('last')),
      160,
      scrollable: find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.enterText(find.byKey(const ValueKey('last')), 'retained');
    expect(find.text('retained'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('explicit bounded opaque list owns finite viewport', (t) async {
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showTaskPage<void>(
                context: context,
                builder: (_) => TaskPageFrame(
                  bodyLayout: TaskPageBodyLayout.bounded,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: visible,
                    builder: (_, allowed, __) => allowed
                        ? Column(
                            children: [
                              const Text('List'),
                              Expanded(
                                child: ListView(
                                  children: const [Text('Scoped row')],
                                ),
                              ),
                            ],
                          )
                        : const Center(child: Text('Denied')),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    expect(find.text('Scoped row'), findsOneWidget);
    expect(t.takeException(), isNull);
    visible.value = false;
    await t.pumpAndSettle();
    expect(find.text('Scoped row'), findsNothing);
    expect(find.text('Denied'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

class _OpaqueForm extends StatelessWidget {
  const _OpaqueForm();
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 15; i++)
        TextField(decoration: InputDecoration(labelText: 'Field $i')),
      const TextField(key: ValueKey('last')),
    ],
  );
}

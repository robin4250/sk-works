import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/widgets/choice_wheel135.dart';

const items = [
  ChoiceWheelItem135(id: 'site:one', label: '現場 一'),
  ChoiceWheelItem135(id: 'route:two', label: '現場 二'),
  ChoiceWheelItem135(id: 'worker:three', label: '従業員 三'),
];
Future<void> host(
  WidgetTester t, {
  List<ChoiceWheelItem135> choices = items,
  String? initialId,
  String? confirmLabel,
  required void Function(String?) result,
  double scale = 1,
  EdgeInsets insets = EdgeInsets.zero,
}) async {
  await t.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale), viewInsets: insets),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              result(
                await showChoiceWheel135(
                  context,
                  title: '現場',
                  items: choices,
                  initialId: initialId,
                  confirmLabel: confirmLabel,
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

Future<void> confirm(WidgetTester t) async {
  await t.ensureVisible(find.byKey(const ValueKey('choice-wheel-confirm135')));
  await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    final before = SkoLanguageController.pack.value;
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
    addTearDown(() => SkoLanguageController.pack.value = before);
  });
  testWidgets('caller can explicitly label add without a second confirmation', (
    t,
  ) async {
    String? result;
    await host(
      t,
      choices: const [ChoiceWheelItem135(id: 'worker:one', label: 'Alice')],
      confirmLabel: '追加',
      result: (value) => result = value,
    );
    expect(find.text('追加'), findsOneWidget);
    expect(find.text('決定'), findsNothing);
    await confirm(t);
    expect(result, 'worker:one');
  });
  testWidgets('finger drag chooses opaque ID rather than label/index', (
    t,
  ) async {
    String? result;
    await host(t, initialId: 'route:two', result: (v) => result = v);
    final picker = t.widget<CupertinoPicker>(
      find.byKey(const ValueKey('choice-wheel135')),
    );
    await t.timedDrag(
      find.byKey(const ValueKey('choice-wheel135')),
      Offset(0, -picker.itemExtent),
      const Duration(seconds: 1),
    );
    await t.pumpAndSettle();
    await confirm(t);
    expect(result, 'worker:three');
  });
  testWidgets(
    'unchanged explicit choice preserves ID even with identical labels',
    (t) async {
      String? result;
      await host(
        t,
        choices: const [
          ChoiceWheelItem135(id: 'one', label: '同じ名前'),
          ChoiceWheelItem135(id: 'two', label: '同じ名前'),
        ],
        initialId: 'two',
        result: (v) => result = v,
      );
      await confirm(t);
      expect(result, 'two');
    },
  );
  testWidgets(
    'cancel and backdrop return null without changing original value',
    (t) async {
      String? result = 'before';
      await host(t, initialId: 'route:two', result: (v) => result = v);
      await t.tap(find.byKey(const ValueKey('choice-wheel-cancel135')));
      await t.pumpAndSettle();
      expect(result, isNull);
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.tapAt(const Offset(2, 2));
      await t.pumpAndSettle();
      expect(result, isNull);
    },
  );
  testWidgets(
    'empty list is safe; duplicates and invalid options rejected before showing route',
    (t) async {
      late BuildContext c;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              c = context;
              return const Scaffold();
            },
          ),
        ),
      );
      expect(
        await showChoiceWheel135(
          c,
          title: '現場',
          items: const [],
          initialId: 'old',
        ),
        isNull,
      );
      for (final choices in [
        const [
          ChoiceWheelItem135(id: 'a', label: 'A'),
          ChoiceWheelItem135(id: 'a', label: 'B'),
        ],
        const [ChoiceWheelItem135(id: ' ', label: 'A')],
        const [ChoiceWheelItem135(id: 'a', label: ' ')],
      ]) {
        await expectLater(
          showChoiceWheel135(c, title: '現場', items: choices),
          throwsArgumentError,
        );
      }
      await expectLater(
        showChoiceWheel135(c, title: '現場', items: items, initialId: 'missing'),
        throwsArgumentError,
      );
      expect(find.byType(CupertinoPicker), findsNothing);
    },
  );
  testWidgets('keyboard arrows choose and enter confirms; escape cancels', (
    t,
  ) async {
    String? result;
    await host(t, initialId: 'route:two', result: (v) => result = v);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(result, 'site:one');
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(result, isNull);
  });
  for (final english in [false, true]) {
    testWidgets(
      '320x568 scale1.6 keyboard inset long names readable language=$english',
      (t) async {
        t.view.physicalSize = const Size(320, 568);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          english ? 'en' : 'ja',
        );
        const name = 'すみだ建設株式会社 東京海上ビルディング 設備工事現場 とても長い現場名';
        String? result;
        await host(
          t,
          choices: const [ChoiceWheelItem135(id: 'long', label: name)],
          initialId: 'long',
          result: (v) => result = v,
          scale: 1.6,
          insets: const EdgeInsets.only(bottom: 180),
        );
        expect(
          t
              .widget<Text>(
                find.byKey(const ValueKey('choice-wheel-current135')),
              )
              .data,
          name,
        );
        final nameWidgets = t.widgetList<Text>(find.text(name));
        expect(nameWidgets.any((w) => w.maxLines == 2), isTrue);
        expect(find.text(english ? 'Cancel' : 'キャンセル'), findsOneWidget);
        expect(find.text(english ? 'Use selection' : '決定'), findsOneWidget);
        expect(t.takeException(), isNull);
        await confirm(t);
        expect(result, 'long');
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('popup uses local navigator and named settings', (t) async {
    final root = GlobalKey<NavigatorState>(),
        inner = GlobalKey<NavigatorState>();
    String? result;
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: root,
        home: Navigator(
          key: inner,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showChoiceWheel135(
                    context,
                    title: '現場',
                    items: items,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    expect(root.currentState!.canPop(), isFalse);
    expect(inner.currentState!.canPop(), isTrue);
    final context = t.element(find.byType(CupertinoPicker));
    expect(ModalRoute.of(context)!.settings.name, 'sko-choice-wheel135');
    await confirm(t);
    expect(result, 'site:one');
  });
  for (final overlay in [false, true]) {
    testWidgets(
      'removing owner closes only its wheel; unrelated overlay=$overlay',
      (t) async {
        final nav = GlobalKey<NavigatorState>();
        late MaterialPageRoute<void> owner;
        String? result = 'pending';
        await t.pumpWidget(
          MaterialApp(
            navigatorKey: nav,
            home: const Scaffold(body: Text('Home')),
          ),
        );
        owner = MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showChoiceWheel135(
                  context,
                  title: '現場',
                  items: items,
                );
              },
              child: const Text('Open'),
            ),
          ),
        );
        nav.currentState!.push(owner);
        await t.pumpAndSettle();
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        if (overlay) {
          nav.currentState!.push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('Unrelated screen')),
            ),
          );
          await t.pumpAndSettle();
        }
        nav.currentState!.removeRoute(owner);
        await t.pumpAndSettle();
        await t.pump(const Duration(milliseconds: 120));
        await t.pumpAndSettle();
        expect(find.byType(CupertinoPicker, skipOffstage: false), findsNothing);
        expect(
          find.text(overlay ? 'Unrelated screen' : 'Home'),
          findsOneWidget,
        );
        expect(result, isNull);
        expect(t.takeException(), isNull);
      },
    );
  }
}

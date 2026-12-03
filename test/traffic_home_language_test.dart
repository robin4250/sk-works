import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/traffic/traffic_home_card.dart';
import 'package:sk_works/features/traffic/traffic_link_policy.dart';
import 'package:sk_works/features/traffic/traffic_shortcut_store.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

const scope = TrafficShortcutScope(
  actorId: 'language-user',
  companyId: 'language-company',
);
const available = TrafficAvailability(
  nearestStation: true,
  trainTransfer: true,
  busStop: true,
);
Widget host(Widget child, double scale) => ValueListenableBuilder(
  valueListenable: SkoLanguageController.pack,
  builder: (_, pack, _) => MaterialApp(
    locale: Locale(pack.languageCode),
    supportedLocales: const [Locale('ja'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, page) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: page!,
    ),
    home: Scaffold(body: child),
  ),
);
Future<void> switchTo(WidgetTester tester, String code) async {
  await SkoLanguageController.setLanguage(code, saveCloud: false);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );
  for (final layout in [(320.0, 1.6), (360.0, 1.3), (768.0, 1.0)]) {
    testWidgets(
      'default traffic labels switch JA/EN without overflow at ${layout.$1}px ${layout.$2} text',
      (tester) async {
        tester.view.physicalSize = Size(layout.$1, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final opened = <Uri>[];
        final card = TrafficHomeCard(
          availability: available,
          shortcutScope: scope,
          canEditShortcuts: true,
          launcher: (uri) async {
            opened.add(uri);
            return true;
          },
        );
        await tester.pumpWidget(host(card, layout.$2));
        await tester.pumpAndSettle();
        for (final label in ['雨雲', 'その他①', 'その他②']) {
          expect(find.text(label), findsOneWidget);
        }
        final state = tester.state(find.byType(TrafficHomeCard));
        await switchTo(tester, 'en');
        expect(tester.state(find.byType(TrafficHomeCard)), same(state));
        for (final label in ['Rain radar', 'Other 1', 'Other 2']) {
          expect(find.text(label), findsOneWidget);
        }
        for (final label in ['雨雲', 'その他①', 'その他②']) {
          expect(find.text(label), findsNothing);
        }
        for (final key in [
          'traffic-home',
          'traffic-rain',
          'traffic-personal-shortcut',
          'traffic-personal-shortcut-2',
        ]) {
          final button = find.byKey(ValueKey(key));
          expect(button, findsOneWidget);
          expect(
            tester.getRect(button).height,
            closeTo(layout.$1 >= 600 ? 38.5 : 30.8, .1),
          );
          expect(tester.getRect(button).width, greaterThan(40));
        }
        expect(await DeviceTrafficShortcutStore(slot: 1).load(scope), isNull);
        expect(await DeviceTrafficShortcutStore(slot: 2).load(scope), isNull);
        expect(opened, isEmpty);
        await switchTo(tester, 'ja');
        for (final label in ['雨雲', 'その他①', 'その他②']) {
          expect(find.text(label), findsOneWidget);
        }
      },
    );
  }
  testWidgets(
    'custom labels matching dictionary keys keep exact stored Japanese names and URLs',
    (tester) async {
      final one = DeviceTrafficShortcutStore(slot: 1),
          two = DeviceTrafficShortcutStore(slot: 2);
      final customOne = TrafficShortcut.web(
            '雨雲',
            'https://example.com/custom?slot=1',
          )!,
          customTwo = TrafficShortcut.web(
            'その他②',
            'https://example.com/custom?slot=2',
          )!;
      await one.save(scope, customOne);
      await two.save(scope, customTwo);
      final opened = <Uri>[];
      await tester.pumpWidget(
        host(
          TrafficHomeCard(
            availability: available,
            shortcutScope: scope,
            canEditShortcuts: true,
            launcher: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
          1.3,
        ),
      );
      await tester.pumpAndSettle();
      await switchTo(tester, 'en');
      expect(find.text('Rain radar'), findsOneWidget);
      expect(find.text('雨雲'), findsOneWidget);
      expect(find.text('その他②'), findsOneWidget);
      expect(find.text('Other 1'), findsNothing);
      expect(find.text('Other 2'), findsNothing);
      for (final key in [
        'traffic-personal-shortcut',
        'traffic-personal-shortcut-2',
      ]) {
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
      }
      expect(opened, [customOne.uri, customTwo.uri]);
      expect((await one.load(scope))!.label, '雨雲');
      expect((await two.load(scope))!.label, 'その他②');
      expect((await one.load(scope))!.uri, customOne.uri);
      expect((await two.load(scope))!.uri, customTwo.uri);
      await switchTo(tester, 'ja');
      await switchTo(tester, 'en');
      expect(find.text('雨雲'), findsOneWidget);
      expect(find.text('その他②'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

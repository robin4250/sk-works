import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sk_works/international/transient_language_header141.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/international/core/language_pack.dart';
import 'package:sk_works/features/daily_reports/signature_capture_page.dart';
import 'package:sk_works/widgets/sko_orientation_policy.dart';

const header = ValueKey('sko-language-header141');

class StatefulBody extends StatefulWidget {
  const StatefulBody({super.key});
  @override
  State<StatefulBody> createState() => BodyState();
}

class BodyState extends State<StatefulBody> {
  int value = 0;
  @override
  Widget build(BuildContext c) => TextButton(
    key: const ValueKey('counter'),
    onPressed: () => setState(() => value++),
    child: Text('counter:$value'),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  Widget app(Widget child, {DateTime Function()? now, double scale = 1}) =>
      MaterialApp(
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: SkoTransientLanguageHeader141(now: now, child: w!),
        ),
        home: child,
      );
  final body = Scaffold(
    appBar: AppBar(title: const Text('Home')),
    body: const SizedBox.expand(key: ValueKey('body')),
  );
  testWidgets(
    'startup expands actual header then collapses at exactly5seconds',
    (t) async {
      await t.pumpWidget(app(body, now: t.binding.clock.now));
      final before = t.getTopLeft(find.byKey(const ValueKey('body'))).dy;
      expect(find.byKey(header), findsOneWidget);
      await t.pump(const Duration(milliseconds: 4999));
      expect(find.byKey(header), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1));
      expect(find.byKey(header), findsNothing);
      final after = t.getTopLeft(find.byKey(const ValueKey('body'))).dy;
      expect(before - after, greaterThanOrEqualTo(44));
      debugPrint(
        'HEADER_HEIGHT141 before=$before after=$after extra=${before - after}',
      );
    },
  );
  testWidgets('same language selection restarts five seconds', (t) async {
    await t.pumpWidget(app(body));
    await t.pump(const Duration(seconds: 4));
    await t.tap(find.byKey(const ValueKey('sko-header-language-ja-141')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 4999));
    expect(find.byKey(header), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1));
    expect(find.byKey(header), findsNothing);
  });
  testWidgets(
    'real language pack change reopens header but same language pack notification does not',
    (t) async {
      await t.pumpWidget(app(body));
      await t.pump(const Duration(seconds: 5));
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await t.pump();
      expect(find.byKey(header), findsOneWidget);
      await t.pump(const Duration(seconds: 4));
      SkoLanguageController.pack.value = const LanguagePack(
        languageCode: 'en',
        fallbackLanguageCode: 'ja',
        strings: {'test': 'test'},
      );
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(header), findsNothing);
    },
  );
  testWidgets(
    'repeated actual button changes restart from last successful selection',
    (t) async {
      await t.pumpWidget(app(body));
      await t.tap(find.byKey(const ValueKey('sko-header-language-en-141')));
      await t.pumpAndSettle();
      expect(SkoLanguageController.languageCode, 'en');
      await t.pump(const Duration(seconds: 4));
      await t.tap(find.byKey(const ValueKey('sko-header-language-ja-141')));
      await t.pumpAndSettle();
      expect(SkoLanguageController.languageCode, 'ja');
      await t.pump(const Duration(seconds: 4));
      expect(find.byKey(header), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(header), findsNothing);
    },
  );
  testWidgets(
    'route changes do not restart and stateful content survives collapse',
    (t) async {
      await t.pumpWidget(app(const Scaffold(body: StatefulBody())));
      await t.tap(find.byKey(const ValueKey('counter')));
      await t.pump();
      await t.pump(const Duration(seconds: 5));
      expect(find.text('counter:1'), findsOneWidget);
      final context = t.element(find.byType(StatefulBody));
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('next')),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(header), findsNothing);
      Navigator.of(t.element(find.text('next'))).pop();
      await t.pumpAndSettle();
      expect(find.text('counter:1'), findsOneWidget);
      expect(find.byKey(header), findsNothing);
    },
  );
  testWidgets('small screen and large text both labels fit without overflow', (
    t,
  ) async {
    t.view.physicalSize = const Size(280, 600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(app(body, scale: 3));
    expect(find.text('日本語'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pump(const Duration(seconds: 5));
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'background resume respects elapsed deadline instead of restarting',
    (t) async {
      var now = DateTime.utc(2026);
      await t.pumpWidget(app(body, now: () => now));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(seconds: 6));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      expect(find.byKey(header), findsNothing);
    },
  );
  testWidgets('dispose cancels timer and language listener', (t) async {
    await t.pumpWidget(app(body));
    await t.pumpWidget(const SizedBox());
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    SkoOrientationPolicy.signatureActive.value = true;
    SkoOrientationPolicy.signatureActive.value = false;
    await t.pump(const Duration(seconds: 10));
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'hidden header leaves fullscreen140 signature canvas geometry and drawing intact',
    (t) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        app(
          const SignatureCapturePage(
            initialSignerName: 'Synthetic',
            fullscreenOwnSignature140: true,
          ),
        ),
      );
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      final f = find.byKey(const ValueKey('signature-drawing-surface'));
      expect(f, findsOneWidget);
      final box = t.getRect(f);
      expect(box.width, greaterThan(400));
      expect(box.height, greaterThan(250));
      final g = await t.startGesture(box.topLeft + const Offset(40, 40));
      await g.moveBy(const Offset(80, 40));
      await g.up();
      await t.pump();
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'hidden shared header preserves fullscreen signature saved coordinates',
    (t) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      SignatureResult? saved;
      await t.pumpWidget(
        app(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                key: const ValueKey('open-signature'),
                onPressed: () async {
                  saved = await Navigator.of(context).push<SignatureResult>(
                    MaterialPageRoute(
                      builder: (_) => const SignatureCapturePage(
                        initialSignerName: 'Synthetic',
                        fullscreenOwnSignature140: true,
                      ),
                    ),
                  );
                },
                child: const Text('sign'),
              ),
            ),
          ),
        ),
      );
      await t.pump(const Duration(seconds: 5));
      await t.tap(find.byKey(const ValueKey('open-signature')));
      await t.pumpAndSettle();
      expect(find.byKey(header), findsNothing);
      final rect = t.getRect(
        find.byKey(const ValueKey('signature-drawing-surface')),
      );
      final g = await t.startGesture(rect.topLeft + const Offset(40, 40));
      await g.moveBy(const Offset(40, 10));
      await g.moveBy(const Offset(40, 30));
      await g.up();
      await t.pump();
      await t.tap(find.byKey(const ValueKey('signature-confirm-corner')));
      await t.pumpAndSettle();
      expect(saved, isNotNull);
      expect(saved!.canvasSize!.width, closeTo(rect.width, 2));
      expect(saved!.canvasSize!.height, closeTo(rect.height, 2));
      final end = saved!.strokes.last.last;
      expect(end.dx * saved!.canvasSize!.width, closeTo(120, 2));
      expect(end.dy * saved!.canvasSize!.height, closeTo(80, 2));
    },
  );
  testWidgets(
    'signature stays full-sized while startup deadline passes during ink',
    (t) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      SignatureResult? saved;
      await t.pumpWidget(
        app(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                key: const ValueKey('early-signature'),
                onPressed: () async {
                  saved = await Navigator.of(context).push<SignatureResult>(
                    MaterialPageRoute(
                      builder: (_) => const SignatureCapturePage(
                        initialSignerName: 'Synthetic',
                        fullscreenOwnSignature140: true,
                      ),
                    ),
                  );
                },
                child: const Text('sign'),
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(header), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('early-signature')));
      await t.pumpAndSettle();
      expect(find.byKey(header), findsNothing);
      final f = find.byKey(const ValueKey('signature-drawing-surface'));
      final before = t.getRect(f);
      final g = await t.startGesture(before.topLeft + const Offset(40, 40));
      await g.moveBy(const Offset(40, 10));
      await t.pump(const Duration(seconds: 5));
      expect(t.getRect(f), before);
      await g.moveBy(const Offset(40, 30));
      await g.up();
      await t.pump();
      await t.tap(find.byKey(const ValueKey('signature-confirm-corner')));
      await t.pumpAndSettle();
      expect(saved, isNotNull);
      expect(
        saved!.strokes.last.last.dx * saved!.canvasSize!.width,
        closeTo(120, 2),
      );
      expect(
        saved!.strokes.last.last.dy * saved!.canvasSize!.height,
        closeTo(80, 2),
      );
      expect(find.byKey(header), findsNothing);
    },
  );
}

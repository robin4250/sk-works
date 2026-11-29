import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/form_signature_pad105.dart';

void main() {
  setUpAll(() async {
    for (final entry in {
      'SkoWebUI': 'assets/fonts/web-ui/NotoSansJP-Regular.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      final loader = FontLoader(entry.key)
        ..addFont(rootBundle.load(entry.value));
      await loader.load();
    }
  });
  Future<void> open(
    WidgetTester t, {
    bool penOnly = true,
    void Function(FormInk105?)? done,
  }) async {
    t.view.physicalSize = const Size(1024, 1366);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.binding.setSurfaceSize(const Size(1024, 1366));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'SkoWebUI'),
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                final result = await Navigator.of(context).push<FormInk105>(
                  MaterialPageRoute(
                    builder: (_) => RepaintBoundary(
                      key: const ValueKey('signature-qa-boundary115'),
                      child: FormSignaturePad105(
                        name: '動作確認専用',
                        penOnly: penOnly,
                      ),
                    ),
                  ),
                );
                done?.call(result);
              },
              child: const Text('テスト開始'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('テスト開始'));
    await t.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester t) async {
    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    final save = find.text('登録');
    await t.ensureVisible(save);
    await t.tap(save);
    await t.pumpAndSettle();
  }

  testWidgets('blank input cannot produce a saved signature', (t) async {
    await open(t);
    await confirm(t);
    expect(find.text('内容の確認にチェックし、氏名を大きめに署名してください。'), findsOneWidget);
    expect(find.byType(FormSignaturePad105), findsOneWidget);
  });
  testWidgets('company pen mode rejects touch handwriting', (t) async {
    await open(t);
    final origin = t.getTopLeft(
      find.byKey(const ValueKey('form-signature-canvas105')),
    );
    final g = await t.startGesture(
      origin + const Offset(30, 30),
      kind: PointerDeviceKind.touch,
    );
    for (var i = 1; i < 18; i++) {
      await g.moveTo(origin + Offset(30 + i * 14, 40 + (i % 2) * 60));
      await t.pump();
    }
    await g.up();
    await t.pump();
    await confirm(t);
    expect(find.byType(FormSignaturePad105), findsOneWidget);
    expect(find.text('内容の確認にチェックし、氏名を大きめに署名してください。'), findsOneWidget);
  });
  testWidgets(
    'fresh pen stroke ignores palm and exports a sharp 3600x1200 image',
    (t) async {
      FormInk105? result;
      await open(
        t,
        done: (v) {
          result = v;
        },
      );
      final origin = t.getTopLeft(
        find.byKey(const ValueKey('form-signature-canvas105')),
      );
      final pen = await t.startGesture(
        origin + const Offset(30, 30),
        kind: PointerDeviceKind.stylus,
        pointer: 1,
      );
      final palm = await t.startGesture(
        origin + const Offset(400, 100),
        kind: PointerDeviceKind.touch,
        pointer: 9,
      );
      for (var i = 1; i < 18; i++) {
        await pen.moveTo(origin + Offset(30 + i * 14, 40 + (i % 2) * 60));
        await t.pump();
      }
      await palm.moveTo(origin + const Offset(500, 160));
      await palm.up();
      await pen.up();
      await t.pumpAndSettle();
      await t.tap(find.byType(CheckboxListTile));
      await t.pump();
      final save = find.text('登録');
      await t.ensureVisible(save);
      await t.runAsync(() async {
        await t.tap(save);
      });
      for (var i = 0; i < 50 && result == null; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 20));
      }
      await t.pumpAndSettle();
      expect(find.text('内容の確認にチェックし、氏名を大きめに署名してください。'), findsNothing);
      expect(result, isNotNull);
      expect(result!.strokes.length, 1);
      final size = await t.runAsync(() async {
        final codec = await ui.instantiateImageCodec(result!.png);
        final frame = await codec.getNextFrame();
        final pixels = await frame.image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        var rightHalfWhite = true;
        // Test ink is entirely at the left. A rendered name guide would leave
        // gray pixels in the right half if it leaked into the exported PNG.
        for (var y = 0; y < frame.image.height; y += 8) {
          for (var x = 1800; x < frame.image.width; x += 8) {
            final offset = (y * frame.image.width + x) * 4;
            if (pixels!.getUint8(offset) != 255 ||
                pixels.getUint8(offset + 1) != 255 ||
                pixels.getUint8(offset + 2) != 255) {
              rightHalfWhite = false;
            }
          }
        }
        final size = (frame.image.width, frame.image.height, rightHalfWhite);
        frame.image.dispose();
        codec.dispose();
        return size;
      });
      expect(size, (3600, 1200, true));
    },
  );
  testWidgets(
    'rotation cancels the active stroke and retains prior completed strokes',
    (t) async {
      FormInk105? result;
      await open(t, done: (value) => result = value);
      var origin = t.getTopLeft(
        find.byKey(const ValueKey('form-signature-canvas105')),
      );
      final completed = await t.startGesture(
        origin + const Offset(30, 30),
        kind: PointerDeviceKind.stylus,
        pointer: 1,
      );
      for (var i = 1; i < 18; i++) {
        await completed.moveTo(origin + Offset(30 + i * 14, 40 + (i % 2) * 60));
        await t.pump();
      }
      await completed.up();
      await t.pump();
      final active = await t.startGesture(
        origin + const Offset(100, 30),
        kind: PointerDeviceKind.stylus,
        pointer: 2,
      );
      await active.moveTo(origin + const Offset(200, 90));
      await t.pump();
      t.view.physicalSize = const Size(1366, 1024);
      await t.binding.setSurfaceSize(const Size(1366, 1024));
      await t.pumpAndSettle();
      expect(find.textContaining('書きかけの線を取り消しました'), findsOneWidget);
      origin = t.getTopLeft(
        find.byKey(const ValueKey('form-signature-canvas105')),
      );
      await active.moveTo(origin + const Offset(300, 100));
      await active.up();
      await t.pump();
      await t.tap(find.byType(CheckboxListTile));
      await t.pump();
      final save = find.text('登録');
      await t.ensureVisible(save);
      await t.runAsync(() async {
        await t.tap(save);
      });
      for (var i = 0; i < 50 && result == null; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 20));
      }
      await t.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.strokes, hasLength(1));
      expect(result!.strokes.single, hasLength(18));
    },
  );
  testWidgets(
    'portrait tablet places registration and controls above the 3 to 1 frame with blank lower palm rest',
    (t) async {
      await open(t);
      final canvas = find.byKey(const ValueKey('form-signature-canvas105'));
      final frame = t.getRect(canvas);
      final palm = find.byKey(const ValueKey('signature-palm-rest115'));
      final rest = t.getRect(palm);
      expect(frame.width / frame.height, closeTo(3, .001));
      expect(frame.bottom, lessThanOrEqualTo(683));
      expect(rest.top, closeTo(683, 1));
      expect(
        t
            .getRect(find.byKey(const ValueKey('signature-register-top115')))
            .bottom,
        lessThan(frame.top),
      );
      expect(
        t.getRect(find.byType(CheckboxListTile)).bottom,
        lessThanOrEqualTo(frame.top),
      );
      expect(t.getRect(find.text('書き直す')).bottom, lessThan(frame.top));
      expect(find.byType(Scrollable), findsNothing);
      expect(
        find.descendant(of: palm, matching: find.byType(ButtonStyleButton)),
        findsNothing,
      );
      expect(
        find.descendant(of: palm, matching: find.byType(CheckboxListTile)),
        findsNothing,
      );

      final boundary = t.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('signature-qa-boundary115')),
      );
      await t.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        expect((image.width, image.height), (1024, 1366));
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final qa = Directory('${Directory.current.parent.path}/qa');
        await qa.create(recursive: true);
        await File(
          '${qa.path}/portrait-sign115.png',
        ).writeAsBytes(png!.buffer.asUint8List());
      });
    },
  );
  testWidgets('palm-rest touch and pen gestures neither scroll nor add ink', (
    t,
  ) async {
    await open(t);
    final before = t.getRect(
      find.byKey(const ValueKey('form-signature-canvas105')),
    );
    final rest = t.getRect(
      find.byKey(const ValueKey('signature-palm-rest115')),
    );
    for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.stylus]) {
      final gesture = await t.startGesture(
        rest.center - const Offset(100, 100),
        kind: kind,
      );
      for (var i = 0; i < 18; i++) {
        await gesture.moveTo(rest.center + Offset(i * 4, (i % 2) * 60));
        await t.pump();
      }
      await gesture.up();
      await t.pumpAndSettle();
    }
    expect(
      t.getRect(find.byKey(const ValueKey('form-signature-canvas105'))),
      before,
    );
    await confirm(t);
    expect(find.text('内容の確認にチェックし、氏名を大きめに署名してください。'), findsOneWidget);
    expect(find.byType(FormSignaturePad105), findsOneWidget);
  });
  testWidgets('provisional fallback retains its existing standard layout', (
    t,
  ) async {
    await open(t, penOnly: false);
    expect(find.byKey(const ValueKey('signature-palm-rest115')), findsNothing);
    expect(find.text('仮サインを保存内容に使う'), findsOneWidget);
    expect(find.text('登録'), findsNothing);
  });
  testWidgets('faint name guide is display only and clears at first pen down', (
    t,
  ) async {
    await open(t);
    final example = find.byKey(const ValueKey('signature-example115'));
    expect(find.text('動作確認専用'), findsOneWidget);
    expect(example, findsOneWidget);
    final style = t.widget<Text>(example).style!;
    expect(style.fontWeight, FontWeight.w300);
    expect(style.color, const Color(0xffcbd5e1));
    final origin = t.getTopLeft(
      find.byKey(const ValueKey('form-signature-canvas105')),
    );
    final pen = await t.startGesture(
      origin + const Offset(30, 30),
      kind: PointerDeviceKind.stylus,
    );
    await t.pump();
    expect(example, findsNothing);
    for (var i = 1; i < 18; i++) {
      await pen.moveTo(origin + Offset(30 + i * 14, 40 + (i % 2) * 60));
      await t.pump();
    }
    await pen.up();
    await t.pumpAndSettle();
    expect(example, findsNothing);
    await t.tap(find.text('書き直す'));
    await t.pumpAndSettle();
    expect(example, findsOneWidget);
    await confirm(t);
    expect(find.byType(FormSignaturePad105), findsOneWidget);
    expect(find.text('内容の確認にチェックし、氏名を大きめに署名してください。'), findsOneWidget);
  });
}

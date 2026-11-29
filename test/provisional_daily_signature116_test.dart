import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/daily_reports/signature_capture_page.dart';
import 'package:sk_works/features/people/provisional_daily_signature116.dart';

SignatureResult ink({
  Size size = const Size(600, 200),
  String name = '動作確認専用',
}) => SignatureResult(
  signerName: name,
  canvasSize: size,
  strokes: [List.generate(18, (i) => Offset(.1 + i * .04, i.isEven ? .2 : .6))],
);
void main() {
  testWidgets(
    'phone provisional reuses daily report rotated guide and landscape canvas',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(home: provisionalDailySignatureScreen116('動作確認専用')),
      );
      await t.pumpAndSettle();
      expect(find.byType(SignatureCapturePage), findsOneWidget);
      expect(
        find.byKey(const ValueKey('signature-orientation-guide')),
        findsOneWidget,
      );
      final rotated = t.widget<RotatedBox>(
        find.byKey(const ValueKey('signature-orientation-turn-guide')),
      );
      expect(rotated.quarterTurns, 1);
      expect(
        find.byKey(const ValueKey('signature-drawing-surface')),
        findsNothing,
      );
      t.view.physicalSize = const Size(844, 390);
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('signature-drawing-surface')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('signature-confirm-rail')),
        findsOneWidget,
      );
      expect(find.text('仮サインを確定'), findsOneWidget);
    },
  );
  testWidgets('faint example disappears at drawing and never becomes ink', (
    t,
  ) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(home: provisionalDailySignatureScreen116('動作確認専用')),
    );
    await t.pumpAndSettle();
    final hint = find.byKey(const ValueKey('signature-example-guide'));
    expect(hint, findsOneWidget);
    expect(t.widget<Text>(hint).style!.color!.a, lessThan(.5));
    final painters = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is SignaturePainter,
    );
    expect(
      (t.widget<CustomPaint>(painters).painter as SignaturePainter).strokes,
      isEmpty,
    );
    final surface = find.byKey(const ValueKey('signature-drawing-surface'));
    await t.dragFrom(t.getCenter(surface), const Offset(100, 30));
    await t.pump();
    expect(hint, findsNothing);
    expect(
      (t.widget<CustomPaint>(painters).painter as SignaturePainter).strokes,
      isNotEmpty,
    );
    await t.tap(find.text('消去'));
    await t.pump();
    expect(hint, findsOneWidget);
    expect(
      (t.widget<CustomPaint>(painters).painter as SignaturePainter).strokes,
      isEmpty,
    );
  });
  test('canonical geometry keeps original 3:1 handwriting unchanged', () {
    final result = ink();
    final converted = dailyProvisionalStrokes116(
      result,
      expectedSigner: '動作確認専用',
    );
    for (var i = 0; i < result.strokes.single.length; i++) {
      expect(
        converted.single[i].dx,
        closeTo(result.strokes.single[i].dx, 1e-12),
      );
      expect(
        converted.single[i].dy,
        closeTo(result.strokes.single[i].dy, 1e-12),
      );
    }
  });
  test(
    'different daily canvas aspect fits rather than stretching handwriting',
    () {
      final result = ink(size: const Size(400, 400));
      final converted = dailyProvisionalStrokes116(
        result,
        expectedSigner: '動作確認専用',
      );
      for (var i = 0; i < result.strokes.single.length; i++) {
        expect(
          converted.single[i].dx,
          closeTo(1 / 3 + result.strokes.single[i].dx / 3, 1e-9),
        );
        expect(converted.single[i].dy, result.strokes.single[i].dy);
      }
    },
  );
  test(
    'a different entered name cannot replace the linked employee identity',
    () {
      expect(
        () => dailyProvisionalStrokes116(
          ink(name: '別人'),
          expectedSigner: '動作確認専用',
        ),
        throwsFormatException,
      );
    },
  );
  test('isolated pointer taps never become a fabricated signature', () {
    const result = SignatureResult(
      signerName: '動作確認専用',
      canvasSize: Size(600, 200),
      strokes: [
        [Offset(.1, .1)],
        [Offset(.8, .8)],
      ],
    );
    expect(
      () => dailyProvisionalStrokes116(result, expectedSigner: '動作確認専用'),
      throwsFormatException,
    );
  });
  testWidgets('daily provisional exports sharp 3600 by1200 PNG', (t) async {
    final result = await t.runAsync(
      () => dailyProvisionalInk116(ink(), expectedSigner: '動作確認専用'),
    );
    expect(result, isNotNull);
    final size = await t.runAsync(() async {
      final codec = await ui.instantiateImageCodec(result!.png);
      final frame = await codec.getNextFrame();
      final size = (frame.image.width, frame.image.height);
      frame.image.dispose();
      codec.dispose();
      return size;
    });
    expect(size, (3600, 1200));
  });
}

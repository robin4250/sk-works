import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/daily_reports/personal_report_signature_store133.dart';
import 'package:sk_works/features/daily_reports/signature_capture_page.dart';
import 'package:sk_works/features/profile/profile_signature_card139.dart';
import 'profile_signature139_test.dart' show Access;

const ink = [
  [Offset(.1, .2), Offset(.9, .8)],
];
void main() {
  for (final width in [320.0, 390.0, 1024.0]) {
    for (final source in <Size?>[
      const Size(1200, 180),
      const Size(780, 260),
      const Size(200, 600),
      null,
    ]) {
      testWidgets('saved canvas geometry $width $source', (t) async {
        final size = source ?? const Size(400, 120);
        t.view.physicalSize = const Size(1200, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            home: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: SignaturePreview(
                  strokes: ink,
                  canvasSize: source,
                  height: 84,
                  preserveCanvasAspect: true,
                ),
              ),
            ),
          ),
        );
        final f = find.descendant(
          of: find.byType(SignaturePreview),
          matching: find.byType(CustomPaint),
        );
        final actual = t.getSize(f);
        expect(
          actual.height,
          closeTo((width * size.height / size.width).clamp(0, 84) - 2, .001),
        );
        final painter = t.widget<CustomPaint>(f).painter! as SignaturePainter;
        expect(painter.fitInk, isFalse);
        await t.runAsync(() async {
          final recorder = ui.PictureRecorder();
          painter.paint(Canvas(recorder), actual);
          final picture = recorder.endRecording();
          final image = await picture.toImage(
            actual.width.ceil(),
            actual.height.ceil(),
          );
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          var l = image.width, r = -1, top = image.height, b = -1;
          for (var y = 0; y < image.height; y++) {
            for (var x = 0; x < image.width; x++) {
              if (bytes.getUint8((y * image.width + x) * 4 + 3) > 0) {
                if (x < l) l = x;
                if (x > r) r = x;
                if (y < top) top = y;
                if (y > b) b = y;
              }
            }
          }
          final sx = actual.width / size.width,
              sy = actual.height / size.height,
              scale = sx < sy ? sx : sy;
          final ox = (actual.width - size.width * scale) / 2,
              oy = (actual.height - size.height * scale) / 2;
          expect(l, closeTo(ox + .1 * size.width * scale, 2.5));
          expect(r, closeTo(ox + .9 * size.width * scale, 2.5));
          expect(top, closeTo(oy + .2 * size.height * scale, 2.5));
          expect(b, closeTo(oy + .8 * size.height * scale, 2.5));
          expect(l, greaterThan(0));
          expect(r, lessThan(image.width - 1));
          expect(top, greaterThan(0));
          expect(b, lessThan(image.height - 1));
          image.dispose();
          picture.dispose();
        });
        expect(t.takeException(), isNull);
      });
    }
  }
  testWidgets('profile keeps saved JSON and preview tap re-registers', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = PersonalReportSignatureStore133(
      await SharedPreferences.getInstance(),
    );
    const sign = SignatureResult(
      signerName: '本人',
      canvasSize: Size(1200, 180),
      strokes: ink,
    );
    await store.save(
      actor: 'actor',
      company: 'company',
      name: '本人',
      signature: sign,
    );
    final before = jsonEncode(sign.toJson());
    final access = Access();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileSignatureCard139(access: access),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final preview = t.widget<SignaturePreview>(find.byType(SignaturePreview));
    expect(preview.preserveCanvasAspect, isTrue);
    expect(preview.canvasSize, sign.canvasSize);
    expect(
      jsonEncode(
        store.read(actor: 'actor', company: 'company', name: '本人')!.toJson(),
      ),
      before,
    );
    await t.tap(find.byKey(const ValueKey('profile-signature-preview139')));
    await t.pumpAndSettle();
    expect(find.byType(SignatureCapturePage), findsOneWidget);
    expect(
      jsonEncode(
        store.read(actor: 'actor', company: 'company', name: '本人')!.toJson(),
      ),
      before,
    );
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    await access.events.close();
  });
  testWidgets('other callers keep ink fit and fixed height', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Align(
          child: SizedBox(
            width: 320,
            child: SignaturePreview(strokes: ink, height: 84),
          ),
        ),
      ),
    );
    final f = find.descendant(
      of: find.byType(SignaturePreview),
      matching: find.byType(CustomPaint),
    );
    expect(
      (t.widget<CustomPaint>(f).painter! as SignaturePainter).fitInk,
      isTrue,
    );
    expect(t.getSize(f).height, 82);
  });
}

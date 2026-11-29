import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../daily_reports/signature_capture_page.dart';
import 'form_signature_pad105.dart';

/// Reuse the actual daily-report screen, including its rotated portrait guide,
/// landscape drawing surface, name keyboard handling and confirmation control.
Widget provisionalDailySignatureScreen116(String name) => SignatureCapturePage(
  title: '書類確認・仮サイン',
  signerLabel: '本人氏名',
  submitLabel: '仮サインを確定',
  initialSignerName: name,
  exampleSignerName: '山田 太郎',
);

/// Fit actual daily-report capture coordinates into the existing 3:1 storage
/// geometry without stretching handwriting or joining isolated pointer taps.
List<List<Offset>> dailyProvisionalStrokes116(
  SignatureResult result, {
  required String expectedSigner,
}) {
  final source = result.canvasSize;
  if (result.signerName.trim() != expectedSigner.trim() ||
      expectedSigner.trim().isEmpty) {
    throw const FormatException('保存済みの本人氏名を確認して仮サインしてください。');
  }
  if (source == null ||
      !source.width.isFinite ||
      !source.height.isFinite ||
      source.width <= 0 ||
      source.height <= 0 ||
      !result.hasDrawableInk) {
    throw const FormatException('日報と同じ枠に、氏名を大きめに書いてください。');
  }
  const target = Size(3600, 1200);
  final fitted = applyBoxFit(BoxFit.contain, source, target).destination;
  final origin = Offset(
    (target.width - fitted.width) / 2,
    (target.height - fitted.height) / 2,
  );
  final strokes = <List<Offset>>[];
  for (final stroke in result.strokes) {
    if (!signatureHasDrawableInk([stroke], canvasSize: source)) continue;
    strokes.add([
      for (final point in stroke)
        Offset(
          (origin.dx + point.dx * fitted.width) / target.width,
          (origin.dy + point.dy * fitted.height) / target.height,
        ),
    ]);
  }
  final points = strokes.expand((s) => s).toList();
  if (points.length < 12 ||
      strokes.length > 256 ||
      points.length > 20000 ||
      strokes.any((s) => s.length > 4096)) {
    throw const FormatException('氏名全体を、少し大きめに仮サインしてください。');
  }
  final bounds = Rect.fromLTRB(
    points.map((p) => p.dx).reduce((a, b) => a < b ? a : b),
    points.map((p) => p.dy).reduce((a, b) => a < b ? a : b),
    points.map((p) => p.dx).reduce((a, b) => a > b ? a : b),
    points.map((p) => p.dy).reduce((a, b) => a > b ? a : b),
  );
  if (bounds.width < .035 || bounds.height < .025) {
    throw const FormatException('氏名全体を、少し大きめに仮サインしてください。');
  }
  return List.unmodifiable(strokes.map(List<Offset>.unmodifiable));
}

Future<FormInk105> dailyProvisionalInk116(
  SignatureResult result, {
  required String expectedSigner,
}) async {
  final strokes = dailyProvisionalStrokes116(
    result,
    expectedSigner: expectedSigner,
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(Colors.white, BlendMode.src);
  const width = 3600.0, height = 1200.0;
  final paint = Paint()
    ..color = Colors.black
    ..strokeWidth = 8
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  for (final stroke in strokes) {
    final path = Path()
      ..moveTo(stroke.first.dx * width, stroke.first.dy * height);
    for (final point in stroke.skip(1)) {
      path.lineTo(point.dx * width, point.dy * height);
    }
    canvas.drawPath(path, paint);
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(3600, 1200);
  picture.dispose();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Provisional PNG unavailable');
    return FormInk105(
      strokes,
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } finally {
    image.dispose();
  }
}

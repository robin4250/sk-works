import 'dart:math' as math;
import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// Unit-square to paper quadrilateral homography. Executes off the UI isolate.
Uint8List rectifyScan129(Map<String, dynamic> input) {
  final image = img.decodeImage(input['bytes'] as Uint8List);
  if (image == null) throw const FormatException('Invalid image');
  final c = (input['corners'] as List)
      .map((p) => (p as List).map((v) => (v as num).toDouble()).toList())
      .toList();
  if (c.length != 4 ||
      c.any(
        (p) => p.length != 2 || p.any((v) => !v.isFinite || v < 0 || v > 1),
      )) {
    throw const FormatException('Invalid corners');
  }
  for (var i = 0; i < 4; i++) {
    final p = c[i], q = c[(i + 1) % 4], r = c[(i + 2) % 4];
    if ((q[0] - p[0]) * (r[1] - q[1]) - (q[1] - p[1]) * (r[0] - q[0]) <= .001) {
      throw const FormatException('Crossed corners');
    }
  }
  final x = c.map((p) => p[0] * (image.width - 1)).toList();
  final y = c.map((p) => p[1] * (image.height - 1)).toList();
  double distance(int a, int b) =>
      math.sqrt(math.pow(x[a] - x[b], 2) + math.pow(y[a] - y[b], 2));
  var w = math.max(distance(0, 1), distance(3, 2)),
      h = math.max(distance(0, 3), distance(1, 2));
  if (w < 32 || h < 32) throw const FormatException('Paper too small');
  final scale = math.min(1.0, 2200 / math.max(w, h));
  final width = (w * scale).round(), height = (h * scale).round();
  final dx1 = x[1] - x[2], dx2 = x[3] - x[2], dx3 = x[0] - x[1] + x[2] - x[3];
  final dy1 = y[1] - y[2], dy2 = y[3] - y[2], dy3 = y[0] - y[1] + y[2] - y[3];
  double g = 0, hp = 0;
  if (dx3.abs() + dy3.abs() > 1e-8) {
    final den = dx1 * dy2 - dx2 * dy1;
    if (den.abs() < 1e-8) throw const FormatException('Degenerate paper');
    g = (dx3 * dy2 - dx2 * dy3) / den;
    hp = (dx1 * dy3 - dx3 * dy1) / den;
  }
  final a = x[1] - x[0] + g * x[1], b = x[3] - x[0] + hp * x[3];
  final d = y[1] - y[0] + g * y[1], e = y[3] - y[0] + hp * y[3];
  final output = img.Image(width: width, height: height);
  for (var row = 0; row < height; row++) {
    final v = row / (height - 1);
    for (var col = 0; col < width; col++) {
      final u = col / (width - 1), den = g * u + hp * v + 1;
      if (den.abs() < 1e-8) throw const FormatException('Invalid perspective');
      final sx = ((a * u + b * v + x[0]) / den)
          .clamp(0, image.width - 1)
          .toDouble();
      final sy = ((d * u + e * v + y[0]) / den)
          .clamp(0, image.height - 1)
          .toDouble();
      output.setPixel(
        col,
        row,
        image.getPixelInterpolate(
          sx,
          sy,
          interpolation: img.Interpolation.linear,
        ),
      );
    }
  }
  return Uint8List.fromList(img.encodeJpg(output, quality: 88));
}

import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Only newly drawn ink passes here. Stored signatures are never rewritten.
/// Keeps pen lifts, endpoints and bends within two logical pixels.
List<List<Offset>> compactNewSignatureInk139(
  List<List<Offset>> strokes,
  Size canvas, {
  double tolerance = 2,
}) {
  if (!canvas.width.isFinite ||
      !canvas.height.isFinite ||
      canvas.width <= 0 ||
      canvas.height <= 0 ||
      !tolerance.isFinite ||
      tolerance <= 0) {
    return [for (final stroke in strokes) List<Offset>.of(stroke)];
  }
  Offset pixel(Offset p) => Offset(p.dx * canvas.width, p.dy * canvas.height);
  double distanceSquared(Offset point, Offset start, Offset end) {
    final direction = end - start;
    final length = direction.distanceSquared;
    if (length == 0) return (point - start).distanceSquared;
    final t =
        (((point - start).dx * direction.dx +
                    (point - start).dy * direction.dy) /
                length)
            .clamp(0.0, 1.0);
    return (point - (start + direction * t)).distanceSquared;
  }

  final result = <List<Offset>>[];
  for (final stroke in strokes) {
    if (stroke.length < 3 ||
        stroke.any(
          (p) =>
              !p.dx.isFinite ||
              !p.dy.isFinite ||
              p.dx < 0 ||
              p.dx > 1 ||
              p.dy < 0 ||
              p.dy > 1,
        )) {
      result.add(List<Offset>.of(stroke));
      continue;
    }
    final points = stroke.map(pixel).toList(growable: false);
    final keep = <int>{0, stroke.length - 1};
    final stack = <(int, int)>[(0, stroke.length - 1)];
    // Limit quadratic work on deliberately dense zigzags. Unprocessed ranges
    // retain their original points, rather than losing genuine handwriting.
    var budget = math.max(4096, stroke.length * 32);
    while (stack.isNotEmpty) {
      final (first, last) = stack.removeLast();
      if (budget < last - first) {
        for (var i = first; i <= last; i++) {
          keep.add(i);
        }
        continue;
      }
      budget -= last - first;
      var furthest = -1;
      var maximum = tolerance * tolerance;
      for (var i = first + 1; i < last; i++) {
        final distance = distanceSquared(
          points[i],
          points[first],
          points[last],
        );
        if (distance > maximum) {
          maximum = distance;
          furthest = i;
        }
      }
      if (furthest >= 0) {
        keep.add(furthest);
        stack.add((first, furthest));
        stack.add((furthest, last));
      }
    }
    final indices = keep.toList()..sort();
    result.add([
      for (final index in indices)
        if (index == 0 || index == stroke.length - 1)
          stroke[index]
        else
          Offset(
            double.parse(stroke[index].dx.toStringAsFixed(5)),
            double.parse(stroke[index].dy.toStringAsFixed(5)),
          ),
    ]);
  }
  return result;
}

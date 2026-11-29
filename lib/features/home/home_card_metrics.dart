import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Geometry shared by home cards and their menu presentation.
/// The user's column count is retained on every device.
class HomeCardMetrics {
  HomeCardMetrics({
    required double availableWidth,
    required int columns,
    required TextScaler textScaler,
  }) {
    final count = columns.clamp(1, 4);
    compact = count >= 3;
    twoColumns = count == 2;
    fourColumns = count == 4;
    final wide = availableWidth >= 600;
    // Keep four square cards readable without making a desktop row enormous.
    gridWidth = fourColumns ? math.min(availableWidth, 670.0) : availableWidth;
    tileWidth = math.max(1, (gridWidth - (count - 1) * 10) / count);
    labelFontSize = switch (count) {
      1 => 16,
      2 => 14,
      3 => wide ? 14 : 12.5,
      _ => wide ? 13 : 10.5,
    };
    maxLabelLines = compact ? 3 : 2;
    final iconHeight = fourColumns ? 24.0 : (compact ? 32.0 : 40.0);
    // Reserve enough vertical room for larger accessibility text and both frames.
    final labelHeight = textScaler.scale(labelFontSize) * 1.15 * maxLabelLines;
    final minimum = count == 2
        ? iconHeight + 6 + labelHeight + 28
        : compact
        ? iconHeight + (fourColumns ? 4 : 6) + labelHeight + 22
        : math.max(iconHeight, labelHeight) + 28;
    final ratio = switch (count) {
      1 => 4.2,
      2 => 1.55,
      3 => 1.12,
      _ => 1.05,
    };
    final desktopHeight = switch (count) {
      1 => 96.0,
      2 => 112.0,
      3 => 128.0,
      _ => 120.0,
    };
    // Four columns are square even on narrow phones and desktop browsers.
    // Their contents adapt inside the square instead of stretching the row.
    height = fourColumns
        ? tileWidth
        : math.max(minimum, wide ? desktopHeight : tileWidth / ratio);
  }

  late final bool compact;
  late final bool fourColumns;
  late final bool twoColumns;
  late final double gridWidth;
  late final double tileWidth;
  late final double height;
  late final double labelFontSize;
  late final int maxLabelLines;

  TextStyle get labelStyle => TextStyle(
    fontWeight: FontWeight.w900,
    fontSize: labelFontSize,
    height: 1.15,
  );

  TextStyle get menuLabelStyle =>
      labelStyle.copyWith(fontSize: math.max(13, labelFontSize));
}

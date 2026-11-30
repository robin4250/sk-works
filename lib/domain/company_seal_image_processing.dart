import 'dart:math' as math;
import 'dart:typed_data';

/// Session-local working copy. Editing never mutates the input image.
class SealRgbaImage {
  SealRgbaImage({
    required this.width,
    required this.height,
    required Uint8List pixels,
  }) : _pixels = Uint8List.fromList(pixels) {
    if (width < 1 ||
        height < 1 ||
        width > maxDimension ||
        height > maxDimension ||
        width * height > maxPixels ||
        pixels.length != width * height * 4) {
      throw const FormatException('画像の大きさを確認できません。');
    }
  }
  static const maxDimension = 2048;
  static const maxPixels = 2048 * 2048;
  final int width, height;
  final Uint8List _pixels;
  Uint8List get pixels => _pixels.asUnmodifiableView();
}

class SealPixelCrop {
  const SealPixelCrop(this.left, this.top, this.right, this.bottom);
  final int left, top, right, bottom;
  int get width => right - left;
  int get height => bottom - top;
  factory SealPixelCrop.full(SealRgbaImage image) =>
      SealPixelCrop(0, 0, image.width, image.height);
  void validate(SealRgbaImage image) {
    if (left < 0 ||
        top < 0 ||
        right > image.width ||
        bottom > image.height ||
        width < 2 ||
        height < 2) {
      throw const FormatException('印影を囲む範囲を選択してください。');
    }
  }
}

class SealImageOptions {
  const SealImageOptions({
    this.removeWhite = true,
    this.whiteFloor = 245,
    this.preservePaleRed = true,
    this.trimTransparent = true,
  });
  final bool removeWhite, preservePaleRed, trimTransparent;
  final int whiteFloor;
}

/// Crops user-selected pixels, removes paper white by alpha matting, and pads
/// proportionally to one fixed 1024px square. Document pt/mm boxes are unchanged.
/// Pale red is never threshold-deleted by default; area resampling preserves
/// subpixel ink coverage instead of selecting a single source pixel.
SealRgbaImage prepareCompanySealImage(
  SealRgbaImage image,
  SealPixelCrop crop, {
  SealImageOptions options = const SealImageOptions(),
}) {
  crop.validate(image);
  if (options.whiteFloor < 180 || options.whiteFloor > 255) {
    throw const FormatException('背景の調整値を確認してください。');
  }
  final original = image.pixels;
  final pixels = Uint8List(crop.width * crop.height * 4);
  var left = crop.width, top = crop.height, right = 0, bottom = 0;
  for (var y = 0; y < crop.height; y++) {
    for (var x = 0; x < crop.width; x++) {
      final source = ((y + crop.top) * image.width + x + crop.left) * 4;
      final target = (y * crop.width + x) * 4;
      final r = original[source],
          g = original[source + 1],
          b = original[source + 2];
      var alpha = original[source + 3];
      if (!options.removeWhite) {
        pixels[target] = r;
        pixels[target + 1] = g;
        pixels[target + 2] = b;
      } else {
        final low = math.min(r, math.min(g, b));
        final high = math.max(r, math.max(g, b));
        final paleRed = options.preservePaleRed && r > g && r > b;
        if (low >= options.whiteFloor && high - low <= 12 && !paleRed ||
            low == 255) {
          alpha = 0;
        } else {
          final coverage = 255 - low;
          alpha = alpha == 0
              ? 0
              : math.max(1, (alpha * coverage / 255).round());
          pixels[target] = ((r - low) * 255 / coverage)
              .round()
              .clamp(0, 255)
              .toInt();
          pixels[target + 1] = ((g - low) * 255 / coverage)
              .round()
              .clamp(0, 255)
              .toInt();
          pixels[target + 2] = ((b - low) * 255 / coverage)
              .round()
              .clamp(0, 255)
              .toInt();
        }
      }
      pixels[target + 3] = alpha;
      if (alpha > 0) {
        left = math.min(left, x);
        top = math.min(top, y);
        right = math.max(right, x + 1);
        bottom = math.max(bottom, y + 1);
      }
    }
  }
  if (right <= left || bottom <= top) {
    throw const FormatException('印影が見つかりません。範囲や背景の調整を戻してください。');
  }
  if (!options.trimTransparent) {
    left = 0;
    top = 0;
    right = crop.width;
    bottom = crop.height;
  }
  final width = right - left, height = bottom - top;
  const size = 1024, content = 960;
  final ratio = content / math.max(width, height);
  final outWidth = math.max(1, (width * ratio).round());
  final outHeight = math.max(1, (height * ratio).round());
  final offsetX = (size - outWidth) ~/ 2, offsetY = (size - outHeight) ~/ 2;
  final output = Uint8List(size * size * 4);
  for (var oy = 0; oy < outHeight; oy++) {
    final sy0 = top + oy * height / outHeight,
        sy1 = top + (oy + 1) * height / outHeight;
    for (var ox = 0; ox < outWidth; ox++) {
      final sx0 = left + ox * width / outWidth,
          sx1 = left + (ox + 1) * width / outWidth;
      var coverage = 0.0, red = 0.0, green = 0.0, blue = 0.0;
      for (var sy = sy0.floor(); sy < math.min(bottom, sy1.ceil()); sy++) {
        final wy = math.min(sy1, sy + 1) - math.max(sy0, sy);
        for (var sx = sx0.floor(); sx < math.min(right, sx1.ceil()); sx++) {
          final wx = math.min(sx1, sx + 1) - math.max(sx0, sx);
          final source = (sy * crop.width + sx) * 4;
          final weight = pixels[source + 3] * wx * wy;
          coverage += weight;
          red += pixels[source] * weight;
          green += pixels[source + 1] * weight;
          blue += pixels[source + 2] * weight;
        }
      }
      if (coverage > 0) {
        final target = ((oy + offsetY) * size + ox + offsetX) * 4;
        output[target] = (red / coverage).round().clamp(0, 255).toInt();
        output[target + 1] = (green / coverage).round().clamp(0, 255).toInt();
        output[target + 2] = (blue / coverage).round().clamp(0, 255).toInt();
        output[target + 3] = math
            .max(1, (coverage / ((sx1 - sx0) * (sy1 - sy0))).round())
            .clamp(0, 255)
            .toInt();
      }
    }
  }
  return SealRgbaImage(width: size, height: size, pixels: output);
}

SealRgbaImage rotateCompanySealImage(SealRgbaImage image, int quarterTurns) {
  final turns = quarterTurns % 4;
  if (turns == 0) {
    return image;
  }
  final width = turns.isOdd ? image.height : image.width;
  final height = turns.isOdd ? image.width : image.height;
  final original = image.pixels;
  final pixels = Uint8List(width * height * 4);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final tx = turns == 1
          ? image.height - 1 - y
          : turns == 2
          ? image.width - 1 - x
          : y;
      final ty = turns == 1
          ? x
          : turns == 2
          ? image.height - 1 - y
          : image.width - 1 - x;
      final source = (y * image.width + x) * 4, target = (ty * width + tx) * 4;
      pixels.setRange(target, target + 4, original, source);
    }
  }
  return SealRgbaImage(width: width, height: height, pixels: pixels);
}

/// Warehouse-only photo extraction. Local paper brightness removes shadows in
/// black stamps; red-ink selection rejects neutral/cyan paper. All work uses a
/// copy. Already-transparent images and the legacy company editor are untouched.
SealRgbaImage normalizeSealPaper117(
  SealRgbaImage image, {
  String ink = 'auto',
  int noiseFloor = 210,
  bool preservePaleRed = false,
}) {
  if (!const {'auto', 'red', 'black'}.contains(ink) ||
      noiseFloor < 180 ||
      noiseFloor > 255) {
    throw const FormatException('印影の色・背景の調整値を確認してください。');
  }
  final source = image.pixels;
  final hist = List.generate(3, (_) => List<int>.filled(256, 0));
  final step = math.max(1, image.width * image.height ~/ 20000);
  var count = 0, transparent = 0;
  for (var p = 0; p < image.width * image.height; p += step) {
    final i = p * 4;
    if (source[i + 3] < 250) {
      transparent++;
      continue;
    }
    count++;
    for (var c = 0; c < 3; c++) {
      hist[c][source[i + c]]++;
    }
  }
  if (count == 0 || transparent > (count + transparent) ~/ 100) return image;
  final paper = <int>[];
  for (final channel in hist) {
    var sum = 0, value = 255;
    for (var i = 0; i < 256; i++) {
      sum += channel[i];
      if (sum >= (count * .90).ceil()) {
        value = i;
        break;
      }
    }
    paper.add(math.max(128, value));
  }
  final rg = paper[0] - paper[1], rb = paper[0] - paper[2];
  var redSamples = 0;
  for (var p = 0; p < image.width * image.height; p += step) {
    final i = p * 4;
    if (source[i] - source[i + 1] > rg + 6 &&
        source[i] - source[i + 2] > rb + 6) {
      redSamples++;
    }
  }
  final red = ink == 'red' || ink == 'auto' && redSamples > count * .008;
  final pixels = Uint8List(source.length);
  if (red) {
    final floor = preservePaleRed ? 1 : 4;
    for (var i = 0; i < pixels.length; i += 4) {
      if (source[i] - source[i + 1] <= rg + floor ||
          source[i] - source[i + 2] <= rb + floor) {
        continue;
      }
      for (var c = 0; c < 3; c++) {
        pixels[i + c] = (source[i + c] * 255 / paper[c])
            .round()
            .clamp(0, 255)
            .toInt();
      }
      pixels[i + 3] = source[i + 3];
    }
  } else {
    final gray = Uint8List(image.width * image.height);
    for (var p = 0; p < gray.length; p++) {
      final i = p * 4;
      gray[p] = ((source[i] + source[i + 1] + source[i + 2]) / 3).round();
    }
    final radius = (math.max(image.width, image.height) ~/ 64)
        .clamp(12, 32)
        .toInt();
    final horizontal = _sealLocalMax117(
      gray,
      image.width,
      image.height,
      radius,
      false,
    );
    final background = _sealLocalMax117(
      horizontal,
      image.width,
      image.height,
      radius,
      true,
    );
    final noise = math.max(2, 255 - noiseFloor);
    for (var p = 0; p < gray.length; p++) {
      final difference = background[p] - gray[p] - noise;
      if (difference <= 0) continue;
      pixels[p * 4 +
          3] = (difference * 255 / math.max(1, background[p] - noise))
          .round()
          .clamp(0, 255)
          .toInt();
    }
  }
  return SealRgbaImage(
    width: image.width,
    height: image.height,
    pixels: pixels,
  );
}

Uint8List _sealLocalMax117(
  Uint8List values,
  int width,
  int height,
  int radius,
  bool vertical,
) {
  final result = Uint8List(values.length);
  final count = vertical ? width : height, length = vertical ? height : width;
  final queue = List<int>.filled(length, 0);
  for (var line = 0; line < count; line++) {
    int at(int position) =>
        vertical ? position * width + line : line * width + position;
    var head = 0, tail = 0, next = 0;
    for (var position = 0; position < length; position++) {
      final end = math.min(length - 1, position + radius);
      while (next <= end) {
        while (tail > head && values[at(queue[tail - 1])] <= values[at(next)]) {
          tail--;
        }
        queue[tail++] = next++;
      }
      while (tail > head && queue[head] < position - radius) {
        head++;
      }
      result[at(position)] = values[at(queue[head])];
    }
  }
  return result;
}

SealRgbaImage prepareWarehouseSealImage117(
  SealRgbaImage image,
  SealPixelCrop crop, {
  SealImageOptions options = const SealImageOptions(),
  String ink = 'auto',
}) {
  crop.validate(image);
  final pixels = Uint8List(crop.width * crop.height * 4);
  for (var y = 0; y < crop.height; y++) {
    final source = ((y + crop.top) * image.width + crop.left) * 4;
    pixels.setRange(
      y * crop.width * 4,
      (y + 1) * crop.width * 4,
      image.pixels,
      source,
    );
  }
  final cropped = SealRgbaImage(
    width: crop.width,
    height: crop.height,
    pixels: pixels,
  );
  final extracted = options.removeWhite
      ? normalizeSealPaper117(
          cropped,
          ink: ink,
          noiseFloor: options.whiteFloor,
          preservePaleRed: options.preservePaleRed,
        )
      : cropped;
  return prepareCompanySealImage(
    extracted,
    SealPixelCrop.full(extracted),
    options: options,
  );
}

/// Fine deskew of the already-extracted working copy. Bilinear sampling uses
/// premultiplied color weights so transparent edges do not become dark halos.
SealRgbaImage rotatePreparedSeal119(SealRgbaImage image, double degrees) {
  if (!degrees.isFinite ||
      degrees.abs() > 15 ||
      image.width > 1024 ||
      image.height > 1024) {
    throw const FormatException('水平調整は左右15度以内で指定してください。');
  }
  if (degrees == 0) return image;
  final angle = degrees * math.pi / 180,
      c = math.cos(degrees * math.pi / 180),
      s = math.sin(angle);
  final width = (image.width * c.abs() + image.height * s.abs()).ceil();
  final height = (image.height * c.abs() + image.width * s.abs()).ceil();
  final source = image.pixels, pixels = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final dx = x + .5 - width / 2, dy = y + .5 - height / 2;
      final sx = c * dx + s * dy + image.width / 2 - .5;
      final sy = -s * dx + c * dy + image.height / 2 - .5;
      final left = sx.floor(), top = sy.floor();
      var alpha = 0.0, red = 0.0, green = 0.0, blue = 0.0;
      for (var yy = 0; yy <= 1; yy++) {
        for (var xx = 0; xx <= 1; xx++) {
          final px = left + xx, py = top + yy;
          if (px < 0 || py < 0 || px >= image.width || py >= image.height) {
            continue;
          }
          final weight =
              (xx == 0 ? 1 - (sx - left) : sx - left) *
              (yy == 0 ? 1 - (sy - top) : sy - top);
          final i = (py * image.width + px) * 4,
              coverage = source[i + 3] * weight;
          alpha += coverage;
          red += source[i] * coverage;
          green += source[i + 1] * coverage;
          blue += source[i + 2] * coverage;
        }
      }
      if (alpha <= 0) continue;
      final i = (y * width + x) * 4;
      pixels[i] = (red / alpha).round().clamp(0, 255);
      pixels[i + 1] = (green / alpha).round().clamp(0, 255);
      pixels[i + 2] = (blue / alpha).round().clamp(0, 255);
      pixels[i + 3] = alpha.round().clamp(0, 255);
    }
  }
  final rotated = SealRgbaImage(width: width, height: height, pixels: pixels);
  return prepareCompanySealImage(
    rotated,
    SealPixelCrop.full(rotated),
    options: const SealImageOptions(removeWhite: false),
  );
}

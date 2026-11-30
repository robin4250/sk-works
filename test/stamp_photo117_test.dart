import 'dart:typed_data';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/company_seal_image_processing.dart';
import 'package:sk_works/features/shared/trade_document_stamp117.dart';

SealRgbaImage photograph({required bool red, bool transparent = false}) {
  final bytes = Uint8List(100 * 100 * 4);
  for (var y = 0; y < 100; y++) {
    for (var x = 0; x < 100; x++) {
      final p = (y * 100 + x) * 4;
      final paper = 220 - x ~/ 5;
      final mark = x >= 40 && x <= 49 && y >= 20 && y <= 79;
      bytes[p] = mark ? (red ? 200 : 35) : paper;
      bytes[p + 1] = mark ? (red ? 150 : 35) : paper;
      bytes[p + 2] = mark ? (red ? 145 : 35) : paper;
      bytes[p + 3] = transparent && !mark ? 0 : 255;
    }
  }
  return SealRgbaImage(width: 100, height: 100, pixels: bytes);
}

void main() {
  test(
    'fine rotation levels ink, preserves source and transparent red edges',
    () {
      final pixels = Uint8List(128 * 128 * 4);
      for (var x = 16; x < 112; x++) {
        final y = (64 + (x - 64) * math.tan(5 * math.pi / 180)).round();
        for (var dy = -1; dy <= 1; dy++) {
          final i = ((y + dy) * 128 + x) * 4;
          pixels[i] = 255;
          pixels[i + 3] = 255;
        }
      }
      final source = SealRgbaImage(width: 128, height: 128, pixels: pixels);
      final before = Uint8List.fromList(source.pixels);
      expect(identical(rotatePreparedSeal119(source, 0), source), true);
      final rotated = rotatePreparedSeal119(source, -5),
          rgba = rotatePreparedSeal119(source, -5).pixels;
      var mass = 0.0, sx = 0.0, sy = 0.0, sxy = 0.0, sxx = 0.0;
      for (var y = 0; y < rotated.height; y++) {
        for (var x = 0; x < rotated.width; x++) {
          final i = (y * rotated.width + x) * 4, a = rgba[i + 3] / 255;
          mass += a;
          sx += a * x;
          sy += a * y;
          sxy += a * x * y;
          sxx += a * x * x;
          if (a > 0) expect(rgba[i], 255);
        }
      }
      expect(
        ((sxy - sx * sy / mass) / (sxx - sx * sx / mass)).abs(),
        lessThan(.01),
      );
      expect(rgba[3], 0);
      expect(source.pixels, before);
      expect(() => rotatePreparedSeal119(source, 16), throwsFormatException);
    },
  );

  for (final red in [true, false]) {
    test(
      'photo ${red ? 'red' : 'black'} extraction removes gray shadow and keeps source ink geometry',
      () {
        final source = photograph(red: red),
            before = Uint8List.fromList(photograph(red: red).pixels);
        final extracted = normalizeSealPaper117(
          source,
          ink: red ? 'red' : 'black',
        );
        expect(source.pixels, before);
        expect(extracted.pixels[(50 * 100 + 45) * 4 + 3], greaterThan(0));
        expect(extracted.pixels[(50 * 100 + 80) * 4 + 3], 0);
        final png = prepareWarehouseSealImage117(
          source,
          SealPixelCrop.full(source),
          options: const SealImageOptions(
            whiteFloor: 210,
            preservePaleRed: false,
            trimTransparent: false,
          ),
        );
        expect(png.width, 1024);
        expect(png.height, 1024);
        expect(png.pixels[3], 0);
      },
    );
  }
  test('existing transparent PNG is not normalized as paper', () {
    final source = photograph(red: true, transparent: true);
    expect(identical(normalizeSealPaper117(source), source), true);
  });
  test('manual crop decides ink color only inside the selected stamp', () {
    final source = photograph(red: false);
    final bytes = Uint8List.fromList(source.pixels);
    for (var y = 0; y < 100; y++) {
      for (var x = 0; x < 20; x++) {
        final p = (y * 100 + x) * 4;
        bytes[p] = 200;
        bytes[p + 1] = 30;
        bytes[p + 2] = 30;
      }
    }
    final mixed = SealRgbaImage(width: 100, height: 100, pixels: bytes);
    final result = prepareWarehouseSealImage117(
      mixed,
      const SealPixelCrop(30, 10, 80, 90),
    );
    expect(result.pixels.any((n) => n > 0), true);
    // Black output has no invented red pigment from the adjacent red stamp.
    var monochrome = true;
    for (var i = 0; i < result.pixels.length; i += 4) {
      if (result.pixels[i] != 0 ||
          result.pixels[i + 1] != 0 ||
          result.pixels[i + 2] != 0) {
        monochrome = false;
        break;
      }
    }
    expect(monochrome, true);
  });
  test('stamp placement bounds and byte ownership are enforced', () {
    final input = Uint8List.fromList([1, 2]);
    final stamp = TradeDocumentStamp117(assetId: 'local', png: input);
    input[0] = 8;
    expect(stamp.png[0], 1);
    expect(
      () => TradeDocumentStamp117(assetId: 'local', png: input, x: 590),
      throwsFormatException,
    );
    expect(
      () =>
          TradeDocumentStamp117(assetId: 'local', png: input, side: double.nan),
      throwsFormatException,
    );
    final moved = stamp.moved(-99, 9999, 80);
    expect(moved.x, 0);
    expect(moved.y, closeTo(841.8897637795277 - 80, .001));
  });
}

import 'dart:math' as math;
import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// Strip metadata and keep only a small landscape JPEG, never the original.
Uint8List encodeProfileCover137(Uint8List source) {
  try {
    return _encodeProfileCover137(source);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('画像を読み込めません。別の写真を選んでください。');
  }
}

Uint8List _encodeProfileCover137(Uint8List source) {
  if (source.isEmpty || source.length > 12 * 1024 * 1024) {
    throw const FormatException('画像は12MB以下のものを選んでください。');
  }
  final decoder = img.findDecoderForData(source);
  final info = decoder?.startDecode(source);
  if (info == null ||
      info.width < 1 ||
      info.height < 1 ||
      info.width * info.height > 24000000) {
    throw const FormatException('画像を読み込めません。別の写真を選んでください。');
  }
  final decoded = decoder!.decodeFrame(0);
  if (decoded == null) throw const FormatException('画像を読み込めません。');
  final oriented = img.bakeOrientation(decoded);
  final width = math.min(oriented.width, (oriented.height * 3.2).round());
  final height = math.max(1, math.min(oriented.height, (width / 3.2).round()));
  final cropped = img.copyCrop(
    oriented,
    x: (oriented.width - width) ~/ 2,
    y: (oriented.height - height) ~/ 2,
    width: width,
    height: height,
  );
  for (final maxWidth in [960, 720, 480]) {
    final w = math.min(width, maxWidth);
    final resized = img.copyResize(
      cropped,
      width: w,
      height: math.max(1, (w / 3.2).round()),
      interpolation: img.Interpolation.average,
    );
    // A fresh RGB image deliberately excludes EXIF, GPS and source metadata.
    final clean = img.Image(width: resized.width, height: resized.height);
    img.fill(clean, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(clean, resized);
    for (final quality in [62, 48, 36]) {
      final bytes = img.encodeJpg(clean, quality: quality);
      if (bytes.length <= 96 * 1024) return bytes;
    }
  }
  throw const FormatException('画像を小さくできませんでした。別の写真を選んでください。');
}

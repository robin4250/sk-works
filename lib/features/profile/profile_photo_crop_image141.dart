import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class ProfileCropImage141 {
  const ProfileCropImage141(this.bytes, this.width, this.height);
  final Uint8List bytes;
  final int width, height;
}

/// Header inspection precedes full decode; only an oriented bounded preview leaves this isolate.
ProfileCropImage141 prepareProfileCrop141(Uint8List source) {
  try {
    return _prepareProfileCrop141(source);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('画像を読み込めません。別の写真を選んでください。');
  }
}

ProfileCropImage141 _prepareProfileCrop141(Uint8List source) {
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
  final scale = math.min(1.0, 1600 / math.max(oriented.width, oriented.height));
  final resized = scale < 1
      ? img.copyResize(
          oriented,
          width: math.max(1, (oriented.width * scale).round()),
          height: math.max(1, (oriented.height * scale).round()),
          interpolation: img.Interpolation.average,
        )
      : oriented;
  final clean = img.Image(width: resized.width, height: resized.height);
  img.fill(clean, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(clean, resized);
  return ProfileCropImage141(
    Uint8List.fromList(img.encodeJpg(clean, quality: 90)),
    clean.width,
    clean.height,
  );
}

class ProfileCropSelection141 {
  const ProfileCropSelection141({
    required this.image,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.avatar,
  });
  final ProfileCropImage141 image;
  final double left, top, width, height;
  final bool avatar;
}

/// Only the explicitly selected rectangle is encoded. No EXIF/GPS or original bytes are uploaded.
Uint8List encodeProfileCrop141(ProfileCropSelection141 selection) {
  final values = [
    selection.left,
    selection.top,
    selection.width,
    selection.height,
  ];
  if (values.any((v) => !v.isFinite) ||
      selection.left < 0 ||
      selection.top < 0 ||
      selection.width <= 0 ||
      selection.height <= 0 ||
      selection.left + selection.width > 1.000001 ||
      selection.top + selection.height > 1.000001) {
    throw const FormatException('切り取り範囲を確認してください。');
  }
  final prepared = prepareProfileCrop141(selection.image.bytes);
  if (prepared.width != selection.image.width ||
      prepared.height != selection.image.height) {
    throw const FormatException('画像のサイズが変わりました。');
  }
  final decoded = img.decodeJpg(prepared.bytes)!;
  final x = (selection.left * decoded.width).round().clamp(
    0,
    decoded.width - 1,
  );
  final y = (selection.top * decoded.height).round().clamp(
    0,
    decoded.height - 1,
  );
  final w = (selection.width * decoded.width).round().clamp(
    1,
    decoded.width - x,
  );
  final h = (selection.height * decoded.height).round().clamp(
    1,
    decoded.height - y,
  );
  final crop = img.copyCrop(decoded, x: x, y: y, width: w, height: h);
  for (final maxEdge in selection.avatar ? [512, 384, 256] : [960, 720, 480]) {
    final scale = math.min(1.0, maxEdge / math.max(w, h));
    final resized = img.copyResize(
      crop,
      width: math.max(1, (w * scale).round()),
      height: math.max(1, (h * scale).round()),
      interpolation: img.Interpolation.average,
    );
    for (final quality in selection.avatar ? [82, 68, 54] : [62, 48, 36]) {
      final bytes = Uint8List.fromList(
        img.encodeJpg(resized, quality: quality),
      );
      if (bytes.length <= 96 * 1024) return bytes;
    }
  }
  throw const FormatException('画像を小さくできませんでした。別の写真を選んでください。');
}

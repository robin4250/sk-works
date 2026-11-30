import 'dart:typed_data';
import 'package:image/image.dart' as img;

Uint8List receiptThumbnail129(Uint8List bytes) {
  final image = img.decodeImage(bytes);
  if (image == null) throw const FormatException('Invalid receipt');
  final oriented = img.bakeOrientation(image);
  final thumbnail = oriented.width > 480 || oriented.height > 640
      ? img.copyResize(
          oriented,
          width: 480,
          height: 640,
          maintainAspect: true,
          interpolation: img.Interpolation.average,
        )
      : oriented;
  return Uint8List.fromList(img.encodeJpg(thumbnail, quality: 72));
}

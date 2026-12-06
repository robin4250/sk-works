import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

Future<bool> saveMessageFileWeb176(
  Uint8List bytes,
  String name,
  String mime,
) async {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = name;
  try {
    web.document.body!.append(link);
    link.click();
    return true;
  } finally {
    link.remove();
    // Let Safari consume the object URL before releasing its local bytes.
    Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
  }
}

import 'dart:typed_data';
import 'message_file_save176_stub.dart'
    if (dart.library.js_interop) 'message_file_save176_web.dart'
    as platform;

/// Web downloads directly; native callers retain their existing share/save UI.
Future<bool> saveMessageFileWeb176(Uint8List bytes, String name, String mime) =>
    platform.saveMessageFileWeb176(bytes, name, mime);

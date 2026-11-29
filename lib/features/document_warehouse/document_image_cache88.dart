import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/painting.dart';

/// Evict only a bitmap owned by this document route, never the global cache.
void evictDocumentImage88(Uint8List? bytes) {
  if (bytes == null) return;
  unawaited(
    MemoryImage(
      bytes,
    ).evict().then<void>((_) {}, onError: (Object _, StackTrace __) {}),
  );
}

import 'dart:async';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

/// At most two visible thumbnail reads run at once. This never queues writes.
class ThumbnailReadQueue109 {
  static int _active = 0;
  static final _waiting = <Completer<void>>[];
  static Future<T> run<T>(Future<T> Function() operation) async {
    if (_active >= 2) {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    } else {
      _active++;
    }
    try {
      return await operation();
    } finally {
      if (_waiting.isNotEmpty) {
        _waiting.removeAt(0).complete();
      } else {
        _active--;
      }
    }
  }
}

/// The server checks live access to the original before returning cached JPEGs.
/// No original download fallback: unavailable thumbnails remain explicit.
Future<Uint8List> downloadDocumentThumbnail109(
  SupabaseClient client, {
  required String bucket,
  required String path,
}) async {
  final session = client.auth.currentSession;
  if (session == null || session.isExpired) throw StateError('Session changed');
  final response = await client.functions
      .invoke(
        'document-thumbnail109',
        headers: {'Authorization': 'Bearer ${session.accessToken}'},
        body: {'bucket': bucket, 'path': path},
      )
      .timeout(const Duration(seconds: 30));
  if (!identical(session, client.auth.currentSession) || session.isExpired) {
    throw StateError('Attachment session changed');
  }
  final data = response.data;
  if (response.status != 200 || data is! Uint8List || data.length > 160000) {
    throw StateError('Thumbnail unavailable');
  }
  return data;
}

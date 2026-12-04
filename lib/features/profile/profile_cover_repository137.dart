import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/secondary_reset_session_guard.dart';
import 'avatar_upload_format.dart';

class ProfileCoverRepository137 {
  ProfileCoverRepository137(this.client);
  final SupabaseClient client;
  static const bucket = 'profile-photos';
  static const filename = 'background137.jpg';

  Future<T> _scoped<T>(
    Future<T> Function(String path, SecondaryResetSessionGuard guard) action,
  ) async {
    final guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
    );
    try {
      await guard.checkAfterQueuedEvents();
      final actor = client.auth.currentUser?.id;
      if (actor == null) throw StateError('ログインが必要です。');
      final result = await action('$actor/cover/$filename', guard);
      await guard.checkAfterQueuedEvents();
      return result;
    } finally {
      await guard.close();
    }
  }

  Future<Uint8List?> load() => _scoped((path, guard) async {
    final rows = await client.storage
        .from(bucket)
        .list(
          path: path.substring(0, path.lastIndexOf('/')),
          searchOptions: const SearchOptions(search: filename, limit: 2),
        );
    await guard.checkAfterQueuedEvents();
    if (!rows.any((row) => row.name == filename)) return null;
    final bytes = await client.storage.from(bucket).download(path);
    if (bytes.length > 96 * 1024) throw const FormatException('背景画像を確認できません。');
    return bytes;
  });

  Future<void> save(Uint8List jpeg) => _scoped((path, guard) async {
    if (jpeg.length > 96 * 1024 ||
        AvatarUploadFormat.inspect(jpeg).mime != 'image/jpeg') {
      throw const FormatException('背景画像を確認できません。');
    }
    await guard.checkAfterQueuedEvents();
    await client.storage
        .from(bucket)
        .uploadBinary(
          path,
          jpeg,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
            cacheControl: '3600',
          ),
        );
  });
}

import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_image_upload_scope141.dart';
import 'avatar_upload_format.dart';

class ProfileCoverRepository137 {
  ProfileCoverRepository137(this.client);
  final SupabaseClient client;
  static const bucket = 'profile-photos';
  static const filename = 'background137.jpg';

  Future<T> _scoped<T>(
    Future<T> Function(String path, ProfileImageUploadScope141 scope) action, {
    bool Function()? isCurrent,
  }) async {
    final scope = ProfileImageUploadScope141(client, isCurrent: isCurrent);
    try {
      await scope.ready();
      final result = await action('${scope.actor}/cover/$filename', scope);
      await scope.check();
      return result;
    } finally {
      await scope.close();
    }
  }

  Future<Uint8List?> load() => _scoped((path, guard) async {
    final rows = await guard
        .bucket(bucket)
        .list(
          path: path.substring(0, path.lastIndexOf('/')),
          searchOptions: const SearchOptions(search: filename, limit: 2),
        );
    await guard.check();
    if (!rows.any((row) => row.name == filename)) return null;
    final bytes = await guard.bucket(bucket).download(path);
    if (bytes.length > 96 * 1024) throw const FormatException('背景画像を確認できません。');
    return bytes;
  });

  Future<void> save(Uint8List jpeg, {bool Function()? isCurrent}) async {
    if (jpeg.length > 96 * 1024 ||
        AvatarUploadFormat.inspect(jpeg).mime != 'image/jpeg') {
      throw const FormatException('背景画像を確認できません。');
    }
    final immutableBytes = Uint8List.fromList(jpeg);
    return _scoped((path, guard) async {
      await guard.check();
      await guard
          .bucket(bucket)
          .uploadBinary(
            path,
            immutableBytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
              cacheControl: '3600',
            ),
          );
    }, isCurrent: isCurrent);
  }
}

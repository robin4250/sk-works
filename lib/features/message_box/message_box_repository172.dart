import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/authenticated_storage_download.dart';
import '../auth/apple_session_navigation_binding.dart';
import '../shared/trade_document_form_session.dart';

const messageBoxFileTypes172 = <String, String>{
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
  'heic': 'image/heic',
  'heif': 'image/heif',
  'pdf': 'application/pdf',
  'txt': 'text/plain',
  'csv': 'text/csv',
  'zip': 'application/zip',
  'doc': 'application/msword',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'xls': 'application/vnd.ms-excel',
  'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'ppt': 'application/vnd.ms-powerpoint',
  'pptx':
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
};
bool messageBoxUuid172(Object? value) =>
    value is String &&
    RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    ).hasMatch(value);
Map<String, dynamic> messageBoxEnvelope172(
  Object? raw, {
  required String actor,
  required String session,
  required String company,
  String? sub,
}) {
  if (raw is! Map ||
      raw['protocol'] != 'sko-message-box-v172' ||
      raw['actor_id'] != actor ||
      raw['session_id'] != session ||
      raw['company_id'] != company ||
      (sub != null && raw['sub_id'] != sub)) {
    throw const FormatException('Message box scope changed');
  }
  return Map<String, dynamic>.from(raw);
}

class MessageBoxFile172 {
  MessageBoxFile172(
    Map raw, {
    required String company,
    required String sub,
    required String message,
  }) : id = raw['id'] as String,
       name = raw['original_name'] as String,
       mime = raw['mime_type'] as String,
       path = raw['storage_path'] as String,
       size = raw['byte_size'] as int {
    if (!messageBoxUuid172(id) ||
        raw['company_id'] != company ||
        raw['sub_id'] != sub ||
        raw['message_id'] != message ||
        !path.startsWith('$company/$sub/$message/$id.') ||
        size < 1 ||
        size > 20 * 1024 * 1024 ||
        !messageBoxFileTypes172.values.contains(mime)) {
      throw const FormatException('Invalid attachment');
    }
  }
  final String id, name, mime, path;
  final int size;
}

class MessageBoxEntry172 {
  MessageBoxEntry172(Map raw, {required String company, required String sub})
    : id = raw['id'] as String,
      title = raw['title'] as String,
      body = raw['body'] as String,
      order = raw['display_order'] as int,
      revision = raw['revision'] as int,
      files = (raw['files'] as List? ?? [])
          .map(
            (f) => MessageBoxFile172(
              f as Map,
              company: company,
              sub: sub,
              message: raw['id'] as String,
            ),
          )
          .toList() {
    if (!messageBoxUuid172(id) ||
        raw['company_id'] != company ||
        raw['sub_id'] != sub ||
        title.trim().isEmpty ||
        order < 0 ||
        revision < 0) {
      throw const FormatException('Invalid message');
    }
  }
  final String id, title, body;
  final int order, revision;
  final List<MessageBoxFile172> files;
}

class MessageBoxRepository172 {
  MessageBoxRepository172(this.client, this.company)
    : _session = client.auth.currentSession;
  final SupabaseClient client;
  final String company;
  final Session? _session;
  bool get current =>
      _session != null &&
      identical(client.auth.currentSession, _session) &&
      !_session.isExpired;
  void requireCurrent() {
    if (!current) throw StateError('Session changed');
  }

  Future<T> _run<T>(Future<T> Function(TradeDocumentFormSession) action) async {
    requireCurrent();
    final lease = TradeDocumentFormSession(
      client,
      target: company,
      currentTarget: () => current ? company : null,
    );
    try {
      await lease.ready();
      final result = await action(lease);
      await lease.ready();
      requireCurrent();
      return result;
    } finally {
      lease.dispose();
    }
  }

  Map<String, dynamic> _envelope(Object? raw, {String? sub}) {
    final binding = AppleSessionNavigationBinding.fromSession(_session);
    if (binding == null) throw StateError('Session unavailable');
    return messageBoxEnvelope172(
      raw,
      actor: binding.actorId,
      session: binding.sessionId,
      company: company,
      sub: sub,
    );
  }

  Future<Map<String, dynamic>> workspace() => _run(
    (lease) async => _envelope(
      await lease.rpc('message_box_directory172', {'p_company': company}),
    ),
  );
  Future<Map<String, dynamic>> list(String sub, String query, int offset) =>
      _run(
        (lease) async => _envelope(
          await lease.rpc('message_box_list172', {
            'p_sub': sub,
            'p_query': query,
            'p_offset': offset,
          }),
          sub: sub,
        ),
      );
  Future<void> configure(
    Map box,
    String access,
    Map<String, String> delegates,
  ) => _run((lease) async {
    await lease.rpc('message_box_configure172', {
      'p_sub': box['sub_id'],
      'p_access': access,
      'p_delegates': [
        for (final e in delegates.entries)
          if (e.value != 'none') {'user_id': e.key, 'access': e.value},
      ],
      'p_revision': box['revision'],
    });
  });

  /// Rechecks the server scope and the exact visible revision before export.
  /// A removed or changed item must be reopened rather than exporting stale data.
  Future<bool> authorizeEntry175(String sub, MessageBoxEntry172 entry) async {
    var offset = 0;
    while (true) {
      final page = await list(sub, entry.title, offset);
      final rows = page['items'] as List;
      for (final row in rows) {
        final fresh = MessageBoxEntry172(
          row as Map,
          company: company,
          sub: sub,
        );
        if (fresh.id != entry.id) continue;
        if (fresh.revision != entry.revision ||
            fresh.title != entry.title ||
            fresh.body != entry.body ||
            fresh.files.length != entry.files.length ||
            fresh.files.any(
              (f) => !entry.files.any(
                (old) =>
                    old.id == f.id &&
                    old.name == f.name &&
                    old.path == f.path &&
                    old.size == f.size &&
                    old.mime == f.mime,
              ),
            )) {
          throw StateError('Message changed; reopen it');
        }
        return page['can_edit'] == true;
      }
      offset += rows.length;
      if (rows.isEmpty || offset >= (page['total'] as num).toInt()) {
        throw StateError('Message no longer available');
      }
    }
  }

  Future<MessageBoxEntry172> save(
    String sub, {
    MessageBoxEntry172? old,
    required String title,
    required String body,
    required int order,
  }) => _run((lease) async {
    final r = _envelope(
      await lease.rpc('message_box_save172', {
        'p_sub': sub,
        'p_id': old?.id,
        'p_title': title,
        'p_body': body,
        'p_order': order,
        'p_revision': old?.revision,
      }),
      sub: sub,
    );
    return MessageBoxEntry172(r['message'] as Map, company: company, sub: sub);
  });
  Future<void> publish(String sub, MessageBoxEntry172 entry) =>
      _run((lease) async {
        final raw = _envelope(
          await lease.rpc('message_box_publish173', {
            'p_sub': sub,
            'p_message': entry.id,
            'p_revision': entry.revision,
          }),
          sub: sub,
        );
        if (raw['published'] != true || raw['message_id'] != entry.id) {
          throw StateError('Publication not verified');
        }
      });
  Future<void> trash(String sub, MessageBoxEntry172 entry) =>
      _run((lease) async {
        await lease.rpc('message_box_trash172', {
          'p_sub': sub,
          'p_id': entry.id,
          'p_revision': entry.revision,
        });
      });
  Future<void> upload(
    String sub,
    String message,
    String name,
    Uint8List bytes,
  ) => _run((lease) async {
    final extension = name.split('.').last.toLowerCase();
    final mime = messageBoxFileTypes172[extension];
    if (mime == null ||
        bytes.isEmpty ||
        bytes.length > 20 * 1024 * 1024 ||
        name.length > 200 ||
        RegExp(r'[\x00-\x1f/\\]').hasMatch(name)) {
      throw const FormatException('Invalid file');
    }
    final r = _envelope(
      await lease.rpc('message_box_prepare_file172', {
        'p_sub': sub,
        'p_message': message,
        'p_name': name,
        'p_mime': mime,
        'p_size': bytes.length,
      }),
      sub: sub,
    );
    final f = MessageBoxFile172(
      r['file'] as Map,
      company: company,
      sub: sub,
      message: message,
    );
    try {
      await lease.ready();
      await client.storage
          .from('support-message-box')
          .setHeader('Authorization', 'Bearer ${_session!.accessToken}')
          .uploadBinary(
            f.path,
            bytes,
            fileOptions: FileOptions(upsert: false, contentType: mime),
          );
      await lease.ready();
      await lease.rpc('message_box_finish_file172', {
        'p_sub': sub,
        'p_file': f.id,
      });
    } catch (_) {
      if (current && lease.isCurrent) {
        try {
          await lease.rpc('message_box_remove_file172', {
            'p_sub': sub,
            'p_file': f.id,
          });
        } catch (_) {}
      }
      rethrow;
    }
  });
  Future<Uint8List> download(String sub, MessageBoxFile172 file) => _run((
    lease,
  ) async {
    if (!file.path.startsWith('$company/$sub/')) {
      throw StateError('Attachment mismatch');
    }
    final bytes = await downloadAuthenticatedStorageObject(
      client,
      bucket: 'support-message-box',
      path: file.path,
    );
    await lease.ready();
    if (bytes.length != file.size) throw StateError('Attachment incomplete');
    return bytes;
  });
}

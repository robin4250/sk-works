import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/secondary_reset_session_guard.dart';

const sharedCompanyRequestAction75 = 'shared_company_request';

/// Only owner/admin server-authorized sharing tasks, never finance approvals.
class SharedCompanyNotificationRepository75 {
  SharedCompanyNotificationRepository75(this.client);
  final SupabaseClient client;
  static final _pending =
      Expando<Map<String, Future<List<Map<String, dynamic>>>>>();
  static bool _uuid(Object? v) =>
      v is String &&
      RegExp(
        r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
      ).hasMatch(v);
  Map<String, dynamic> _row(Object? raw, Set<String> allowed) {
    if (raw is! Map ||
        raw.keys.any((k) => k is! String || !allowed.contains(k))) {
      throw StateError('共有申請を確認できません。');
    }
    return Map<String, dynamic>.from(raw);
  }

  Future<T> _guarded<T>(
    Future<T> Function(String actor, String token) read,
  ) async {
    final guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
    );
    try {
      await guard.checkAfterQueuedEvents();
      final s = client.auth.currentSession;
      if (s == null || s.isExpired) throw StateError('ログインを確認してください。');
      final v = await read(s.user.id, s.accessToken);
      await guard.checkAfterQueuedEvents();
      return v;
    } finally {
      await guard.close();
    }
  }

  Future<List<Map<String, dynamic>>> pending(String companyId) {
    if (!_uuid(companyId)) throw StateError('会社を確認してください。');
    final identity = SecondaryResetSessionGuard.identityOf(
      client.auth.currentSession,
    );
    final key = '$identity:$companyId';
    final cache = _pending[client] ??=
        <String, Future<List<Map<String, dynamic>>>>{};
    final old = cache[key];
    if (old != null) return old;
    late final Future<List<Map<String, dynamic>>> request;
    request =
        _guarded((actor, token) async {
          final raw = await client
              .rpc(
                'pending_shared_company_requests75',
                params: {'p_company_id': companyId},
              )
              .setHeader('Authorization', 'Bearer $token')
              .timeout(const Duration(seconds: 20));
          if (raw is! List) throw StateError('共有申請を確認できません。');
          final result = <Map<String, dynamic>>[];
          final ids = <String>{};
          for (final value in raw) {
            final row = _row(value, {
              'id',
              'company_id',
              'company_name',
              'revision',
              'created_at',
              'status',
            });
            if (!_uuid(row['id']) ||
                row['company_id'] != companyId ||
                row['company_name'] is! String ||
                row['revision'] is! int ||
                row['status'] != 'pending' ||
                !ids.add(row['id'] as String)) {
              throw StateError('共有申請の対象を確認できません。');
            }
            result.add(row);
          }
          return result;
        }).whenComplete(() {
          if (identical(cache[key], request)) cache.remove(key);
        });
    cache[key] = request;
    return request;
  }

  Future<Map<String, dynamic>> target(
    String notificationId, {
    String? companyId,
    String? linkId,
  }) => _guarded((actor, token) async {
    if (!_uuid(notificationId)) throw StateError('共有通知の対象を確認してください。');
    final raw = await client
        .rpc(
          'shared_company_notification_target75',
          params: {'p_notification_id': notificationId},
        )
        .setHeader('Authorization', 'Bearer $token')
        .timeout(const Duration(seconds: 20));
    final row = _row(raw, {
      'company_id',
      'actor_id',
      'link_id',
      'status',
      'incoming',
      'revision',
    });
    if (row['actor_id'] != actor ||
        !_uuid(row['company_id']) ||
        !_uuid(row['link_id']) ||
        (companyId != null && row['company_id'] != companyId) ||
        (linkId != null && row['link_id'] != linkId) ||
        !{
          'pending',
          'accepted',
          'rejected',
          'cancelled',
          'disconnected',
        }.contains(row['status']) ||
        row['incoming'] is! bool ||
        row['revision'] is! int) {
      throw StateError('共有通知の対象が変わりました。');
    }
    return row;
  });
}

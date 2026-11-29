import '../people/worker_candidate_filter74.dart';
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import 'prepared_past_attendance.dart';

class PreparedAttendanceCheck {
  const PreparedAttendanceCheck(this.alreadySavedKeys);
  final Set<String> alreadySavedKeys;
}

abstract class PreparedAttendanceGateway {
  Future<PreparedAttendanceCheck> check(PreparedPastAttendance draft);
  Future<String> submit(
    List<Map<String, dynamic>> items,
    String signer,
    Object signature,
  );
}

/// Uses the ordinary signed past-attendance producer. No feature is enabled and
/// no service-role credential, synthetic session, or fabricated signature exists.
class PreparedPastAttendanceRepository implements PreparedAttendanceGateway {
  PreparedPastAttendanceRepository(this.client)
    : _actor = client.auth.currentUser?.id,
      _sessionId = _sessionIdentity(client.auth.currentSession);
  final SupabaseClient client;
  final String? _actor, _sessionId;
  static PreparedPastAttendanceRepository? maybeCreate() =>
      SupabaseBackend.isInitialized &&
          SupabaseBackend.client.auth.currentSession != null
      ? PreparedPastAttendanceRepository(SupabaseBackend.client)
      : null;
  // Bind the review to a login session, not its short-lived access token.
  // A normal refresh rotates the token without changing session_id.
  static String? _sessionIdentity(Session? session) {
    try {
      final parts = session?.accessToken.split('.');
      if (parts == null || parts.length != 3) return null;
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      final id = claims is Map ? claims['session_id'] : null;
      return id is String && RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(id)
          ? id
          : null;
    } catch (_) {
      return null;
    }
  }

  Session _check() {
    final session = client.auth.currentSession;
    if (_actor == null ||
        _sessionId == null ||
        session == null ||
        client.auth.currentUser?.id != _actor ||
        session.user.id != _actor ||
        _sessionIdentity(session) != _sessionId ||
        session.isExpired) {
      throw StateError('ログイン状態が変わりました。入力候補を開き直してください。');
    }
    return session;
  }

  @override
  Future<PreparedAttendanceCheck> check(PreparedPastAttendance draft) async {
    _check();
    final members = await client
        .from('company_members')
        .select('company_id,role,employment_ended_at')
        .eq('user_id', _actor!)
        .isFilter('employment_ended_at', null)
        .limit(2);
    if (members.length != 1 ||
        members.single['company_id'] != draft.companyId ||
        !const {'owner', 'admin'}.contains(members.single['role'])) {
      throw StateError('管理者と入力先の会社を確認してください。');
    }
    if (await client.rpc(
          'can_manage_attendance_corrections',
          params: {'p_company_id': draft.companyId},
        ) !=
        true) {
      throw StateError('出勤を申請する権限がありません。');
    }
    final workerIds = draft.rows
        .map((r) => r['worker_id'] as String)
        .toSet()
        .toList();
    final siteIds = draft.rows
        .map((r) => r['site_id'] as String)
        .toSet()
        .toList();
    final sourceIds = <String>{
      for (final r in draft.rows) ...[
        r['source_message_id'] as String,
        r['completion_source_message_id'] as String,
      ],
    }.toList();
    final rawWorkers = await client
        .from('workers')
        .select('id,name,status')
        .eq('company_id', draft.companyId)
        .inFilter('id', workerIds);
    final workers = await WorkerCandidateFilter74(client).filter(
      companyId: draft.companyId,
      rows: rawWorkers,
      workerId: (row) => row['id']?.toString() ?? '',
    );
    final sites = await client
        .from('sites')
        .select('id,name')
        .eq('company_id', draft.companyId)
        .inFilter('id', siteIds);
    final messages = await client
        .from('chat_messages')
        .select('id,body,origin,communication_group_id,company_id')
        .eq('company_id', draft.companyId)
        .eq('communication_group_id', draft.groupId)
        .eq('origin', 'line')
        .inFilter('id', sourceIds);
    final byWorker = {for (final r in workers) r['id']: r};
    final bySite = {for (final r in sites) r['id']: r};
    final byMessage = {for (final r in messages) r['id']: r};
    for (final row in draft.rows) {
      if (byWorker[row['worker_id']]?['status'] != 'active' ||
          byWorker[row['worker_id']]?['name'] != row['worker_name'] ||
          bySite[row['site_id']]?['name'] != row['site_name'] ||
          byMessage[row['source_message_id']]?['body'] !=
              row['evidence']['roster'] ||
          byMessage[row['completion_source_message_id']]?['body'] !=
              row['evidence']['completion']) {
        throw StateError('作業員・現場・元投稿が変わっています。入力候補を作り直してください。');
      }
    }
    final dates = draft.rows.map((r) => r['work_date'] as String).toList()
      ..sort();
    final entries = await client
        .from('attendance_entries')
        .select(
          'id,worker_id,site_id,work_date,work_category,base_man_days,overtime_hours,early_hours,night_hours,allowance_names,notes',
        )
        .eq('company_id', draft.companyId)
        .inFilter('worker_id', workerIds)
        .gte('work_date', dates.first)
        .lte('work_date', dates.last);
    final byKey = <String, List<Map<String, dynamic>>>{};
    for (final entry in entries) {
      byKey
          .putIfAbsent(PreparedPastAttendance.recordKey(entry), () => [])
          .add(entry);
    }
    final saved = <String>{};
    for (final row in draft.rows) {
      final key = PreparedPastAttendance.recordKey(row);
      final existing = byKey[key] ?? const [];
      if (existing.isEmpty) continue;
      if (existing.length != 1) {
        throw StateError('同じ勤務が複数登録されています。勤務を確認してください。');
      }
      final old = existing.single;
      final notes = old['notes']?.toString() ?? '';
      final allowances = old['allowance_names'];
      if (old['base_man_days'] != row['man_days'] ||
          old['overtime_hours'] != row['overtime_hours'] ||
          old['early_hours'] != row['early_hours'] ||
          old['night_hours'] != row['night_hours'] ||
          allowances is! List ||
          allowances.join('\u0000') !=
              (row['allowance_names'] as List).join('\u0000') ||
          !notes.contains(row['source_message_id']) ||
          !notes.contains(row['completion_source_message_id'])) {
        throw StateError('既存の勤務と入力候補が重なっています。自動で上書きせず勤務修正で確認してください。');
      }
      saved.add(key);
    }
    final pending = await client.rpc('pending_attendance_correction_rows');
    if (pending is! List) throw StateError('申請中の勤務を確認できません。');
    for (final request in pending.whereType<Map>()) {
      final requestId = request['id'] ?? request['request_id'];
      if (requestId is! String) throw StateError('申請の識別情報を確認できません。');
      final items = await client.rpc(
        'attendance_correction_item_rows',
        params: {'p_request_id': requestId},
      );
      if (items is! List) throw StateError('申請中の勤務を確認できません。');
      for (final item in items.whereType<Map>()) {
        final proposal = item['proposed_snapshot'];
        if (proposal is! Map) throw StateError('申請中の勤務を確認できません。');
        final date = proposal['date']?.toString().replaceAll('/', '-');
        if (draft.rows.any(
          (r) =>
              r['worker_id'] == proposal['workerId'] && r['work_date'] == date,
        )) {
          throw StateError('同じ日・作業員の出勤が申請中です。承認結果を確認してから入力候補を開き直してください。');
        }
      }
    }
    _check();
    return PreparedAttendanceCheck(Set.unmodifiable(saved));
  }

  @override
  Future<String> submit(
    List<Map<String, dynamic>> items,
    String signer,
    Object signature,
  ) async {
    final session = _check();
    final value = await client
        .rpc(
          'submit_past_attendance_request',
          params: {
            'p_items': items,
            'p_signer_name': signer,
            'p_signature_json': signature,
          },
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    _check();
    if (value is! String || !RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(value)) {
      throw StateError('申請結果が確認できません。');
    }
    return value;
  }
}

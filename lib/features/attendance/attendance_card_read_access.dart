import 'package:supabase_flutter/supabase_flutter.dart';
import '../../international/language_controller.dart';

String attendanceReadError(String english) {
  if (SkoLanguageController.isEnglish) return english;
  return switch (english) {
    'Check your sign-in session.' => 'ログイン状態を確認してください。',
    'Your sign-in session changed.' ||
    'Your sign-in session changed. Reload this page.' =>
      'ログイン状態が変わりました。再読み込みしてください。',
    'Attendance company changed.' => '勤怠を表示する会社が変わりました。再読み込みしてください。',
    'Select a single company.' => '会社を1つ選択してください。',
    'Attendance permission response is invalid.' => '勤怠の権限を確認できませんでした。',
    'Attendance leave summary response is invalid.' => '有休日数の応答を確認できませんでした。',
    _ => english,
  };
}

class AttendanceCardReadContext {
  const AttendanceCardReadContext({
    required this.companyId,
    required this.access,
    required this.own,
  });
  final String companyId;
  final String access;
  final bool own;
}

/// Fresh server authorization. No persistent permission cache or retry.
class AttendanceCardReadAccess {
  const AttendanceCardReadAccess(this.client);
  final SupabaseClient client;
  static bool _uuid(Object? value) =>
      value is String &&
      RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(value);
  Future<AttendanceCardReadContext?> context({String? workerId}) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError(attendanceReadError('Check your sign-in session.'));
    }
    final actor = session.user.id, bearer = session.accessToken;
    void current() {
      if (client.auth.currentUser?.id != actor ||
          client.auth.currentSession?.accessToken != bearer) {
        throw StateError(
          attendanceReadError(
            'Your sign-in session changed. Reload this page.',
          ),
        );
      }
    }

    Object? raw;
    try {
      raw = await client
          .rpc(
            'attendance_card_read_context',
            params: {'p_worker_id': workerId},
          )
          .setHeader('Authorization', 'Bearer $bearer');
    } on PostgrestException catch (error) {
      current();
      if (error.code == 'PGRST202' || error.code == '42883') return null;
      rethrow;
    }
    current();
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        !_uuid(raw['company_id']) ||
        raw['user_id'] != actor ||
        raw['worker_id'] != workerId ||
        raw['own'] is! bool ||
        !['none', 'read', 'edit'].contains(raw['access']) ||
        (workerId == null && raw['own'] == true) ||
        (raw['access'] == 'none' && raw['own'] != true)) {
      throw const FormatException('Attendance permission response is invalid.');
    }
    return AttendanceCardReadContext(
      companyId: raw['company_id'] as String,
      access: raw['access'] as String,
      own: raw['own'] as bool,
    );
  }

  Future<Map<String, dynamic>> projection(
    AttendanceCardReadContext expected, {
    String? workerId,
    String? month,
  }) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError(attendanceReadError('Check your sign-in session.'));
    }
    final bearer = session.accessToken;
    final raw = await client
        .rpc(
          workerId == null
              ? 'attendance_card_workers60'
              : 'attendance_card_month60',
          params: workerId == null
              ? const {}
              : {'p_worker_id': workerId, 'p_month': month},
        )
        .setHeader('Authorization', 'Bearer $bearer');
    if (client.auth.currentSession?.accessToken != bearer) {
      throw StateError(attendanceReadError('Your sign-in session changed.'));
    }
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['company_id'] != expected.companyId ||
        raw['user_id'] != session.user.id ||
        raw['worker_id'] != workerId ||
        (workerId != null && raw['month'] != month)) {
      throw StateError(
        attendanceReadError('Attendance permission response is invalid.'),
      );
    }
    final fresh = await context(workerId: workerId);
    if (fresh == null || fresh.companyId != expected.companyId) {
      throw StateError(attendanceReadError('Attendance company changed.'));
    }
    return Map<String, dynamic>.from(raw);
  }

  Future<Map<String, dynamic>?> leaveSummary(
    String workerId,
    String companyId,
  ) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError(attendanceReadError('Check your sign-in session.'));
    }
    final actor = session.user.id, bearer = session.accessToken;
    Object? raw;
    try {
      raw = await client
          .rpc(
            'attendance_card_leave_summary',
            params: {'p_worker_id': workerId},
          )
          .setHeader('Authorization', 'Bearer $bearer');
    } on PostgrestException catch (error) {
      if (client.auth.currentUser?.id != actor ||
          client.auth.currentSession?.accessToken != bearer) {
        throw StateError(attendanceReadError('Your sign-in session changed.'));
      }
      if (error.code == 'PGRST202' || error.code == '42883') return null;
      rethrow;
    }
    if (client.auth.currentUser?.id != actor ||
        client.auth.currentSession?.accessToken != bearer) {
      throw StateError(attendanceReadError('Your sign-in session changed.'));
    }
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['company_id'] != companyId ||
        raw['worker_id'] != workerId ||
        raw.keys.any(
          (k) => ![
            'contract_version',
            'company_id',
            'worker_id',
            'granted_days',
            'used_days',
            'remaining_days',
          ].contains(k),
        ) ||
        [
          'granted_days',
          'used_days',
          'remaining_days',
        ].any((k) => (raw as Map)[k] is! num || (raw[k] as num) < 0)) {
      throw FormatException(
        attendanceReadError('Attendance leave summary response is invalid.'),
      );
    }
    return Map<String, dynamic>.from(raw);
  }
}

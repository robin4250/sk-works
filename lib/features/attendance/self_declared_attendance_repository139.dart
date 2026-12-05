import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/secondary_reset_session_guard.dart';
import 'attendance_shift_context.dart';

class SelfDeclaredAttendanceUnavailable139 implements Exception {
  const SelfDeclaredAttendanceUnavailable139();
  @override
  String toString() => '日時を変更した出退勤はまだ利用できません。入力内容はそのまま再確認してください。';
}

/// Retry the same object after an unknown ACK. A changed intent needs a new key.
class SelfDeclaredAttendanceRequest139 {
  SelfDeclaredAttendanceRequest139({
    required this.companyId,
    required this.workerId,
    required this.eventType,
    required DateTime actualAt,
    required this.workDate,
    required this.workCategory,
    this.siteId,
    this.routeAssignmentId,
    this.sourceClockInId,
    this.expectedSourceRevision = 0,
    String? requestId,
  }) : actualAt = actualAt.toUtc(),
       requestId = requestId ?? _uuid() {
    if (companyId.isEmpty ||
        workerId.isEmpty ||
        !const ['clock_in', 'clock_out'].contains(eventType) ||
        !const [
          'day',
          'night',
          'holiday',
          'holiday_night',
        ].contains(workCategory) ||
        (siteId == null) == (routeAssignmentId == null) ||
        (eventType == 'clock_out' && (sourceClockInId?.isEmpty ?? true)) ||
        (eventType == 'clock_in' && sourceClockInId != null) ||
        expectedSourceRevision < 0 ||
        !RegExp(
          r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$',
        ).hasMatch(this.requestId)) {
      throw ArgumentError('出退勤の入力内容を確認してください。');
    }
  }
  final String companyId, workerId, eventType, workCategory, requestId;
  final String? siteId, routeAssignmentId, sourceClockInId;
  final DateTime actualAt, workDate;
  final int expectedSourceRevision;
  Map<String, dynamic> get params => {
    'p_request_id': requestId,
    'p_worker_id': workerId,
    'p_event_type': eventType,
    'p_actual_at': actualAt.toIso8601String(),
    'p_site_id': siteId,
    'p_route_assignment_id': routeAssignmentId,
    'p_work_category': workCategory,
    'p_source_clock_in_id': sourceClockInId,
    'p_expected_source_revision': expectedSourceRevision,
  };
  static String _uuid() {
    final r = Random.secure(), b = List.generate(16, (_) => 0);
    for (var i = 0; i < b.length; i++) {
      b[i] = r.nextInt(256);
    }
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final s = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
  }
}

class SelfDeclaredAttendanceRepository139 {
  SelfDeclaredAttendanceRepository139(this._client);
  final SupabaseClient _client;
  static DateTime? _instant(Object? raw) {
    if (raw is! String || !RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(raw)) {
      return null;
    }
    return DateTime.tryParse(raw)?.toUtc();
  }

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  SecondaryResetSessionGuard _guard() => SecondaryResetSessionGuard(
    currentSession: () => _client.auth.currentSession,
    changes: _client.auth.onAuthStateChange,
  );
  Future<bool> enabled({
    required String companyId,
    required String workerId,
  }) async {
    final actor = _client.auth.currentUser?.id, guard = _guard();
    try {
      await guard.checkAfterQueuedEvents();
      final raw = await _client.rpc(
        'read_self_declared_attendance_capability139',
        params: {'p_worker_id': workerId},
      );
      await guard.checkAfterQueuedEvents();
      if (raw is! Map ||
          raw['schema'] != 1 ||
          raw['actor_id'] != actor ||
          raw['company_id'] != companyId ||
          raw['worker_id'] != workerId ||
          raw['enabled'] is! bool) {
        throw const SelfDeclaredAttendanceUnavailable139();
      }
      return raw['enabled'] == true;
    } on PostgrestException catch (e) {
      if (const ['PGRST202', '42883', '55000'].contains(e.code)) {
        return false;
      }
      rethrow;
    } finally {
      await guard.close();
    }
  }

  Future<List<Map<String, dynamic>>> openSources({
    required String companyId,
    required String workerId,
  }) async {
    final actor = _client.auth.currentUser?.id, guard = _guard();
    try {
      await guard.checkAfterQueuedEvents();
      final raw = await _client.rpc(
        'read_self_declared_open_sources139',
        params: {'p_worker_id': workerId},
      );
      await guard.checkAfterQueuedEvents();
      if (raw is! Map ||
          raw['schema'] != 1 ||
          raw['actor_id'] != actor ||
          raw['company_id'] != companyId ||
          raw['worker_id'] != workerId ||
          raw['sources'] is! List) {
        throw const SelfDeclaredAttendanceUnavailable139();
      }
      final ids = <String>{}, rows = <Map<String, dynamic>>[];
      for (final row in raw['sources'] as List) {
        if (row is! Map ||
            row['id'] is! String ||
            (row['id'] as String).isEmpty ||
            !ids.add(row['id']) ||
            row['company_id'] != companyId ||
            row['worker_id'] != workerId ||
            row['event_type'] != 'clock_in' ||
            row['source_clock_in_id'] != null ||
            row['source_revision'] != 0 ||
            !const [
              'self_declared',
              'realtime_capture',
            ].contains(row['input_kind']) ||
            _instant(row['confirmed_at']) == null ||
            row['work_date'] is! String ||
            !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(row['work_date']) ||
            DateTime.tryParse(row['work_date']) == null ||
            _date(DateTime.parse(row['work_date'])) != row['work_date']) {
          throw StateError('未退勤の勤務を確認できません。再読み込みしてください。');
        }
        rows.add(Map.unmodifiable(Map<String, dynamic>.from(row)));
      }
      return List.unmodifiable(rows);
    } on PostgrestException catch (e) {
      if (const ['PGRST202', '42883', '55000'].contains(e.code)) {
        throw const SelfDeclaredAttendanceUnavailable139();
      }
      rethrow;
    } finally {
      await guard.close();
    }
  }

  Future<List<AttendanceShiftContext>> loadOpenSources({
    required String companyId,
    required String workerId,
  }) async {
    final rows = await openSources(companyId: companyId, workerId: workerId);
    final parsed = rows.map(AttendanceShiftContext.fromRow).toList();
    if (parsed.any((row) => row == null)) throw StateError('未退勤の勤務を確認できません。');
    return List.unmodifiable(parsed.cast<AttendanceShiftContext>());
  }

  Future<Map<String, dynamic>> record(
    SelfDeclaredAttendanceRequest139 request,
  ) async {
    final actor = _client.auth.currentUser?.id, guard = _guard();
    try {
      await guard.checkAfterQueuedEvents();
      final raw = await _client.rpc(
        'record_self_declared_attendance139',
        params: request.params,
      );
      await guard.checkAfterQueuedEvents();
      if (raw is! Map) {
        throw StateError('出退勤の保存結果を確認できません。同じ内容で再確認してください。');
      }
      final actual = _instant(raw['confirmed_at']);
      final registered = _instant(raw['created_at']);
      final base =
          const ['night', 'holiday_night'].contains(request.workCategory)
          ? 'night'
          : 'day';
      if (raw['schema'] != 1 ||
          raw['actor_id'] != actor ||
          raw['input_kind'] != 'self_declared' ||
          raw['request_id'] != request.requestId ||
          raw['company_id'] != request.companyId ||
          raw['worker_id'] != request.workerId ||
          raw['event_type'] != request.eventType ||
          raw['site_id'] != request.siteId ||
          raw['route_assignment_id'] != request.routeAssignmentId ||
          raw['source_clock_in_id'] != request.sourceClockInId ||
          raw['work_date'] != _date(request.workDate) ||
          raw['work_category'] != base ||
          raw['declared_work_category'] != request.workCategory ||
          raw['source_revision'] !=
              request.expectedSourceRevision +
                  (request.eventType == 'clock_out' ? 1 : 0) ||
          raw['id'] is! String ||
          (raw['id'] as String).isEmpty ||
          actual == null ||
          actual.toUtc() != request.actualAt ||
          registered == null) {
        throw StateError('対象の勤務と保存結果が一致しません。同じ内容で再確認してください。');
      }
      return Map.unmodifiable(Map<String, dynamic>.from(raw));
    } on PostgrestException catch (e) {
      if (const ['PGRST202', '42883', '55000'].contains(e.code)) {
        throw const SelfDeclaredAttendanceUnavailable139();
      }
      rethrow;
    } finally {
      await guard.close();
    }
  }
}

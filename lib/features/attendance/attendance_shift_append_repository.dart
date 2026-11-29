import 'package:supabase_flutter/supabase_flutter.dart';
import 'attendance_management_entry_access.dart';
import 'attendance_shift_occurrence.dart';

class AttendanceLineDayPending implements Exception {
  const AttendanceLineDayPending();
}

class AttendanceShiftAppendSnapshot {
  AttendanceShiftAppendSnapshot.fromJson(
    Object? raw, {
    required this.workerId,
    required this.date,
  }) {
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['worker_id'] != workerId ||
        raw['work_date'] != date ||
        raw['company_id'] is! String ||
        raw['fingerprint'] is! String ||
        !RegExp(r'^[a-f0-9]{32}$').hasMatch(raw['fingerprint'] as String) ||
        raw['entries'] is! List ||
        raw['sites'] is! List ||
        raw['worker_name'] is! String) {
      throw const FormatException('勤務の状態を確認できません。');
    }
    companyId = raw['company_id'] as String;
    fingerprint = raw['fingerprint'] as String;
    workerName = raw['worker_name'] as String;
    entries = List.unmodifiable([
      for (final row in raw['entries'] as List)
        AttendanceShiftOccurrence.fromRow(
          Map<String, dynamic>.from(row as Map),
          companyId: companyId,
          workerId: workerId,
        ),
    ]);
    sites = List.unmodifiable([
      for (final row in raw['sites'] as List)
        Map<String, String>.unmodifiable({
          'id': (row as Map)['id'] as String,
          'name': row['name'] as String,
        }),
    ]);
  }
  final String workerId, date;
  late final String companyId, fingerprint, workerName;
  late final List<AttendanceShiftOccurrence> entries;
  late final List<Map<String, String>> sites;
}

class AttendanceShiftAppendRepository {
  AttendanceShiftAppendRepository(this.access);
  final AttendanceManagementEntryAccess access;
  Future<AttendanceShiftAppendSnapshot> snapshot(
    String workerId,
    String date,
  ) async => AttendanceShiftAppendSnapshot.fromJson(
    await access.shiftRpc('attendance_shift_append_snapshot', {
      'p_worker_id': workerId,
      'p_work_date': date,
    }),
    workerId: workerId,
    date: date,
  );
  Future<String> submit({
    required AttendanceShiftAppendSnapshot snapshot,
    required String operationId,
    required Map<String, dynamic> values,
    required String signerName,
    required Object signature,
  }) async {
    Object? raw;
    try {
      raw = await access.shiftRpc('submit_attendance_shift_append', {
        'p_operation_id': operationId,
        'p_worker_id': snapshot.workerId,
        'p_work_date': snapshot.date,
        'p_expected_fingerprint': snapshot.fingerprint,
        'p_values': values,
        'p_signer_name': signerName,
        'p_signature_json': signature,
      });
    } on PostgrestException catch (error) {
      if (error.code == '40001' &&
          error.message == 'line_day_must_be_registered_before_night') {
        throw const AttendanceLineDayPending();
      }
      rethrow;
    }
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['operation_id'] != operationId ||
        raw['request_id'] is! String ||
        !const {'submitted', 'approved', 'rejected'}.contains(raw['state'])) {
      throw StateError('申請結果が未確認です。同じ操作を確認せず再作成しないでください。');
    }
    return raw['request_id'] as String;
  }
}

/// Work dates are Japanese calendar dates; UI availability is not authority.
bool isPastAttendanceShiftDate(DateTime selected, {DateTime? now}) {
  final japan = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 9));
  return DateTime(
    selected.year,
    selected.month,
    selected.day,
  ).isBefore(DateTime(japan.year, japan.month, japan.day));
}

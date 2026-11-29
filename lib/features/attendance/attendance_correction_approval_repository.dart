import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';

enum AttendanceApprovalConflictKind { sourceChanged, alreadyDecided }

class AttendanceApprovalConflict implements Exception {
  const AttendanceApprovalConflict(this.kind);
  final AttendanceApprovalConflictKind kind;

  String message({required bool english}) => switch (kind) {
    AttendanceApprovalConflictKind.sourceChanged =>
      english
          ? 'Work or payroll settings changed, so this request has not been applied. Ask the requester to review the details and submit a new request.'
          : '勤務や給与設定が変更されたため、この申請は反映していません。申請者に内容の確認と再申請を依頼してください。',
    AttendanceApprovalConflictKind.alreadyDecided =>
      english
          ? 'The request status has changed. Reload to check its current status.'
          : '申請の状態が変更されています。再読み込みして現在の状態を確認してください。',
  };
}

AttendanceApprovalConflict? attendanceApprovalConflictFrom(Object error) {
  if (error is! PostgrestException) return null;
  if (error.code == '40001' &&
      const {
        'shift_snapshot_changed_before_approval',
        'signed_shift_request_changed',
      }.contains(error.message)) {
    return const AttendanceApprovalConflict(
      AttendanceApprovalConflictKind.sourceChanged,
    );
  }
  if ((error.code == '40001' &&
          error.message == 'shift_request_already_decided') ||
      (error.code == 'P0001' &&
          error.message == 'submitted attendance request not found')) {
    return const AttendanceApprovalConflict(
      AttendanceApprovalConflictKind.alreadyDecided,
    );
  }
  return null;
}

class AttendanceCorrectionApprovalRequest {
  const AttendanceCorrectionApprovalRequest({
    required this.id,
    required this.requestedBy,
    required this.requestedByName,
    required this.itemCount,
    required this.signerName,
    required this.submittedAt,
  });

  final String id;
  final String requestedBy;
  final String requestedByName;
  final int itemCount;
  final String signerName;
  final DateTime? submittedAt;
}

class AttendanceCorrectionApprovalItem {
  const AttendanceCorrectionApprovalItem({
    required this.id,
    required this.attendanceEntryId,
    required this.originalSnapshot,
    required this.proposedSnapshot,
    required this.changeSummary,
  });

  final String id;
  final String attendanceEntryId;
  final Map<String, dynamic> originalSnapshot;
  final Map<String, dynamic> proposedSnapshot;
  final String changeSummary;
}

class AttendanceCorrectionApprovalRepository {
  AttendanceCorrectionApprovalRepository._(this._client);

  final SupabaseClient _client;

  static AttendanceCorrectionApprovalRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return AttendanceCorrectionApprovalRepository._(client);
  }

  Future<List<AttendanceCorrectionApprovalRequest>> loadPending() async {
    final rows = await _client.rpc('pending_attendance_correction_rows');
    return [
      for (final raw in (rows as List<dynamic>))
        AttendanceCorrectionApprovalRequest(
          id: (raw as Map)['request_id']?.toString() ?? '',
          requestedBy: raw['requested_by']?.toString() ?? '',
          requestedByName: raw['requested_by_name']?.toString() ?? 'SKOユーザー',
          itemCount: (raw['item_count'] as num?)?.toInt() ?? 0,
          signerName: raw['signer_name']?.toString() ?? '',
          submittedAt: DateTime.tryParse(raw['submitted_at']?.toString() ?? ''),
        ),
    ].where((item) => item.id.isNotEmpty).toList();
  }

  Future<List<AttendanceCorrectionApprovalItem>> loadItems(
    String requestId,
  ) async {
    final rows = await _client.rpc(
      'attendance_correction_item_rows',
      params: {'p_request_id': requestId},
    );

    return [
      for (final raw in (rows as List<dynamic>))
        AttendanceCorrectionApprovalItem(
          id: (raw as Map)['item_id']?.toString() ?? '',
          attendanceEntryId: raw['attendance_entry_id']?.toString() ?? '',
          originalSnapshot: raw['original_snapshot'] is Map
              ? Map<String, dynamic>.from(raw['original_snapshot'] as Map)
              : const {},
          proposedSnapshot: raw['proposed_snapshot'] is Map
              ? Map<String, dynamic>.from(raw['proposed_snapshot'] as Map)
              : const {},
          changeSummary: raw['change_summary']?.toString() ?? '',
        ),
    ].where((item) => item.id.isNotEmpty).toList();
  }

  Future<String> decide({
    required String requestId,
    required bool approve,
    String? note,
  }) async {
    Object? value;
    final params = <String, dynamic>{
      'p_request_id': requestId,
      'p_decision': approve ? 'approve' : 'reject',
      'p_note': note?.trim(),
    };
    try {
      value = await _client.rpc(
        'decide_attendance_shift_append_request',
        params: params,
      );
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202' && error.code != '42883') {
        throw attendanceApprovalConflictFrom(error) ?? error;
      }
      try {
        value = await _client.rpc(
          'decide_attendance_correction_request',
          params: params,
        );
      } on PostgrestException catch (legacyError) {
        throw attendanceApprovalConflictFrom(legacyError) ?? legacyError;
      }
    }
    return value?.toString() ?? '';
  }
}

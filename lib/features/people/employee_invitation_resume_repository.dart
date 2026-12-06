import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import '../referrals/app_installation_invitation.dart';
import 'employee_invite_sms.dart';

class EmployeeInvitationResume {
  EmployeeInvitationResume.fromJson(Object? raw, {required String workerId}) {
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['worker_id'] != workerId ||
        raw['invitation_id'] is! String ||
        raw['status'] is! String ||
        raw['phone'] is! String ||
        raw['expires_at'] is! String ||
        raw['can_extend'] is! bool ||
        raw['can_continue'] is! bool ||
        raw['legacy_without_auth'] is! bool ||
        raw['password_reissued'] != false ||
        raw['sms_delivery'] != 'unknown') {
      throw StateError('招待の状態を確認できませんでした。');
    }
    invitationId = raw['invitation_id'] as String;
    employeeInvitationDeviceSelectionLink(
      invitationId,
    ); // validates UUID before URL creation
    this.workerId = workerId;
    phone = raw['phone'] as String;
    status = raw['status'] as String;
    expectedExpiry = raw['expires_at'] as String;
    expiresAt = DateTime.parse(expectedExpiry);
    canExtend = raw['can_extend'] as bool;
    canContinue = raw['can_continue'] as bool;
    legacyWithoutAuth = raw['legacy_without_auth'] as bool;
    if ((canContinue &&
            !const {
              'invited',
              'password_changed',
              'profile_pending',
              'approval_pending',
            }.contains(status)) ||
        (canExtend && status != 'invited')) {
      throw StateError('招待の状態を確認できませんでした。');
    }
  }
  late final String workerId, invitationId, phone, status, expectedExpiry;
  late final DateTime expiresAt;
  late final bool canExtend, canContinue, legacyWithoutAuth;
  bool get pending => status == 'invited';
  String get guideSms {
    final link = employeeInvitationDeviceSelectionLink(invitationId);
    return skoBilingualGuideLinks(
      (pending ? link : link.replace(queryParameters: {'continue': '1'}))
          .toString(),
    );
  }
}

abstract class EmployeeInvitationResumeGateway {
  Future<EmployeeInvitationResume?> load(String workerId);
  Future<EmployeeInvitationResume> extend(
    EmployeeInvitationResume invitation,
    String eventId,
  );
  Future<void> retireLegacy(
    EmployeeInvitationResume invitation,
    String eventId,
  );
}

class EmployeeInvitationResumeRepository
    implements EmployeeInvitationResumeGateway {
  EmployeeInvitationResumeRepository(this.client);
  final SupabaseClient client;
  static EmployeeInvitationResumeRepository? maybeCreate() =>
      SupabaseBackend.isInitialized &&
          SupabaseBackend.client.auth.currentSession != null
      ? EmployeeInvitationResumeRepository(SupabaseBackend.client)
      : null;
  Future<Object?> _rpc(String name, Map<String, dynamic> params) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください。');
    }
    final result = await client
        .rpc(name, params: params)
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('ログイン情報が変わりました。画面を開き直してください。');
    }
    return result;
  }

  @override
  Future<EmployeeInvitationResume?> load(String workerId) async {
    final raw = await _rpc('employee_invitation_delivery_context', {
      'p_worker_id': workerId,
    });
    return raw == null
        ? null
        : EmployeeInvitationResume.fromJson(raw, workerId: workerId);
  }

  @override
  Future<void> retireLegacy(
    EmployeeInvitationResume invitation,
    String eventId,
  ) async {
    if (!invitation.legacyWithoutAuth) throw StateError('この招待は解除対象ではありません。');
    final raw = await _rpc('retire_expired_legacy_employee_invitation', {
      'p_worker_id': invitation.workerId,
      'p_invitation_id': invitation.invitationId,
      'p_expected_expiry': invitation.expectedExpiry,
      'p_event_id': eventId,
    });
    if (raw is! Map ||
        raw['worker_id'] != invitation.workerId ||
        raw['invitation_id'] != invitation.invitationId ||
        raw['retired'] != true ||
        raw['password_changed'] != false) {
      throw StateError('旧招待の解除結果を確認できませんでした。');
    }
  }

  @override
  Future<EmployeeInvitationResume> extend(
    EmployeeInvitationResume invitation,
    String eventId,
  ) async {
    if (!invitation.pending || !invitation.canExtend) {
      throw StateError('この招待の期限は延長できません。');
    }
    final raw = await _rpc('extend_unstarted_employee_invitation', {
      'p_worker_id': invitation.workerId,
      'p_invitation_id': invitation.invitationId,
      'p_expected_expiry': invitation.expectedExpiry,
      'p_event_id': eventId,
    });
    final result = EmployeeInvitationResume.fromJson(
      raw,
      workerId: invitation.workerId,
    );
    if (result.invitationId != invitation.invitationId ||
        !result.pending ||
        result.expiresAt.isBefore(invitation.expiresAt)) {
      throw StateError('招待の更新結果を確認できません。再作成せず状態を確認してください。');
    }
    return result;
  }
}

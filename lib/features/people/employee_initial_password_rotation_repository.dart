import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import '../referrals/app_installation_invitation.dart';
import 'employee_invite_sms.dart';

class EmployeeInitialPasswordRotationResult {
  EmployeeInitialPasswordRotationResult.fromJson(
    Object? raw, {
    required this.workerId,
    required this.invitationId,
    required this.operationId,
  }) {
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['worker_id'] != workerId ||
        raw['invitation_id'] != invitationId ||
        raw['operation_id'] != operationId ||
        raw['sms_sent'] != false ||
        !const {
          'applied',
          'unconfirmed',
          'reserved',
          'processing',
          'superseded',
          'expired',
        }.contains(raw['state'])) {
      throw StateError('再発行の結果を確認できません。');
    }
    state = raw['state'] as String;
    final secret = raw['temporary_password'];
    if (secret != null &&
        (state != 'applied' ||
            secret is! String ||
            !RegExp(r'^[A-Za-z0-9-]{12,80}$').hasMatch(secret) ||
            raw['phone'] is! String ||
            !RegExp(r'^\+81[789]0\d{8}$').hasMatch(raw['phone'] as String))) {
      throw StateError('再発行の結果を確認できません。');
    }
    temporaryPassword = secret as String?;
    phone = raw['phone'] as String?;
    employeeInvitationDeviceSelectionLink(invitationId);
  }
  final String workerId, invitationId, operationId;
  late final String state;
  late final String? temporaryPassword, phone;
  bool get canCompose =>
      state == 'applied' && temporaryPassword != null && phone != null;
  String get sms {
    if (!canCompose) throw StateError('初回パスワードは保存されていません。');
    return '${skoBilingualGuideLinks(employeeInvitationDeviceSelectionLink(invitationId).toString())}\n\n'
        '初回ログインパスワード / First sign-in password\n\n$temporaryPassword';
  }
}

abstract class EmployeeInitialPasswordRotationGateway {
  Future<bool> eligible(String workerId, String invitationId);
  Future<EmployeeInitialPasswordRotationResult> reissue(
    String workerId,
    String invitationId,
    String operationId,
  );
  Future<EmployeeInitialPasswordRotationResult> inspect(
    String workerId,
    String invitationId,
    String operationId,
  );
}

class EmployeeInitialPasswordRotationRepository
    implements EmployeeInitialPasswordRotationGateway {
  EmployeeInitialPasswordRotationRepository(this.client);
  final SupabaseClient client;
  static EmployeeInitialPasswordRotationRepository? maybeCreate() =>
      SupabaseBackend.isInitialized &&
          SupabaseBackend.client.auth.currentSession != null
      ? EmployeeInitialPasswordRotationRepository(SupabaseBackend.client)
      : null;
  String _token() {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください。');
    }
    return session.accessToken;
  }

  void _unchanged(String token) {
    if (client.auth.currentSession?.accessToken != token) {
      throw StateError('ログイン情報が変わりました。画面を開き直してください。');
    }
  }

  Future<String> _company(String token) async {
    final value = await client
        .rpc('employee_registration_context61')
        .setHeader('Authorization', 'Bearer $token');
    _unchanged(token);
    if (value is! Map ||
        value['contract_version'] != 1 ||
        value['actor_id'] != client.auth.currentUser?.id ||
        !['read', 'edit'].contains(value['employee_register_access']) ||
        value['employee_register_admin'] is! bool ||
        (value['employee_register_admin'] == true &&
            value['employee_register_access'] != 'edit') ||
        value['company_id'] is! String ||
        !RegExp(
          r'^[a-f0-9-]{36}$',
          caseSensitive: false,
        ).hasMatch(value['company_id'] as String)) {
      throw StateError('従業員登録の会社を確認できません。');
    }
    return value['company_id'] as String;
  }

  @override
  Future<bool> eligible(String workerId, String invitationId) async {
    final token = _token();
    final company = await _company(token);
    final value = await client
        .rpc(
          'employee_rotation_context61',
          params: {
            'p_company_id': company,
            'p_worker_id': workerId,
            'p_invitation_id': invitationId,
          },
        )
        .setHeader('Authorization', 'Bearer $token');
    _unchanged(token);
    if (value is! Map ||
        value['contract_version'] != 1 ||
        value['worker_id'] != workerId ||
        value['invitation_id'] != invitationId ||
        value['can_reissue'] is! bool ||
        value['password_recovered'] != false ||
        value['sms_sent'] != false) {
      throw StateError('再発行の可否を確認できません。');
    }
    return value['can_reissue'] as bool;
  }

  @override
  Future<EmployeeInitialPasswordRotationResult> reissue(
    String workerId,
    String invitationId,
    String operationId,
  ) async {
    final token = _token();
    final company = await _company(token);
    // One invoke per explicit action. Never retry or rotate on a status read.
    final response = await client.functions.invoke(
      'reissue-employee-initial-password',
      headers: {'Authorization': 'Bearer $token'},
      body: {
        'workerId': workerId,
        'invitationId': invitationId,
        'operationId': operationId,
        'confirmNewInitialPassword': true,
        'companyId': company,
      },
    );
    _unchanged(token);
    return EmployeeInitialPasswordRotationResult.fromJson(
      response.data,
      workerId: workerId,
      invitationId: invitationId,
      operationId: operationId,
    );
  }

  @override
  Future<EmployeeInitialPasswordRotationResult> inspect(
    String workerId,
    String invitationId,
    String operationId,
  ) async {
    final token = _token();
    final value = await client
        .rpc(
          'employee_rotation_ticket_status61',
          params: {'p_operation_id': operationId},
        )
        .setHeader('Authorization', 'Bearer $token');
    _unchanged(token);
    return EmployeeInitialPasswordRotationResult.fromJson(
      value,
      workerId: workerId,
      invitationId: invitationId,
      operationId: operationId,
    );
  }
}

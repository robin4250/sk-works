import 'invitation_registration_state131.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import 'app_auth_mutation_gateway.dart';
import '../../international/countries/jp/japan_phone_rules.dart';

class EmployeeOnboardingState {
  const EmployeeOnboardingState({
    required this.inviteId,
    required this.companyId,
    required this.workerId,
    required this.name,
    required this.phone,
    required this.status,
    required this.passwordChanged,
    this.claimedExistingAccount = false,
    this.expiresAt,
  });

  final String inviteId;
  final String companyId;
  final String workerId;
  final String name;
  final String phone;
  final String status;
  final bool passwordChanged;
  final bool claimedExistingAccount;
  final DateTime? expiresAt;

  bool get needsPrimaryPassword =>
      status == 'invited' || status == 'password_changed';
  bool get needsProfile => status == 'profile_pending';
  bool get awaitingApproval => status == 'approval_pending';
}

class SecureOnboardingRepository {
  SecureOnboardingRepository._(this._client);
  SecureOnboardingRepository.forClient(this._client);
  SupabaseClient get ownerClient => _client;

  final SupabaseClient _client;
  AppAuthMutationGateway get _auth => AppAuthMutationGateway.forClient(_client);

  static SecureOnboardingRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    return SecureOnboardingRepository._(SupabaseBackend.client);
  }

  User? get currentUser => _client.auth.currentUser;

  static String normalizeJapanesePhoneValue(String raw) =>
      JapanPhoneRules.normalize(raw);

  static bool isSupportedJapaneseMobileValue(String raw) =>
      JapanPhoneRules.isSupportedMobile(raw);

  String normalizeJapanesePhone(String raw) => normalizeJapanesePhoneValue(raw);

  Future<bool> registerAdmin({
    required String phone,
    required String password,
    String? captchaToken,
  }) async {
    final normalized = normalizeJapanesePhone(phone);
    final established = await _auth.signUp(
      phone: normalized,
      password: password,
      captchaToken: captchaToken,
      data: const {'sko_registration_type': 'admin'},
    );
    return established;
  }

  Future<void> registerApprovedPhone({
    required String phone,
    required String password,
    required String approvalCode,
  }) async {
    try {
      await _client.functions
          .invoke(
            'register-approved-phone',
            body: {
              'phone': normalizeJapanesePhone(phone),
              'password': password,
              'approvalCode': approvalCode,
            },
          )
          .timeout(const Duration(seconds: 20));
    } on FunctionException {
      throw const AuthException(
        '登録できませんでした。電話番号と承認コードを確認してください。登録済みの方はログインしてください。',
      );
    }
  }

  Future<void> resendSmsCode({
    required String phone,
    String? captchaToken,
  }) async {
    await _client.auth.resend(
      type: OtpType.sms,
      phone: normalizeJapanesePhone(phone),
      captchaToken: captchaToken,
    );
  }

  Future<void> verifySmsCode({
    required String phone,
    required String code,
    String? captchaToken,
  }) async {
    await _auth.verifySmsCode(
      phone: normalizeJapanesePhone(phone),
      token: code.trim(),
      captchaToken: captchaToken,
    );
  }

  /// Existing email/password accounts only: never creates or links an identity.
  Future<void> signInWithEmail({
    required String email,
    required String password,
    String? captchaToken,
  }) async {
    final normalized = email.trim();
    if (!isSupportedEmailValue(normalized)) {
      throw ArgumentError('invalid email');
    }
    await _auth.signInWithPassword(
      email: normalized,
      password: password,
      captchaToken: captchaToken,
    );
  }

  static bool isSupportedEmailValue(String raw) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(raw.trim());

  Future<void> signInWithPhone({
    required String phone,
    required String password,
    String? captchaToken,
    String? employeeInviteId,
  }) async {
    final normalized = normalizeJapanesePhone(phone);
    const employeeGatewayKey = String.fromEnvironment(
      'SKO_EMPLOYEE_LOGIN_GATEWAY_ANON_JWT',
    );
    if (RegExp(
      r'^SKO-B-[ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789]{14}$',
    ).hasMatch(password)) {
      if (employeeGatewayKey.isEmpty) {
        throw StateError('このアプリでは従業員の初回ログインを利用できません。配布された最新版を確認してください。');
      }
      await _auth.signInThroughBroker(() async {
        final response = await _client.functions
            .invoke(
              'employee-first-login',
              headers: {'Authorization': 'Bearer $employeeGatewayKey'},
              body: {
                'phone': normalized,
                'password': password,
                if (employeeInviteId != null) 'inviteId': employeeInviteId,
              },
            )
            .timeout(const Duration(seconds: 30));
        final data = response.data;
        final session = data is Map<String, dynamic>
            ? Session.fromJson(data)
            : null;
        if (session == null ||
            session.refreshToken?.isNotEmpty != true ||
            session.user.appMetadata['sko_employee_bootstrap'] != true) {
          throw StateError('従業員の初回ログインを確認できませんでした。');
        }
        return session;
      }, isCurrent: () => _client.auth.currentSession == null);
      return;
    }
    await _auth.signInWithPassword(
      phone: normalized,
      password: password,
      captchaToken: captchaToken,
    );
  }

  /// Prepare an invitation without granting the invited company membership.
  /// Authentication and password validation remain in Edge/GoTrue.
  Future<void> prepareInvitationRegistration131({
    required String code,
    required String phone,
    required String password,
  }) async {
    final normalized = normalizeJapanesePhone(phone);
    const preparationGatewayKey131 = String.fromEnvironment(
      'SKO_EMPLOYEE_LOGIN_GATEWAY_ANON_JWT',
    );
    await _auth.signInThroughBroker(() async {
      final response = await _client.functions
          .invoke(
            'prepare-invitation-registration131',
            headers: preparationGatewayKey131.isEmpty
                ? null
                : {'Authorization': 'Bearer $preparationGatewayKey131'},
            body: {'code': code, 'phone': normalized, 'password': password},
          )
          .timeout(const Duration(seconds: 30));
      final data = response.data;
      final session = data is Map<String, dynamic>
          ? Session.fromJson(data)
          : null;
      final registration = data is Map ? data['registration'] : null;
      if (session == null ||
          session.refreshToken?.isNotEmpty != true ||
          registration is! Map ||
          registration['phone'] is! String ||
          normalizeJapanesePhone(registration['phone'] as String) !=
              normalized ||
          ((session.user.phone?.isNotEmpty ?? false) &&
              normalizeJapanesePhone(session.user.phone!) != normalized) ||
          registration['state'] != 'pending_approval' ||
          !const {
            'employee',
            'viewer',
            'sko',
            'trade',
          }.contains(registration['kind']) ||
          registration['id'] is! String ||
          !RegExp(
            r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
          ).hasMatch(registration['id'] as String)) {
        throw StateError('Invitation preparation could not be verified.');
      }
      return session;
    }, isCurrent: () => _client.auth.currentSession == null);
  }

  Future<InvitationRegistrationState131>
  invitationRegistrationState131() async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('Sign in again.');
    }
    final raw = await _client
        .rpc('invitation_registration_gate131')
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('Registration session changed.');
    }
    return InvitationRegistrationState131.fromJson(raw);
  }

  Future<void> refreshExpiredSession131() async {
    if (_client.auth.currentSession?.isExpired != true) return;
    await _auth.refreshCurrentSession131();
  }

  Future<void> updatePrimaryPassword(String password) async {
    if (password.length < 8) {
      throw StateError('password must be at least 8 characters');
    }
    await _auth.updateUser(UserAttributes(password: password));
  }

  Future<EmployeeOnboardingState?> employeeOnboardingState() async {
    if (_client.auth.currentUser == null) return null;
    final value = await _client.rpc('employee_onboarding_state');
    if (value == null || value is! Map) return null;
    final row = Map<String, dynamic>.from(value);
    final inviteId = row['invite_id']?.toString() ?? '';
    if (inviteId.isEmpty) return null;
    return EmployeeOnboardingState(
      inviteId: inviteId,
      companyId: row['company_id']?.toString() ?? '',
      workerId: row['worker_id']?.toString() ?? '',
      name: row['name']?.toString() ?? '',
      phone: row['phone']?.toString() ?? '',
      status: row['status']?.toString() ?? 'invited',
      passwordChanged: row['password_changed_at'] != null,
      claimedExistingAccount: row['claimed_existing_account'] == true,
      expiresAt: DateTime.tryParse(row['expires_at']?.toString() ?? ''),
    );
  }

  Future<void> claimEmployeeInvite(String token) async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください。');
    }
    final inviteId = await _client
        .rpc(
          'claim_employee_invite_as_existing_account',
          params: {'p_token': token},
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_client.auth.currentUser?.id != session.user.id ||
        inviteId is! String ||
        inviteId.isEmpty) {
      throw StateError('招待の受領を確認できませんでした。');
    }
  }

  Future<void> setEmployeePrimaryPassword(String password) async {
    final accessToken = _client.auth.currentSession?.accessToken;
    if (accessToken == null) throw StateError('authentication required');
    var revoked = false;
    final subscription = _client.auth.onAuthStateChange.listen(
      (state) {
        if (state.session?.accessToken != accessToken) revoked = true;
      },
      onError: (Object error) {
        revoked = true;
      },
    );
    try {
      final state = await _client
          .rpc('employee_onboarding_state')
          .setHeader('Authorization', 'Bearer $accessToken');
      if (revoked ||
          _client.auth.currentSession?.accessToken != accessToken ||
          state is! Map ||
          state['invite_id'] is! String ||
          (state['invite_id'] as String).isEmpty ||
          !const {
            'invited',
            'password_changed',
            'profile_pending',
          }.contains(state['status'])) {
        throw StateError('有効な初回登録がありません。管理者に確認してください。');
      }
      if (state['status'] == 'invited') {
        final expiresAt = DateTime.tryParse(
          state['expires_at']?.toString() ?? '',
        );
        if (expiresAt == null || !expiresAt.isAfter(DateTime.now())) {
          throw StateError('初回登録の期限が切れています。管理者に再発行を依頼してください。');
        }
      }
      // This check reduces stale-screen updates; Auth and the marker remain
      // separate operations. It is not an atomic server-side expiry guarantee.
      await updatePrimaryPassword(password);
      if (revoked || _client.auth.currentSession?.accessToken != accessToken) {
        throw StateError('ログイン状態が変わりました。初回登録を開き直してください。');
      }
      await _client
          .rpc('mark_employee_initial_password_changed')
          .setHeader('Authorization', 'Bearer $accessToken');
      if (revoked || _client.auth.currentSession?.accessToken != accessToken) {
        throw StateError('ログイン状態が変わりました。初回登録を開き直してください。');
      }
    } finally {
      await subscription.cancel();
    }
  }

  Future<bool> secondaryPasswordConfigured({String? accessToken}) async {
    if (accessToken == null && _client.auth.currentUser == null) return false;
    if (accessToken != null && accessToken.isEmpty) {
      throw StateError('Missing captured session');
    }
    final request = _client.rpc<bool>('secondary_password_configured');
    return await (accessToken == null
        ? request
        : request.setHeader('Authorization', 'Bearer $accessToken'));
  }

  Future<void> setSecondaryPassword(
    String password, {
    String? accessToken,
  }) async {
    if (accessToken != null && accessToken.isEmpty) {
      throw StateError('Missing captured session');
    }
    final request = _client.rpc(
      'set_secondary_password',
      params: {'p_password': password},
    );
    await (accessToken == null
        ? request
        : request.setHeader('Authorization', 'Bearer $accessToken'));
  }

  Future<bool> verifySecondaryPassword(
    String password, {
    String? accessToken,
  }) async {
    if (accessToken != null && accessToken.isEmpty) {
      throw StateError('Missing captured session');
    }
    final request = _client.rpc(
      'verify_secondary_password',
      params: {'p_password': password},
    );
    final value = await (accessToken == null
        ? request
        : request.setHeader('Authorization', 'Bearer $accessToken'));
    return value == true;
  }

  Future<bool> hasArchivedRetirement(String actorId) async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != actorId) {
      return false;
    }
    try {
      final entries = await _client
          .rpc('retirement_vault_list_mine')
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
      return _client.auth.currentSession?.accessToken == session.accessToken &&
          entries is List &&
          entries.isNotEmpty;
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202' || error.code == '42883') return false;
      rethrow;
    }
  }

  Future<({bool exists, bool needsAdminSetupCheck})>
  activeCompanySetupScope() async {
    final session = _client.auth.currentSession;
    if (session == null) return (exists: false, needsAdminSetupCheck: false);
    final rows = await _client
        .from('company_members')
        .select('company_id,role')
        .eq('user_id', session.user.id)
        .isFilter('employment_ended_at', null)
        .limit(2)
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_client.auth.currentUser?.id != session.user.id) {
      throw StateError('ログイン状態を確認してください。');
    }
    final role = rows.length == 1 ? rows.single['role'] : null;
    return (
      exists: rows.isNotEmpty,
      needsAdminSetupCheck:
          rows.isNotEmpty &&
          !const {'manager', 'worker', 'member', 'viewer'}.contains(role),
    );
  }

  Future<void> completeCompanyProfile({
    required String displayName,
    required String companyName,
    String? postalCode,
    String? address,
    String? phone,
    String? fax,
    String? email,
    String? bankName,
    String? bankBranch,
    String? bankAccountType,
    String? bankAccountNumber,
    String? bankAccountHolder,
  }) async {
    await _client.rpc(
      'complete_initial_company_profile',
      params: {
        'p_display_name': displayName.trim(),
        'p_company_name': companyName.trim(),
        'p_postal_code': _nullable(postalCode),
        'p_address': _nullable(address),
        'p_phone': _nullable(phone),
        'p_fax': _nullable(fax),
        'p_email': _nullable(email),
        'p_bank_name': _nullable(bankName),
        'p_bank_branch': _nullable(bankBranch),
        'p_bank_account_type': _nullable(bankAccountType),
        'p_bank_account_number': _nullable(bankAccountNumber),
        'p_bank_account_holder': _nullable(bankAccountHolder),
      },
    );
  }

  bool get companySetupDeferred =>
      _client.auth.currentUser?.userMetadata?['sko_company_setup_deferred'] ==
      true;

  Future<void> setCompanySetupDeferred(bool value) async {
    final current = _client.auth.currentUser;
    final metadata = Map<String, dynamic>.from(
      current?.userMetadata ?? const {},
    );
    metadata['sko_company_setup_deferred'] = value;
    await _auth.updateUser(UserAttributes(data: metadata));
  }

  Future<void> signOut() => _auth.signOut();

  String? _nullable(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }
}

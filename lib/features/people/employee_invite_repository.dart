import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import 'invitation_session_drafts.dart';
import 'employee_registration_progress.dart';
import 'member_card_permission.dart';
export 'employee_registration_progress.dart';

class MemberInvitationCardOptions {
  MemberInvitationCardOptions._(
    this.companyId,
    Set<String> keys,
    this._sessionKey,
  ) : cardKeys = Set.unmodifiable(keys);

  final String companyId;
  final Set<String> cardKeys;
  final String _sessionKey;

  factory MemberInvitationCardOptions.fromJson(
    Object? raw, {
    required String sessionKey,
  }) {
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        !registrationUuid(raw['company_id']) ||
        raw['cards'] is! List) {
      throw StateError('招待のカード設定を確認できませんでした。');
    }
    final keys = raw['cards'] as List;
    if (keys.isEmpty ||
        keys.any((value) => value is! String) ||
        keys.toSet().length != keys.length ||
        keys.toSet().difference(knownMemberCardKeys).isNotEmpty) {
      throw StateError('招待のカード設定を確認できませんでした。');
    }
    return MemberInvitationCardOptions._(
      raw['company_id'] as String,
      keys.cast<String>().toSet(),
      sessionKey,
    );
  }
}

class MemberInvitationOutcomeUnconfirmed implements Exception {
  const MemberInvitationOutcomeUnconfirmed();
  @override
  String toString() => '招待の作成結果を確認できません。従業員一覧で招待状態を確認してください。';
}

class ApprovalAssigneeOption {
  const ApprovalAssigneeOption({
    required this.userId,
    required this.displayName,
    required this.role,
  });

  final String userId;
  final String displayName;
  final String role;
}

class EmployeeInviteResult {
  const EmployeeInviteResult({
    required this.inviteId,
    required this.name,
    required this.phone,
    required this.temporaryPassword,
    required this.qrPayload,
    this.smsSent = false,
    this.testFlightUrl,
    this.googlePlayUrl,
    this.webUrl,
    this.deliveryMessage,
  });

  final String inviteId;
  final String name;
  final String phone;
  final String temporaryPassword;
  final String qrPayload;
  final bool smsSent;
  final String? testFlightUrl;
  final String? googlePlayUrl;
  final String? webUrl;
  final String? deliveryMessage;
}

class InitialRegistrationEmployee {
  const InitialRegistrationEmployee({
    required this.id,
    required this.name,
    required this.phone,
    required this.invited,
    this.progress = EmployeeRegistrationProgress.unverified,
    this.registrationBasis = 'unverified',
    this.initialPasswordExpired = false,
    this.invitationId,
    this.invitationStatus,
    this.registrationFacts,
    this.workerActive,
    this.hasActiveMembership,
  });

  final String id;
  final String name;
  final String phone;
  final bool invited;
  final EmployeeRegistrationProgress progress;
  final String registrationBasis;
  final bool initialPasswordExpired;
  final String? invitationId;
  final EmployeeInvitationStatus? invitationStatus;
  final EmployeeRegistrationFacts? registrationFacts;
  final bool? workerActive, hasActiveMembership;
  bool? get hasSignedIn {
    final facts = registrationFacts;
    if (facts == null || !facts.authActivityVisible) return null;
    if (facts.lastSignInAt != null) return true;
    if (workerActive == true &&
        progress != EmployeeRegistrationProgress.needsReview &&
        progress != EmployeeRegistrationProgress.unverified) {
      return false;
    }
    return null;
  }

  bool get supportComplete =>
      progress == EmployeeRegistrationProgress.registered &&
      workerActive == true &&
      hasActiveMembership == true &&
      registrationFacts?.accountActive == true &&
      registrationFacts?.initialSetup?.isComplete == true;
}

class EmployeeInviteRepository {
  EmployeeInviteRepository._(this._client);
  EmployeeInviteRepository.forTesting(this._client);

  final SupabaseClient _client;
  String? get actorId => _client.auth.currentUser?.id;
  String get sessionKey =>
      '$actorId/${_client.auth.currentSession?.accessToken}';
  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;
  Future<List<InitialRegistrationEmployee>>? _employeeReadInFlight;
  String? _employeeReadSession;
  String? _registrationAccess, _registrationCompany, _registrationSession;
  bool _registrationAdmin = false;
  bool get registrationCanEdit =>
      _registrationSession == sessionKey && _registrationAccess == 'edit';
  bool get registrationIsAdministrator =>
      _registrationSession == sessionKey && _registrationAdmin;
  String? get registrationCompanyId =>
      _registrationSession == sessionKey ? _registrationCompany : null;

  void clearRegistrationSecrets() => _sessionDrafts.clear();

  Future<void> requireRegistrationEdit() async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      clearRegistrationSecrets();
      throw StateError('ログイン状態を確認してください。');
    }
    final key = sessionKey;
    final company = _registrationCompany;
    var changed = false;
    final subscription = authChanges.listen((event) {
      if ('${event.session?.user.id}/${event.session?.accessToken}' != key) {
        changed = true;
      }
    });
    try {
      // Checking edit access must not recalculate every employee's documents.
      final context = await _client
          .rpc('employee_registration_context61')
          .setHeader('x-sko-card-contract', '142')
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
      if (changed || sessionKey != key) {
        throw StateError('ログイン情報が変わりました。画面を開き直してください。');
      }
      if (context is! Map ||
          context['contract_version'] != 1 ||
          context['actor_id'] != session.user.id ||
          !registrationUuid(context['company_id']) ||
          !['read', 'edit'].contains(context['employee_register_access']) ||
          context['employee_register_admin'] is! bool ||
          (context['employee_register_admin'] == true &&
              context['employee_register_access'] != 'edit')) {
        throw const FormatException('Registration capability is invalid.');
      }
      if (company != null && company != context['company_id']) {
        throw StateError('従業員の登録状況が変わりました。画面を開き直してください。');
      }
      if (context['employee_register_access'] != 'edit') {
        throw StateError('従業員登録の編集権限を確認してください。');
      }
      _registrationAccess = 'edit';
      _registrationAdmin = context['employee_register_admin'] as bool;
      _registrationCompany = context['company_id'] as String;
      _registrationSession = key;
    } catch (_) {
      _registrationAccess = null;
      _registrationAdmin = false;
      _registrationCompany = null;
      _registrationSession = null;
      clearRegistrationSecrets();
      rethrow;
    } finally {
      await subscription.cancel();
    }
  }

  static final _sessionDrafts = InvitationSessionDrafts<EmployeeInviteResult>();
  static final _unconfirmedWorkerInvitations = <String>{};
  static String? _unconfirmedSession;

  static EmployeeInviteRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    if (SupabaseBackend.client.auth.currentUser == null) return null;
    return EmployeeInviteRepository._(SupabaseBackend.client);
  }

  Future<List<ApprovalAssigneeOption>> loadCurrentApprovalAssignees() async {
    final value = await _client.rpc('company_approval_assignee_rows');
    if (value is! List) return const [];

    return [
      for (final raw in value)
        if (raw is Map && raw['is_assignee'] == true)
          ApprovalAssigneeOption(
            userId: raw['user_id']?.toString() ?? '',
            displayName: raw['display_name']?.toString() ?? 'SKOユーザー',
            role: raw['role']?.toString() ?? 'manager',
          ),
    ].where((item) => item.userId.isNotEmpty).toList(growable: false);
  }

  Future<void> registerEmployee({
    required String name,
    required String phone,
  }) async {
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    if (trimmedName.isEmpty || trimmedPhone.isEmpty) {
      throw StateError('名前と電話番号を入力してください。');
    }

    await requireRegistrationEdit();
    try {
      await _client.rpc(
        'preregister_employee61',
        params: {
          'p_company_id': registrationCompanyId,
          'p_name': trimmedName,
          'p_phone': trimmedPhone,
        },
      );
    } on PostgrestException catch (error) {
      if ((error.message.contains('employee phone already registered') ||
          error.message == 'employee_already_registered')) {
        throw StateError('この電話番号の従業員はすでに登録されています。');
      }
      rethrow;
    }
  }

  Future<String> loadTestFlightUrl() async {
    final raw = await _client.rpc('initial_registration_distribution_settings');
    final map = raw is Map
        ? Map<String, dynamic>.from(raw)
        : const <String, dynamic>{};
    return map['testflight_url']?.toString() ?? '';
  }

  Future<void> saveTestFlightUrl(String value) async {
    await _client.rpc(
      'save_initial_registration_distribution_settings',
      params: {'p_testflight_url': value.trim()},
    );
  }

  Future<List<InitialRegistrationEmployee>> loadRegisteredEmployees() {
    final key = sessionKey;
    if (_employeeReadInFlight != null && _employeeReadSession == key) {
      return _employeeReadInFlight!;
    }
    final future = _loadRegisteredEmployees();
    _employeeReadInFlight = future;
    _employeeReadSession = key;
    return future.whenComplete(() {
      if (identical(_employeeReadInFlight, future)) {
        _employeeReadInFlight = null;
        _employeeReadSession = null;
      }
    });
  }

  Future<List<InitialRegistrationEmployee>> _loadRegisteredEmployees() async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください。');
    }
    final key = sessionKey;
    var changed = false;
    final subscription = authChanges.listen((event) {
      if ('${event.session?.user.id}/${event.session?.accessToken}' != key) {
        changed = true;
      }
    });
    void current() {
      if (changed || sessionKey != key) {
        throw StateError('ログイン情報が変わりました。画面を開き直してください。');
      }
    }

    try {
      Object? raw;
      String? observedCompany;
      var activeRpc = 'employee_registration_context61';
      try {
        final context = await _client
            .rpc('employee_registration_context61')
            .setHeader('x-sko-card-contract', '142')
            .setHeader('Authorization', 'Bearer ${session.accessToken}');
        current();
        if (context is! Map ||
            context['contract_version'] != 1 ||
            context['actor_id'] != session.user.id ||
            !registrationUuid(context['company_id']) ||
            !['read', 'edit'].contains(context['employee_register_access']) ||
            context['employee_register_admin'] is! bool ||
            (context['employee_register_admin'] == true &&
                context['employee_register_access'] != 'edit')) {
          throw const FormatException('Registration company is invalid.');
        }
        observedCompany = context['company_id'] as String;
        try {
          activeRpc = 'employee_registration_progress76';
          raw = await _client
              .rpc(
                'employee_registration_progress76',
                params: {'p_company_id': context['company_id']},
              )
              .setHeader('X-SKO-Employee-Card-Contract', '1')
              .setHeader('x-sko-card-contract', '142')
              .setHeader('Authorization', 'Bearer ${session.accessToken}');
          current();
          if (raw is! Map ||
              raw['progress_details_version'] != 1 ||
              raw['employees'] is! List ||
              (raw['employees'] as List).any(
                (r) => r is! Map || r['registration_details'] is! Map,
              )) {
            throw const FormatException(
              'Registration details contract is invalid.',
            );
          }
        } on PostgrestException catch (error) {
          current();
          final missingNew =
              error.code == 'PGRST202' ||
              (error.code == '42883' &&
                  error.message.contains('employee_registration_progress76'));
          if (!missingNew) rethrow;
          activeRpc = 'employee_registration_progress61';
          raw = await _client
              .rpc(
                'employee_registration_progress61',
                params: {'p_company_id': context['company_id']},
              )
              .setHeader('X-SKO-Employee-Card-Contract', '1')
              .setHeader('x-sko-card-contract', '142')
              .setHeader('Authorization', 'Bearer ${session.accessToken}');
        }
      } on PostgrestException catch (error) {
        current();
        final missingLegacy =
            activeRpc != 'employee_registration_progress76' &&
            (error.code == 'PGRST202' ||
                (error.code == '42883' && error.message.contains(activeRpc)));
        if (!missingLegacy) rethrow;
        final old = await _client
            .rpc('initial_registration_employee_rows')
            .setHeader('x-sko-card-contract', '142')
            .setHeader('Authorization', 'Bearer ${session.accessToken}');
        current();
        if (old is! List) {
          throw const FormatException('Registration list is invalid.');
        }
        // Only the released owner/admin-only endpoint lacks the capability envelope.
        _registrationAccess = 'edit';
        _registrationAdmin = true;
        _registrationCompany = null;
        _registrationSession = key;
        // The old endpoint proves a link, never completion. Do not guess.
        return List.unmodifiable([
          for (final row in old)
            if (row is Map &&
                (row['phone']?.toString().trim() ?? '').isNotEmpty &&
                (row['id']?.toString() ?? '').isNotEmpty)
              InitialRegistrationEmployee(
                id: row['id'].toString(),
                name: row['name']?.toString() ?? '名前未登録',
                phone: row['phone'].toString(),
                invited: (row['user_id']?.toString().trim() ?? '').isNotEmpty,
              ),
        ]);
      }
      current();
      if (raw is! Map ||
          raw['contract_version'] != 1 ||
          raw['actor_id'] != session.user.id ||
          !registrationUuid(raw['company_id']) ||
          raw['company_id'] != observedCompany ||
          raw['employees'] is! List ||
          raw['observed_at'] is! String ||
          DateTime.tryParse(raw['observed_at'] as String) == null) {
        throw const FormatException('Registration list response is invalid.');
      }
      final result = <InitialRegistrationEmployee>[];
      final hasAccess = raw.containsKey('employee_register_access');
      final access = hasAccess ? raw['employee_register_access'] : null;
      final administrator = hasAccess ? raw['employee_register_admin'] : null;
      if (!['read', 'edit'].contains(access) ||
          administrator is! bool ||
          (administrator && access != 'edit')) {
        clearRegistrationSecrets();
        throw const FormatException(
          'Registration capability response is invalid.',
        );
      }
      if (access != 'edit' ||
          (_registrationCompany != null &&
              _registrationCompany != raw['company_id'])) {
        clearRegistrationSecrets();
      }
      _registrationAccess = access as String;
      _registrationAdmin = administrator;
      _registrationCompany = raw['company_id'] as String;
      _registrationSession = key;
      final seen = <String>{};
      for (final value in raw['employees'] as List) {
        final row = EmployeeRegistrationProgressRow.fromJson(value);
        if (!seen.add(row.id)) {
          throw const FormatException(
            'Duplicate employee registration result.',
          );
        }
        if (row.isViewer) continue;
        result.add(
          InitialRegistrationEmployee(
            id: row.id,
            name: row.name,
            phone: row.phone,
            invited: row.accountLinked,
            progress: row.progress,
            registrationBasis: row.basis,
            initialPasswordExpired: row.expired,
            invitationId: row.invitationId,
            invitationStatus: row.invitationStatus,
            registrationFacts: row.facts,
            workerActive: row.workerActive,
            hasActiveMembership: row.hasActiveMembership,
          ),
        );
      }
      current();
      return List.unmodifiable(result);
    } catch (_) {
      _registrationAccess = null;
      _registrationAdmin = false;
      _registrationCompany = null;
      _registrationSession = null;
      clearRegistrationSecrets();
      rethrow;
    } finally {
      await subscription.cancel();
    }
  }

  Future<EmployeeInviteResult> createInviteForWorker(
    String workerId, {
    bool deliverSms = true,
  }) async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください。');
    }
    if (_unconfirmedSession != sessionKey) {
      _unconfirmedWorkerInvitations.clear();
      _unconfirmedSession = sessionKey;
    }
    final attemptKey = workerId;
    if (_unconfirmedWorkerInvitations.contains(attemptKey)) {
      throw const MemberInvitationOutcomeUnconfirmed();
    }
    final cached = await resumeInviteForWorker(workerId);
    if (cached != null) return cached;
    await requireRegistrationEdit();
    final company = registrationCompanyId;
    late FunctionResponse response;
    try {
      response = await _client.functions.invoke(
        'create-employee-invite',
        body: {'workerId': workerId, 'deliverSms': deliverSms},
      );
    } on FunctionException catch (error) {
      if (error.status >= 500) {
        _unconfirmedWorkerInvitations.add(attemptKey);
        throw const MemberInvitationOutcomeUnconfirmed();
      }
      rethrow;
    } catch (_) {
      _unconfirmedWorkerInvitations.add(attemptKey);
      throw const MemberInvitationOutcomeUnconfirmed();
    }
    if (_client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('ログイン情報が変わりました。画面を開き直してください。');
    }
    var result = _resultFromResponse(response);
    final receipt = response.data is Map
        ? response.data['ordinaryReceipt']
        : null;
    if (receipt is! Map ||
        receipt['contract_version'] != 1 ||
        receipt['company_id'] != company ||
        receipt['worker_id'] != workerId ||
        receipt['requested_role'] != 'viewer' ||
        receipt['invitation_id'] != result.inviteId) {
      _unconfirmedWorkerInvitations.add(attemptKey);
      throw const MemberInvitationOutcomeUnconfirmed();
    }
    await requireRegistrationEdit();
    _sessionDrafts.remember(
      session.user.id,
      session.accessToken,
      workerId,
      result,
    );
    result = await _withUnifiedCode131(result);
    _sessionDrafts.remember(
      session.user.id,
      session.accessToken,
      workerId,
      result,
    );
    return result;
  }

  Future<EmployeeInviteResult?> resumeInviteForWorker(String workerId) async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) return null;
    final cached = _sessionDrafts.read(
      session.user.id,
      session.accessToken,
      workerId,
    );
    if (cached != null) {
      // Recheck current authorization and recipient before exposing an old draft.
      final employees = await loadRegisteredEmployees();
      if (!registrationCanEdit) {
        clearRegistrationSecrets();
        throw StateError('従業員登録の編集権限を確認してください。');
      }
      final matching = employees
          .where((entry) => entry.id == workerId)
          .toList();
      String digits(String phone) => phone
          .replaceAll(RegExp(r'[^0-9]'), '')
          .replaceFirst(RegExp(r'^81'), '0');
      if (_client.auth.currentSession?.accessToken != session.accessToken ||
          matching.length != 1 ||
          matching.single.name != cached.name ||
          digits(matching.single.phone) != digits(cached.phone)) {
        throw StateError('従業員の登録状況が変わりました。画面を開き直してください。');
      }
      return _withUnifiedCode131(cached);
    }
    return null;
  }

  Future<String> issueExistingAccountClaim(String workerId) async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください。');
    }
    final token = await _client
        .rpc(
          'issue_existing_account_employee_claim',
          params: {'p_worker': workerId},
        )
        .setHeader('x-sko-card-contract', '142')
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_client.auth.currentUser?.id != session.user.id ||
        token is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(token)) {
      throw StateError('招待コードを確認できませんでした。');
    }
    return token;
  }

  Future<MemberInvitationCardOptions> loadMemberInvitationCardOptions() async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください。');
    }
    final key = sessionKey;
    final result = await _client
        .rpc('member_invitation_card_options')
        .setHeader('x-sko-card-contract', '142')
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (sessionKey != key) {
      throw StateError('ログイン情報が変わりました。画面を開き直してください。');
    }
    return MemberInvitationCardOptions.fromJson(result, sessionKey: key);
  }

  Future<EmployeeInviteResult> createInvite({
    required String name,
    required String phone,
    String requestedRole = 'viewer',
    MemberInvitationCardOptions? memberCardOptions,
    Map<String, MemberCardAccess>? memberCards,
    bool requestedApprovalAssignee = false,
    String? replaceApprovalAssigneeUserId,
  }) async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください。');
    }
    final key = sessionKey;
    final withCards = requestedRole == 'reader' || requestedRole == 'manager';
    if (!['viewer', 'reader', 'manager'].contains(requestedRole) ||
        (withCards &&
            (memberCardOptions == null ||
                memberCards == null ||
                memberCardOptions._sessionKey != key ||
                memberCards.keys
                    .toSet()
                    .difference(memberCardOptions.cardKeys)
                    .isNotEmpty ||
                memberCardOptions.cardKeys
                    .difference(memberCards.keys.toSet())
                    .isNotEmpty)) ||
        (!withCards && (memberCards != null || memberCardOptions != null))) {
      throw StateError('役割とカード設定を確認し、画面を開き直してください。');
    }
    if (!withCards) await requireRegistrationEdit();
    final ordinaryCompany = registrationCompanyId;
    late FunctionResponse response;
    try {
      response = await _client.functions.invoke(
        'create-employee-invite',
        headers: {
          'Authorization': 'Bearer ${session.accessToken}',
          'x-sko-card-contract': '142',
        },
        body: {
          'name': name.trim(),
          'phone': phone.trim(),
          'requestedRole': requestedRole,
          if (withCards) 'memberCardsCompanyId': memberCardOptions!.companyId,
          if (withCards)
            'memberCards': {
              for (final entry in memberCards!.entries)
                entry.key: entry.value.name,
            },
          'requestedApprovalAssignee': requestedApprovalAssignee,
          'replaceApprovalAssigneeUserId': replaceApprovalAssigneeUserId,
        },
      );
    } on FunctionException catch (error) {
      if (error.status >= 500) {
        throw const MemberInvitationOutcomeUnconfirmed();
      }
      rethrow;
    } catch (_) {
      throw const MemberInvitationOutcomeUnconfirmed();
    }
    if (sessionKey != key) {
      throw StateError('ログイン情報が変わりました。画面を開き直してください。');
    }
    if (withCards) {
      final data = response.data;
      final receipt = data is Map ? data['memberCardReceipt'] : null;
      final expected = {
        for (final e in memberCards!.entries) e.key: e.value.name,
      };
      if (data is! Map ||
          receipt is! Map ||
          receipt['contract_version'] != 2 ||
          receipt['company_id'] != memberCardOptions!.companyId ||
          receipt['requested_role'] != requestedRole ||
          receipt['invitation_id'] != data['inviteId'] ||
          !registrationUuid(receipt['invitation_id']) ||
          receipt['cards'] is! Map ||
          (receipt['cards'] as Map).length != expected.length ||
          expected.entries.any((e) => receipt['cards'][e.key] != e.value)) {
        throw const MemberInvitationOutcomeUnconfirmed();
      }
    } else {
      final data = response.data;
      final receipt = data is Map ? data['ordinaryReceipt'] : null;
      if (data is! Map ||
          receipt is! Map ||
          receipt['contract_version'] != 1 ||
          receipt['company_id'] != ordinaryCompany ||
          receipt['requested_role'] != 'viewer' ||
          receipt['invitation_id'] != data['inviteId'] ||
          !registrationUuid(receipt['worker_id']) ||
          !registrationUuid(receipt['invitation_id'])) {
        throw const MemberInvitationOutcomeUnconfirmed();
      }
    }
    return _withUnifiedCode131(
      _resultFromResponse(
        response,
        fallbackName: name.trim(),
        fallbackPhone: phone.trim(),
      ),
    );
  }

  Future<EmployeeInviteResult> resendInitialInvitation132(
    String workerId,
  ) async {
    await requireRegistrationEdit();
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) throw StateError('ログイン状態を確認してください。');
    final employees = await loadRegisteredEmployees();
    final matching = employees
        .where((employee) => employee.id == workerId)
        .toList();
    if (_client.auth.currentSession?.accessToken != token ||
        matching.length != 1) {
      throw StateError('従業員の登録状況を確認してください。');
    }
    final employee = matching.single;
    if (employee.invitationId == null) {
      return createInviteForWorker(workerId, deliverSms: false);
    }
    final raw = await _client
        .rpc(
          'employee_invitation_resend132',
          params: {'p_invitation_id': employee.invitationId},
        )
        .setHeader('x-sko-card-contract', '142')
        .setHeader('Authorization', 'Bearer $token');
    if (_client.auth.currentSession?.accessToken != token ||
        raw is! Map ||
        raw['id'] != employee.invitationId ||
        raw['code'] is! String ||
        !RegExp(r'^[a-f0-9]{48}$').hasMatch(raw['code']) ||
        raw['phone'] is! String) {
      throw StateError('初回案内のコードを確認できませんでした。');
    }
    final result = EmployeeInviteResult(
      inviteId: employee.invitationId!,
      name: employee.name,
      phone: raw['phone'] as String,
      temporaryPassword: raw['code'] as String,
      qrPayload: '',
    );
    _sessionDrafts.remember(
      _client.auth.currentUser!.id,
      token,
      workerId,
      result,
    );
    return result;
  }

  Future<EmployeeInviteResult> _withUnifiedCode131(
    EmployeeInviteResult result,
  ) async {
    if (RegExp(r'^[a-f0-9]{48}$').hasMatch(result.temporaryPassword)) {
      return result;
    }
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) throw StateError('ログイン状態を確認してください。');
    final raw = await _client
        .rpc(
          'employee_invitation_code131',
          params: {'p_invitation_id': result.inviteId},
        )
        .setHeader('x-sko-card-contract', '142')
        .setHeader('Authorization', 'Bearer $token');
    if (_client.auth.currentSession?.accessToken != token ||
        raw is! Map ||
        raw['id'] != result.inviteId ||
        raw['code'] is! String ||
        !RegExp(r'^[a-f0-9]{48}$').hasMatch(raw['code'])) {
      throw StateError('招待コードを確認できませんでした。再読み込みしてください。');
    }
    return EmployeeInviteResult(
      inviteId: result.inviteId,
      name: result.name,
      phone: result.phone,
      temporaryPassword: raw['code'] as String,
      qrPayload: result.qrPayload,
      smsSent: result.smsSent,
      testFlightUrl: result.testFlightUrl,
      googlePlayUrl: result.googlePlayUrl,
      webUrl: result.webUrl,
      deliveryMessage: result.deliveryMessage,
    );
  }

  EmployeeInviteResult _resultFromResponse(
    FunctionResponse response, {
    String fallbackName = '',
    String fallbackPhone = '',
  }) {
    final data = response.data;
    if (response.status < 200 || response.status >= 300 || data is! Map) {
      throw StateError('初回登録を作成できませんでした。');
    }

    final map = Map<String, dynamic>.from(data);
    final error = map['error']?.toString();
    if (error != null && error.isNotEmpty) throw StateError(error);

    return EmployeeInviteResult(
      inviteId: map['inviteId']?.toString() ?? '',
      name: map['name']?.toString() ?? fallbackName,
      phone: map['phone']?.toString() ?? fallbackPhone,
      temporaryPassword: map['temporaryPassword']?.toString() ?? '',
      qrPayload: map['qrPayload']?.toString() ?? '',
      smsSent: map['smsSent'] == true,
      testFlightUrl: map['testFlightUrl']?.toString(),
      googlePlayUrl: map['googlePlayUrl']?.toString(),
      webUrl: map['webUrl']?.toString(),
      deliveryMessage: map['deliveryMessage']?.toString(),
    );
  }
}

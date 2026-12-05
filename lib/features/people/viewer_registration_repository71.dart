import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import 'member_card_permission.dart';
import 'employee_invite_repository.dart';
import '../../international/countries/jp/japan_phone_rules.dart';

class ViewerRegistrationRow71 {
  ViewerRegistrationRow71.fromJson(Object? raw) {
    if (raw is! Map ||
        !registrationUuid(raw['worker_id']) ||
        raw['name'] is! String ||
        raw['phone'] is! String ||
        raw['registered'] is! bool ||
        (raw['user_id'] != null && !registrationUuid(raw['user_id'])) ||
        (raw['invitation_id'] != null &&
            !registrationUuid(raw['invitation_id']))) {
      throw const FormatException('Invalid viewer registration');
    }
    workerId = raw['worker_id'] as String;
    name = raw['name'] as String;
    phone = raw['phone'] as String;
    userId = raw['user_id'] as String?;
    invitationId = raw['invitation_id'] as String?;
    registered = raw['registered'] as bool;
    invitationStatus = raw['invitation_status'] as String?;
    final registration = raw['registration'];
    if (registration != null) {
      final saved = EmployeeRegistrationProgressRow.fromJson(registration);
      registrationFacts = saved.facts;
      workerActive = saved.workerActive;
      progress = saved.progress;
      initialPasswordExpired = saved.expired;
    } else {
      registrationFacts = null;
      workerActive = null;
      initialPasswordExpired = null;
      progress = registered
          ? EmployeeRegistrationProgress.registered
          : EmployeeRegistrationProgress.needsReview;
    }
    if (registered &&
        (userId == null ||
            progress != EmployeeRegistrationProgress.registered)) {
      throw const FormatException('Viewer membership is inconsistent');
    }
    expiresAt = raw['expires_at'] == null
        ? null
        : DateTime.tryParse(raw['expires_at'].toString());
    if (raw['pending_cards'] != null) {
      pendingCards = parseViewerCards71(raw['pending_cards']);
    }
  }
  late final String workerId, name, phone;
  late final String? userId, invitationId, invitationStatus;
  late final bool registered;
  late final EmployeeRegistrationFacts? registrationFacts;
  late final bool? workerActive;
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

  /// Null means the existing workspace did not supply this saved fact.
  late final bool? initialPasswordExpired;
  late final EmployeeRegistrationProgress progress;
  late final DateTime? expiresAt;
  Map<String, MemberCardAccess>? pendingCards;
  String statusLabel(bool english) {
    if (registered) return english ? 'Registered' : '登録済み';
    if (progress == EmployeeRegistrationProgress.needsReview) {
      return progress.label(english);
    }
    if (invitationStatus == 'invited') return english ? 'Invited' : '招待中';
    if (invitationStatus == 'approval_pending') {
      return english ? 'Awaiting approval' : '承認待ち';
    }
    return progress.label(english);
  }
}

Map<String, MemberCardAccess> parseViewerCards71(Object? raw) {
  if (raw is! Map ||
      raw.keys.toSet().difference(knownMemberCardKeys).isNotEmpty ||
      supportedMemberCardKeys.difference(raw.keys.toSet()).isNotEmpty ||
      raw.values.any((v) => !['none', 'read', 'edit'].contains(v)) ||
      raw['attendance_list'] == 'edit' ||
      raw['shift_schedule'] == 'edit' ||
      raw['attendance_today'] == 'edit') {
    throw const FormatException('Invalid viewer card grant');
  }
  return Map.unmodifiable({
    for (final e in raw.entries)
      e.key as String: MemberCardAccess.values.byName(e.value as String),
  });
}

abstract class ViewerRegistrationGateway71 {
  String? get companyId;
  Future<List<ViewerRegistrationRow71>> load();
  Future<void> savePending(
    ViewerRegistrationRow71 row,
    Map<String, MemberCardAccess> cards,
  );
}

abstract class ViewerInvitationResendGateway132 {
  Future<EmployeeInviteResult> resendInitial132(ViewerRegistrationRow71 row);
}

class ViewerRegistrationRepository71
    implements ViewerRegistrationGateway71, ViewerInvitationResendGateway132 {
  ViewerRegistrationRepository71(this.client, {this.expectedCompanyId});
  final SupabaseClient client;
  final String? expectedCompanyId;
  String? _companyId, _loadedSession;
  String? get _session => client.auth.currentSession == null
      ? null
      : '${client.auth.currentUser?.id}/${client.auth.currentSession!.accessToken}';
  @override
  String? get companyId => _loadedSession == _session ? _companyId : null;
  static ViewerRegistrationRepository71? maybeCreate({String? companyId}) =>
      SupabaseBackend.isInitialized &&
          SupabaseBackend.client.auth.currentSession != null
      ? ViewerRegistrationRepository71(
          SupabaseBackend.client,
          expectedCompanyId: companyId,
        )
      : null;
  @override
  Future<List<ViewerRegistrationRow71>> load() async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログイン状態を確認してください。');
    }
    final key = _session;
    _loadedSession = null;
    final context = await client
        .rpc('employee_registration_context61')
        .setHeader('x-sko-card-contract', '142')
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_session != key ||
        context is! Map ||
        context['actor_id'] != session.user.id ||
        context['employee_register_admin'] != true ||
        !registrationUuid(context['company_id']) ||
        (expectedCompanyId != null &&
            expectedCompanyId != context['company_id'])) {
      throw StateError('この会社の管理者権限を確認できません');
    }
    final cid = context['company_id'] as String;
    final raw = await client
        .rpc('viewer_registration_workspace71', params: {'p_company_id': cid})
        .setHeader('x-sko-card-contract', '142')
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_session != key ||
        raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['company_id'] != cid ||
        raw['actor_id'] != session.user.id ||
        raw['viewers'] is! List) {
      throw StateError('閲覧者の登録状態を確認できませんでした。');
    }
    final result = (raw['viewers'] as List)
        .map(ViewerRegistrationRow71.fromJson)
        .toList();
    if (result.map((r) => r.workerId).toSet().length != result.length) {
      throw const FormatException('Duplicate viewers');
    }
    _companyId = cid;
    _loadedSession = key;
    return List.unmodifiable(result);
  }

  @override
  Future<EmployeeInviteResult> resendInitial132(
    ViewerRegistrationRow71 expected,
  ) async {
    final session = client.auth.currentSession;
    final originalCompany = companyId;
    if (session == null ||
        session.isExpired ||
        originalCompany == null ||
        expected.registered ||
        expected.invitationId == null) {
      throw StateError('閲覧者の招待状態を確認してください。');
    }
    final key = _session;
    final rows = await load();
    final matches = rows
        .where((row) => row.workerId == expected.workerId)
        .toList();
    if (_session != key ||
        companyId != originalCompany ||
        matches.length != 1) {
      throw StateError('閲覧者の登録状態が変わりました。');
    }
    final current = matches.single;
    if (current.registered ||
        current.invitationId != expected.invitationId ||
        current.userId != expected.userId ||
        current.name != expected.name ||
        JapanPhoneRules.normalize(current.phone) !=
            JapanPhoneRules.normalize(expected.phone)) {
      throw StateError('閲覧者の登録状態が変わりました。');
    }
    final raw = await client
        .rpc(
          'employee_invitation_resend132',
          params: {'p_invitation_id': current.invitationId},
        )
        .setHeader('x-sko-card-contract', '142')
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_session != key ||
        raw is! Map ||
        raw['id'] != current.invitationId ||
        raw['kind'] != 'viewer' ||
        raw['code'] is! String ||
        !RegExp(r'^[a-f0-9]{48}$').hasMatch(raw['code']) ||
        raw['phone'] is! String ||
        JapanPhoneRules.normalize(raw['phone'] as String) !=
            JapanPhoneRules.normalize(current.phone)) {
      throw StateError('初回案内の結果を確認できませんでした。');
    }
    return EmployeeInviteResult(
      inviteId: current.invitationId!,
      name: current.name,
      phone: raw['phone'] as String,
      temporaryPassword: raw['code'] as String,
      qrPayload: '',
    );
  }

  @override
  Future<void> savePending(
    ViewerRegistrationRow71 row,
    Map<String, MemberCardAccess> cards,
  ) async {
    final session = client.auth.currentSession;
    final cid = companyId;
    if (session == null ||
        session.isExpired ||
        cid == null ||
        row.registered ||
        row.invitationId == null ||
        row.pendingCards == null ||
        row.progress == EmployeeRegistrationProgress.needsReview) {
      throw StateError('閲覧者の登録状態を確認してください。');
    }
    final key = _session;
    final saved = memberCardGrantsForSave(cards);
    parseViewerCards71({for (final e in saved.entries) e.key: e.value.name});
    final raw = await client
        .rpc(
          'update_pending_viewer_cards71',
          params: {
            'p_company_id': cid,
            'p_invitation_id': row.invitationId,
            'p_expected_cards': {
              for (final e in row.pendingCards!.entries) e.key: e.value.name,
            },
            'p_cards': {for (final e in saved.entries) e.key: e.value.name},
          },
        )
        .setHeader('x-sko-card-contract', '142')
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_session != key ||
        raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['company_id'] != cid ||
        raw['invitation_id'] != row.invitationId ||
        parseViewerCards71(
          raw['cards'],
        ).entries.any((e) => saved[e.key] != e.value)) {
      throw StateError('保存結果を確認できません。再読み込みしてください。');
    }
  }
}

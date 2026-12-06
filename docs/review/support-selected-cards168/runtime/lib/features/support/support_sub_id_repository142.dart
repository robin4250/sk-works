import 'package:supabase_flutter/supabase_flutter.dart';
import 'support_company_login146.dart';

import '../../data/supabase_backend.dart';
import '../shared/trade_document_form_session.dart';

bool _uuid(Object? value) =>
    value is String &&
    RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value);

class SupportSubId142 {
  SupportSubId142._(
    this.id,
    this.companyId,
    this.companyName,
    this.role,
    this.requestedAccess,
    this.state,
    this.displayName,
    this.preparerApproved,
    this.credentialsReady,
    this.issuedName,
    this.recipientAlias,
    this.nameRevision,
    this.canLogin,
    this.companyState,
    this.linkState,
    this.companyApproved,
    this.canSetCredentials,
    this.approvalKind,
  );
  final String id, companyId, companyName, role, requestedAccess, state;
  final String displayName, issuedName;
  final String? recipientAlias;
  final int nameRevision;
  final bool preparerApproved, credentialsReady;
  final bool canLogin;
  final String companyState, linkState;
  final bool companyApproved, canSetCredentials;
  final String approvalKind;
  bool get fullAccessRequested => requestedAccess == 'company_full_support';

  factory SupportSubId142.parse(Object? raw) {
    if (raw is! Map ||
        !_uuid(raw['sub_id']) ||
        !_uuid(raw['company_id']) ||
        raw['company_name'] is! String ||
        (raw['company_name'] as String).trim().isEmpty ||
        !const ['manager', 'viewer'].contains(raw['role']) ||
        !const [
          'company_full_support',
          'company_read_only',
          'company_selected',
        ].contains(raw['requested_access_profile']) ||
        !const [
          'awaiting_approval',
          'active',
          'preparation_pending',
          'credentials_ready',
          'paused',
          'ended',
        ].contains(raw['state']) ||
        !const [
          'pending',
          'approved',
          'detached',
        ].contains(raw['link_state']) ||
        !const ['enabled', 'paused', 'ended'].contains(raw['company_state']) ||
        !const [
          'unset',
          'ready',
          'recovery_pending',
        ].contains(raw['credential_state']) ||
        raw['company_approval_pending'] is! bool ||
        raw['display_name'] is! String ||
        raw['issued_name'] is! String ||
        (raw['recipient_display_name'] != null &&
            raw['recipient_display_name'] is! String) ||
        raw['display_name'] !=
            (raw['recipient_display_name'] ?? raw['issued_name']) ||
        raw['name_revision'] is! int ||
        (raw['name_revision'] as int) < 0 ||
        (raw['name_revision'] as int) > 9007199254740990 ||
        (raw.containsKey('company_approved') &&
            raw['company_approved'] is! bool) ||
        (raw.containsKey('can_set_credentials') &&
            raw['can_set_credentials'] is! bool) ||
        (raw.containsKey('approval_kind') &&
            !const [
              'pending',
              'preparer',
              'company',
            ].contains(raw['approval_kind'])) ||
        (raw['can_set_credentials'] == true &&
            (raw['link_state'] != 'pending' ||
                raw['company_state'] != 'enabled' ||
                raw['credential_state'] != 'unset' ||
                raw['credential_ready'] != false ||
                raw['can_login'] != false ||
                raw['state'] != 'preparation_pending')) ||
        raw['preparer_approved'] is! bool ||
        raw['credential_ready'] is! bool ||
        raw['can_login'] is! bool ||
        raw['access_effective'] != raw['can_login'] ||
        (raw['can_login'] == true &&
            (raw['state'] != 'active' ||
                raw['link_state'] != 'approved' ||
                raw['company_state'] != 'enabled' ||
                raw['credential_state'] != 'ready' ||
                raw['credential_ready'] != true ||
                (raw['preparer_approved'] != true &&
                    raw['company_approved'] != true) ||
                raw['company_approval_pending'] != false)) ||
        (raw['state'] == 'active' && raw['can_login'] != true) ||
        (raw['requested_access_profile'] != 'company_selected' &&
            ((raw['requested_access_profile'] == 'company_full_support') !=
                (raw['role'] == 'manager')))) {
      throw const FormatException('Invalid support preparation');
    }
    return SupportSubId142._(
      raw['sub_id'],
      raw['company_id'],
      raw['company_name'],
      raw['role'],
      raw['requested_access_profile'],
      raw['state'],
      raw['display_name'],
      raw['preparer_approved'],
      raw['credential_ready'],
      raw['issued_name'],
      raw['recipient_display_name'],
      raw['name_revision'],
      raw['can_login'],
      raw['company_state'],
      raw['link_state'],
      raw['company_approved'] ?? false,
      raw['can_set_credentials'] ??
          (raw['preparer_approved'] == true &&
              raw['credential_ready'] == false &&
              raw['state'] == 'preparation_pending'),
      raw['approval_kind'] ??
          (raw['preparer_approved'] == true ? 'preparer' : 'pending'),
    );
  }
}

class SupportSubPage142 {
  SupportSubPage142._(this.items, this.nextAfter);
  final List<SupportSubId142> items;
  final String? nextAfter;
  factory SupportSubPage142.parse(
    Object? raw,
    String actor, {
    int limit = 50,
    int contractVersion = 144,
  }) {
    if (raw is! Map ||
        raw['contract_version'] != contractVersion ||
        raw['actor_id'] != actor ||
        (raw['main_id'] != null && !_uuid(raw['main_id'])) ||
        raw['items'] is! List ||
        (raw['items'] as List).length > limit) {
      throw const FormatException('Invalid main identity scope');
    }
    if (contractVersion >= 147 &&
        (raw['items'] as List).any(
          (item) =>
              item is! Map ||
              item['company_approved'] is! bool ||
              item['can_set_credentials'] is! bool ||
              !const [
                'pending',
                'preparer',
                'company',
              ].contains(item['approval_kind']),
        )) {
      throw const FormatException('Missing company approval contract');
    }
    final items = (raw['items'] as List)
        .map(SupportSubId142.parse)
        .toList(growable: false);
    if ((items.isNotEmpty && raw['main_id'] == null) ||
        items.map((x) => x.id).toSet().length != items.length ||
        items
                .where((x) => x.state != 'ended')
                .map((x) => x.companyId)
                .toSet()
                .length !=
            items.where((x) => x.state != 'ended').length) {
      throw const FormatException('Duplicate or unbound support IDs');
    }
    return SupportSubPage142._(
      List.unmodifiable(items),
      items.length == limit ? items.last.id : null,
    );
  }
}

abstract class SupportSubGateway142 {
  Stream<void> get identityChanges;
  Future<SupportSubPage142> load({String? after});
  Future<void> leave(SupportSubId142 sub) =>
      Future.error(UnsupportedError('Link management unavailable'));
  Future<void> login(
    SupportSubId142 sub,
    String password,
    bool Function() isCurrent,
  ) => Future.error(UnsupportedError('Support login unavailable'));
  Future<void> saveAlias(SupportSubId142 sub, String name) =>
      Future.error(UnsupportedError('Alias editing unavailable'));
}

class SupportSubRepository142 implements SupportSubGateway142 {
  SupportSubRepository142(this.client);
  final SupabaseClient client;
  static SupportSubRepository142? maybeCreate() =>
      SupabaseBackend.isInitialized &&
          SupabaseBackend.client.auth.currentUser != null
      ? SupportSubRepository142(SupabaseBackend.client)
      : null;
  @override
  Stream<void> get identityChanges => client.auth.onAuthStateChange.map((_) {});
  @override
  Future<void> login(
    SupportSubId142 sub,
    String password,
    bool Function() isCurrent,
  ) {
    if (!sub.canLogin) throw StateError('Support company is not active');
    return SupportCompanyLogin146(client).login(
      subId: sub.id,
      companyId: sub.companyId,
      actualRole: sub.role,
      fullBusiness: sub.fullAccessRequested,
      password: password,
      isCurrent: isCurrent,
    );
  }

  @override
  Future<void> leave(SupportSubId142 sub) async {
    final actor = client.auth.currentUser?.id;
    final lease = TradeDocumentFormSession(client);
    try {
      await lease.ready();
      final result = await lease.rpc('manage_support_link146', {
        'p_sub_id': sub.id,
        'p_action': 'leave',
        'p_expected_company_state': sub.companyState,
        'p_expected_link_state': sub.linkState,
      });
      await lease.ready();
      if (actor == null ||
          client.auth.currentUser?.id != actor ||
          result is! Map ||
          result['protocol'] != 'sko-support-link-v1' ||
          result['actor_id'] != actor ||
          result['sub_id'] != sub.id ||
          result['changed'] is! bool) {
        throw StateError('Link update not verified');
      }
    } finally {
      lease.dispose();
    }
  }

  @override
  Future<void> saveAlias(SupportSubId142 sub, String name) async {
    final actor = client.auth.currentUser?.id;
    if (actor == null) throw StateError('Main sign-in required');
    final lease = TradeDocumentFormSession(client);
    try {
      await lease.ready();
      final normalized = name.trim().isEmpty ? null : name.trim();
      final raw = await lease.rpc('save_support_sub_alias144', {
        'p_sub_id': sub.id,
        'p_display_name': normalized,
        'p_expected_revision': sub.nameRevision,
      });
      await lease.ready();
      if (client.auth.currentUser?.id != actor ||
          raw is! Map ||
          raw['protocol'] != 'sko-support-alias-v1' ||
          raw['actor_id'] != actor ||
          raw['sub_id'] != sub.id ||
          raw['recipient_display_name'] != normalized ||
          raw['name_revision'] is! int ||
          ![
            sub.nameRevision,
            sub.nameRevision + 1,
          ].contains(raw['name_revision'])) {
        throw StateError('Alias update not verified');
      }
    } finally {
      lease.dispose();
    }
  }

  @override
  Future<SupportSubPage142> load({String? after}) async {
    final actor = client.auth.currentUser?.id;
    if (actor == null) throw StateError('Main sign-in required');
    final lease = TradeDocumentFormSession(client);
    try {
      await lease.ready();
      final raw = await lease.rpc('my_support_sub_ids168', {
        'p_limit': 50,
        'p_after': after,
      });
      await lease.ready();
      if (client.auth.currentUser?.id != actor) {
        throw StateError('Main identity changed');
      }
      return SupportSubPage142.parse(raw, actor, contractVersion: 147);
    } finally {
      lease.dispose();
    }
  }
}

import 'support_extra_permissions170.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../shared/trade_document_form_session.dart';
import '../people/member_card_permission.dart';
import 'support_card_selection_policy163.dart';

bool _id(Object? value) =>
    value is String &&
    RegExp(
      r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
    ).hasMatch(value);

class IssuedSupport147 {
  IssuedSupport147._(
    this.id,
    this.name,
    this.revision,
    this.state,
    this.companyState,
    this.recipientName,
    this.recipientContact,
    this.canApprove,
    this.canRotate,
    this.profile,
    this.cardAccess,
  );
  final String id, name, state, companyState, profile;
  final int revision;
  final String? recipientName, recipientContact;
  final bool canApprove, canRotate;
  final Map<String, MemberCardAccess> cardAccess;
  factory IssuedSupport147.parse(Object? value) {
    if (value is! Map ||
        !_id(value['sub_id']) ||
        value['issued_name'] is! String ||
        (value['issued_name'] as String).trim().isEmpty ||
        value['revision'] is! int ||
        (value['revision'] as int) < 0 ||
        (value['revision'] as int) > 9007199254740990 ||
        !const [
          'active',
          'awaiting_recipient',
          'awaiting_credentials',
          'awaiting_approval',
          'paused',
          'ended',
        ].contains(value['state']) ||
        !const [
          'enabled',
          'paused',
          'ended',
        ].contains(value['company_state']) ||
        !const [
          'company_read_only',
          'company_full_support',
          'company_selected',
        ].contains(value['requested_access_profile']) ||
        value['can_approve'] is! bool ||
        value['can_rotate'] is! bool ||
        (value['recipient_name'] != null &&
            value['recipient_name'] is! String) ||
        (value['recipient_contact'] != null &&
            value['recipient_contact'] is! String)) {
      throw const FormatException('Invalid company-owned support ID');
    }
    final addons = value['requested_addons'];
    if (addons != null &&
        (addons is! Map ||
            addons.entries.any(
              (e) =>
                  !supportReadAddonKeys170.contains(e.key) ||
                  !const ['none', 'read'].contains(e.value),
            ))) {
      throw const FormatException('Invalid read-only support add-ons');
    }
    final rawCards = value['requested_cards'];
    if (rawCards != null &&
        (rawCards is! Map ||
            rawCards.entries.any(
              (e) =>
                  e.key is! String ||
                  !knownMemberCardKeys.contains(e.key) ||
                  !const ['none', 'read', 'edit'].contains(e.value),
            ))) {
      throw const FormatException('Invalid issued card permissions');
    }
    final cards = <String, MemberCardAccess>{
      if (rawCards is Map)
        for (final e in rawCards.entries)
          e.key as String: MemberCardAccess.values.byName(e.value as String),
    };
    if (value['requested_access_profile'] == 'company_selected' &&
        (rawCards == null ||
            !cards.values.any((v) => v != MemberCardAccess.none) ||
            cards.entries.any(
              (e) =>
                  (supportExcludedCardKeys163.contains(e.key) &&
                      e.value != MemberCardAccess.none) ||
                  (!memberPermissionCards
                          .firstWhere((c) => c.key == e.key)
                          .supportsEditing &&
                      e.value == MemberCardAccess.edit),
            ) ||
            value['role'] !=
                (cards.values.contains(MemberCardAccess.edit)
                    ? 'manager'
                    : 'viewer'))) {
      throw const FormatException('Invalid selected card profile');
    }
    return IssuedSupport147._(
      value['sub_id'],
      value['issued_name'],
      value['revision'],
      value['state'],
      value['company_state'],
      value['recipient_name'],
      value['recipient_contact'],
      value['can_approve'],
      value['can_rotate'],
      value['requested_access_profile'],
      Map.unmodifiable({
        ...cards,
        if (addons is Map)
          for (final e in addons.entries)
            e.key as String: MemberCardAccess.values.byName(e.value as String),
      }),
    );
  }
}

class IssuedSupportWorkspace147 {
  IssuedSupportWorkspace147._(
    this.companyName,
    this.enabled,
    this.seats,
    this.cards,
    this.items,
  );
  final String companyName;
  final bool enabled;
  final int? seats;
  final List<String> cards;
  final List<IssuedSupport147> items;
  factory IssuedSupportWorkspace147.parse(
    Object? value,
    String actor,
    String company,
  ) {
    if (value is! Map ||
        value['protocol'] != 'sko-support-issuer-v1' ||
        value['actor_id'] != actor ||
        value['company_id'] != company ||
        value['company_name'] is! String ||
        value['enabled'] is! bool ||
        (value['contracted_seats'] != null &&
            (value['contracted_seats'] is! int ||
                (value['contracted_seats'] as int) < 0)) ||
        value['card_keys'] is! List ||
        value['items'] is! List) {
      throw const FormatException('Invalid issuer workspace scope');
    }
    final keys = (value['card_keys'] as List);
    if (keys.any(
          (key) => key is! String || !knownSupportCardKeys170.contains(key),
        ) ||
        keys.toSet().length != keys.length) {
      throw const FormatException('Unknown support card catalog');
    }
    final rows = (value['items'] as List)
        .map(IssuedSupport147.parse)
        .toList(growable: false);
    if (rows.map((row) => row.id).toSet().length != rows.length) {
      throw const FormatException('Duplicate issued ID');
    }
    return IssuedSupportWorkspace147._(
      value['company_name'],
      value['enabled'],
      value['contracted_seats'],
      List.unmodifiable(
        keys.cast<String>().where(
          (key) => !supportExcludedCardKeys163.contains(key),
        ),
      ),
      List.unmodifiable(rows),
    );
  }
}

class SupportIssuedInvite147 {
  SupportIssuedInvite147._(this.id, this.name, this.url, this.expiresAt);
  final String id, name;
  final Uri url;
  final DateTime expiresAt;
  factory SupportIssuedInvite147.parse(
    Object? value,
    String actor,
    String company,
  ) {
    if (value is! Map ||
        value['protocol'] != 'sko-support-issued-v1' ||
        value['actor_id'] != actor ||
        value['company_id'] != company ||
        !_id(value['sub_id']) ||
        value['issued_name'] is! String ||
        value['invite_url'] is! String ||
        value['expires_at'] is! String ||
        value['access_effective'] != false) {
      throw const FormatException('Invalid support invitation');
    }
    final url = Uri.tryParse(value['invite_url']);
    final expiry = DateTime.tryParse(value['expires_at']);
    if (url == null ||
        url.scheme != 'https' ||
        url.host != 'app.skojapan.com' ||
        url.path != '/' ||
        url.hasQuery ||
        url.userInfo.isNotEmpty ||
        url.hasPort ||
        !RegExp(
          r'^/support-invite\?token=[a-f0-9]{64}$',
        ).hasMatch(url.fragment) ||
        expiry == null) {
      throw const FormatException('Invalid support invitation destination');
    }
    return SupportIssuedInvite147._(
      value['sub_id'],
      value['issued_name'],
      url,
      expiry,
    );
  }
}

abstract class SupportIssuerGateway147 {
  Stream<void> get identityChanges;
  Future<IssuedSupportWorkspace147> load();
  Future<void> enable(bool enabled);
  Future<SupportIssuedInvite147> create(
    String name,
    bool full,
    Set<String> reads,
  );
  Future<SupportIssuedInvite147> createSelected(
    String name,
    Map<String, MemberCardAccess> cards,
  ) => throw UnsupportedError('Selected card permissions unavailable');
  Future<SupportIssuedInvite147> rotate(IssuedSupport147 row);
  Future<void> approve(IssuedSupport147 row);
  Future<void> rename(IssuedSupport147 row, String name);
  Future<void> manage(IssuedSupport147 row, String action);
  Future<void> requestFull(IssuedSupport147 row) =>
      throw UnsupportedError('Full-access upgrade unavailable');
}

class SupportIssuerRepository147 implements SupportIssuerGateway147 {
  SupportIssuerRepository147(this.client, this.companyId);
  final SupabaseClient client;
  final String companyId;
  @override
  Stream<void> get identityChanges => client.auth.onAuthStateChange.map((_) {});
  Future<T> _rpc<T>(
    String method,
    Map<String, dynamic> params,
    T Function(Object?, String) parse,
  ) async {
    final actor = client.auth.currentUser?.id;
    if (actor == null || !_id(companyId)) {
      throw StateError('Issuer sign-in required');
    }
    final lease = TradeDocumentFormSession(client);
    try {
      await lease.ready();
      final value = await lease.rpc(method, params);
      await lease.ready();
      if (client.auth.currentUser?.id != actor) {
        throw StateError('Issuer changed');
      }
      return parse(value, actor);
    } finally {
      lease.dispose();
    }
  }

  Future<void> _change(
    String method,
    Map<String, dynamic> params,
    String protocol, {
    String? sub,
  }) => _rpc<void>(method, params, (value, actor) {
    if (value is! Map ||
        value['protocol'] != protocol ||
        value['actor_id'] != actor ||
        (sub != null && value['sub_id'] != sub) ||
        (sub == null && value['company_id'] != companyId)) {
      throw StateError('Support change not verified');
    }
  });
  @override
  Future<IssuedSupportWorkspace147> load() => _rpc(
    'issued_support_workspace170',
    {'p_company_id': companyId},
    (value, actor) => IssuedSupportWorkspace147.parse(value, actor, companyId),
  );
  @override
  Future<void> enable(bool enabled) => _change('set_support_feature147', {
    'p_company_id': companyId,
    'p_enabled': enabled,
  }, 'sko-support-feature-v1');
  @override
  Future<SupportIssuedInvite147> create(
    String name,
    bool full,
    Set<String> reads,
  ) => _rpc('issue_support_sub147', {
    'p_company_id': companyId,
    'p_name': name.trim(),
    'p_profile': full ? 'company_full_support' : 'company_read_only',
    'p_cards': full
        ? <String, String>{}
        : {for (final key in reads) key: 'read'},
  }, (value, actor) => SupportIssuedInvite147.parse(value, actor, companyId));
  @override
  Future<SupportIssuedInvite147> createSelected(
    String name,
    Map<String, MemberCardAccess> cards,
  ) {
    if (cards.isEmpty ||
        !cards.entries.any(
          (e) =>
              knownMemberCardKeys.contains(e.key) &&
              e.value != MemberCardAccess.none,
        ) ||
        cards.keys.any(
          (k) =>
              !knownSupportCardKeys170.contains(k) ||
              supportExcludedCardKeys163.contains(k),
        ) ||
        cards.entries.any(
          (e) =>
              e.value == MemberCardAccess.edit &&
              !supportPermissionCards170
                  .firstWhere((c) => c.key == e.key)
                  .supportsEditing,
        )) {
      throw const FormatException('Invalid selected support card permissions');
    }
    final addons = {
      for (final e in cards.entries)
        if (supportReadAddonKeys170.contains(e.key)) e.key: e.value.name,
    };
    return _rpc(
      addons.isEmpty ? 'issue_support_sub147' : 'issue_support_sub170',
      {
        'p_company_id': companyId,
        'p_name': name.trim(),
        if (addons.isEmpty) 'p_profile': 'company_selected',
        'p_cards': {
          for (final e in cards.entries)
            if (!supportReadAddonKeys170.contains(e.key)) e.key: e.value.name,
        },
        if (addons.isNotEmpty) 'p_addons': addons,
      },
      (value, actor) => SupportIssuedInvite147.parse(value, actor, companyId),
    );
  }

  @override
  Future<SupportIssuedInvite147> rotate(IssuedSupport147 row) => _rpc(
    'rotate_support_invite147',
    {'p_sub_id': row.id},
    (value, actor) => SupportIssuedInvite147.parse(value, actor, companyId),
  );
  @override
  Future<void> approve(IssuedSupport147 row) => _change(
    'approve_issued_support147',
    {'p_sub_id': row.id},
    'sko-support-approval-v1',
    sub: row.id,
  );
  @override
  Future<void> rename(IssuedSupport147 row, String name) => _change(
    'rename_issued_support147',
    {
      'p_sub_id': row.id,
      'p_name': name.trim(),
      'p_expected_revision': row.revision,
    },
    'sko-support-name-v1',
    sub: row.id,
  );
  @override
  Future<void> requestFull(IssuedSupport147 row) => _rpc<void>(
    'request_issued_support_full160',
    {'p_sub_id': row.id, 'p_expected_revision': row.revision},
    (value, actor) {
      if (value is! Map ||
          value['protocol'] != 'sko-support-full-request-v1' ||
          value['actor_id'] != actor ||
          value['company_id'] != companyId ||
          value['sub_id'] != row.id ||
          value['requested_profile'] != 'company_full_support' ||
          value['approval_pending'] != true ||
          value['access_effective'] != false) {
        throw StateError('Full-access request not verified');
      }
    },
  );
  @override
  Future<void> manage(IssuedSupport147 row, String action) => _change(
    'manage_issued_support147',
    {
      'p_sub_id': row.id,
      'p_action': action,
      'p_expected_revision': row.revision,
    },
    'sko-support-link-v1',
    sub: row.id,
  );
}

import 'package:supabase_flutter/supabase_flutter.dart';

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
  );
  final String id, companyId, companyName, role, requestedAccess, state;
  final String displayName, issuedName;
  final String? recipientAlias;
  final int nameRevision;
  final bool preparerApproved, credentialsReady;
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
        ].contains(raw['requested_access_profile']) ||
        !const [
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
        raw['preparer_approved'] is! bool ||
        raw['credential_ready'] is! bool ||
        raw['can_login'] != false ||
        raw['access_effective'] != false ||
        ((raw['requested_access_profile'] == 'company_full_support') !=
            (raw['role'] == 'manager'))) {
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
    );
  }
}

class SupportSubPage142 {
  SupportSubPage142._(this.items, this.nextAfter);
  final List<SupportSubId142> items;
  final String? nextAfter;
  factory SupportSubPage142.parse(Object? raw, String actor, {int limit = 50}) {
    if (raw is! Map ||
        raw['contract_version'] != 144 ||
        raw['actor_id'] != actor ||
        (raw['main_id'] != null && !_uuid(raw['main_id'])) ||
        raw['items'] is! List ||
        (raw['items'] as List).length > limit) {
      throw const FormatException('Invalid main identity scope');
    }
    final items = (raw['items'] as List)
        .map(SupportSubId142.parse)
        .toList(growable: false);
    if ((items.isNotEmpty && raw['main_id'] == null) ||
        items.map((x) => x.id).toSet().length != items.length ||
        items.map((x) => x.companyId).toSet().length != items.length) {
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
          ].contains(raw['name_revision']))
        throw StateError('Alias update not verified');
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
      final raw = await lease.rpc('my_support_sub_ids144', {
        'p_limit': 50,
        'p_after': after,
      });
      await lease.ready();
      if (client.auth.currentUser?.id != actor)
        throw StateError('Main identity changed');
      return SupportSubPage142.parse(raw, actor);
    } finally {
      lease.dispose();
    }
  }
}

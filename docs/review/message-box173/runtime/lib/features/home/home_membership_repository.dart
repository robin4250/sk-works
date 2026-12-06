import '../support/support_extra_permissions170.dart';
import '../../international/language_controller.dart';
import 'package:flutter/widgets.dart';
import '../auth/secondary_reset_session_guard.dart';
import '../auth/apple_session_navigation_binding.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../shared/trade_document_form_session.dart';
import '../people/member_card_permission.dart';

enum HomeCardRoute { current, legacyOwner, unavailable }

class HomeModuleAvailability {
  const HomeModuleAvailability.unknown()
    : verified = false,
      advertisedCards = const {};
  const HomeModuleAvailability._(this.advertisedCards) : verified = true;

  factory HomeModuleAvailability.fromResponse(Object? raw, String companyId) {
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['company_id'] != companyId ||
        raw['cards'] is! Map) {
      return const HomeModuleAvailability.unknown();
    }
    final cards = raw['cards'] as Map;
    if (cards.keys.any(
          (key) => key is! String || !knownMemberCardKeys.contains(key),
        ) ||
        cards.values.any(
          (mode) => !const ['none', 'read', 'edit'].contains(mode),
        )) {
      return const HomeModuleAvailability.unknown();
    }
    return HomeModuleAvailability._(
      Set.unmodifiable(cards.keys.cast<String>()),
    );
  }

  final bool verified;
  final Set<String> advertisedCards;
}

class HomeIdentity {
  const HomeIdentity({
    required this.role,
    required this.companyName,
    required this.displayName,
    this.permissions = const {},
    this.companyId,
    this.moduleAvailability = const HomeModuleAvailability.unknown(),
    this.supportFullBusiness = false,
    this.supportSubAccount = false,
  });

  final String role;
  final String companyName;
  final String displayName;
  final String? companyId;
  final Map<String, bool> permissions;
  final HomeModuleAvailability moduleAvailability;
  final bool supportFullBusiness;
  final bool supportSubAccount;
  bool get isSupportAccount => supportSubAccount || supportFullBusiness;

  HomeCardRoute routeForCard(String card) {
    if (!moduleAvailability.verified) return HomeCardRoute.unavailable;
    // Billing delegates use the scoped financial card. Owners retain the
    // existing complete settings/branding/approver workflow in that card.
    if (isAdmin && card == 'invoice_payments') {
      return HomeCardRoute.legacyOwner;
    }
    if (!moduleAvailability.advertisedCards.contains(card)) {
      return isAdmin ? HomeCardRoute.legacyOwner : HomeCardRoute.unavailable;
    }
    return can('can_view_card_$card')
        ? HomeCardRoute.current
        : HomeCardRoute.unavailable;
  }

  bool get isAdmin => role == 'owner' || role == 'admin' || supportFullBusiness;
  bool get isViewer => role == 'viewer';
  bool get canReviewEmployeeOnboarding =>
      (isAdmin || isSubAdmin) &&
      permissions['can_review_employee_onboarding'] == true;

  bool get isSubAdmin => role == 'manager';
  bool get isManagement => isAdmin || isSubAdmin;

  bool can(String key) {
    if (key == 'can_approve_daily_report_edits') {
      return permissions[key] ?? false;
    }
    if (role == 'owner' || role == 'admin') return true;
    return permissions[key] ?? false;
  }

  String get roleLabel => switch (role) {
    'owner' => SkoLanguageController.tr('管理者'),
    'admin' => SkoLanguageController.tr('管理者'),
    'manager' => SkoLanguageController.tr('サブ管理者'),
    'viewer' => SkoLanguageController.tr('閲覧者'),
    _ => SkoLanguageController.tr('一般ユーザー'),
  };
}

class HomeMembershipRepository {
  HomeMembershipRepository._(this._client);
  HomeMembershipRepository.forClient(this._client);

  final SupabaseClient _client;

  static HomeMembershipRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return HomeMembershipRepository._(client);
  }

  Future<String> loadRole() async => (await loadIdentity()).role;

  Future<HomeIdentity> loadIdentity({String? companyId}) async {
    if (_client.auth.currentSession == null) {
      return _loadIdentityOnce(companyId: companyId, retry: false);
    }
    // A token refresh may retire a strict document lease even though the
    // authenticated actor and server session are unchanged. A read can restart
    // once; a sign-out, actor/SID change (including A-B-A) cannot restart it.
    final scope = SecondaryResetSessionGuard(
      currentSession: () => _client.auth.currentSession,
      changes: _client.auth.onAuthStateChange,
    );
    try {
      final result = await _loadIdentityOnce(companyId: companyId, retry: true);
      await scope.checkAfterQueuedEvents();
      return result;
    } finally {
      await scope.close();
    }
  }

  Future<HomeIdentity> _loadIdentityOnce({
    String? companyId,
    required bool retry,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const HomeIdentity(
        role: 'viewer',
        companyName: 'SKO',
        displayName: 'ユーザー',
        permissions: {},
      );
    }

    final captured = _client.auth.currentSession;
    if (captured == null) {
      throw StateError('ログイン状態を確認してください。');
    }
    final lease = TradeDocumentFormSession(_client);
    try {
      await lease.ready();
      final raw = await lease.readOwnMemberships();
      if (raw is! List || raw.any((row) => row is! Map)) {
        throw StateError('会社を確認できません。');
      }
      final rows = raw
          .whereType<Map>()
          .where((row) => companyId == null || row['company_id'] == companyId)
          .toList();
      if (rows.length != 1 || (companyId == null && raw.length != 1)) {
        throw StateError('対象の会社を選択して開き直してください。');
      }
      final selectedCompany = rows.single['company_id'];
      if (selectedCompany is! String || selectedCompany.isEmpty) {
        throw StateError('会社を確認できません。');
      }

      // Membership role is authoritative. Once it is loaded, optional home
      // enrichment must never downgrade owner/admin/manager to viewer.
      final rawRole = rows.first['role']?.toString() ?? 'viewer';
      final role = rawRole == 'employee' ? 'worker' : rawRole;
      var supportFullBusiness = false;
      var supportSubAccount = false;
      var supportAddons = <String, bool>{};
      if (user.appMetadata.containsKey('sko_support_sub_id')) {
        final binding = AppleSessionNavigationBinding.fromSession(captured);
        final support = await lease.rpc('support_business_identity146', {});
        if (binding == null ||
            support is! Map ||
            support['protocol'] != 'sko-support-business-v1' ||
            support['actor_id'] != user.id ||
            support['session_id'] != binding.sessionId ||
            support['sub_id'] != user.appMetadata['sko_support_sub_id'] ||
            support['company_id'] != selectedCompany ||
            support['actual_role'] != role ||
            support['full_business'] is! bool) {
          throw StateError('サポート対象の会社を確認できません。');
        }
        supportAddons = supportExtraContext170(
          await lease.rpc('support_extra_context170', {}),
          actor: user.id,
          company: selectedCompany,
          sub: user.appMetadata['sko_support_sub_id'] as String,
          session: binding.sessionId,
        );
        supportSubAccount = true;
        supportFullBusiness =
            support['full_business'] == true && role == 'manager';
      }

      List<dynamic> companies = const [];
      List<dynamic> profiles = const [];
      dynamic permissionValue;
      dynamic payrollAdjustmentPermissionValue;
      Object? taxRateAccess;
      Object? loadedCardAccess;
      bool canReviewOnboarding = false;

      // Independent reads use the same captured token; publish only after
      // the existing lease and server-session guards accept the result.
      await Future.wait<void>([
        () async {
          try {
            if (raw.length != 1 ||
                !const {'owner', 'admin', 'manager'}.contains(role)) {
              return;
            }
            canReviewOnboarding =
                await _client
                    .rpc('can_review_employee_onboarding')
                    .setHeader(
                      'Authorization',
                      'Bearer ${captured.accessToken}',
                    ) ==
                true;
          } catch (_) {
            // A feature flag or management role is not proof of approval access.
          }
        }(),
        () async {
          try {
            companies = await _client
                .from('companies')
                .select('name')
                .eq('id', selectedCompany)
                .limit(1)
                .setHeader('x-sko-card-contract', '142')
                .setHeader('Authorization', 'Bearer ${captured.accessToken}');
          } catch (_) {
            // Company display data is optional for role resolution.
          }
        }(),
        () async {
          try {
            profiles = await _client
                .from('user_profiles')
                .select('display_name')
                .eq('user_id', user.id)
                .limit(1)
                .setHeader('x-sko-card-contract', '142')
                .setHeader('Authorization', 'Bearer ${captured.accessToken}');
          } catch (_) {
            // Profile display data is optional for role resolution.
          }
        }(),
        () async {
          try {
            if (raw.length == 1) {
              permissionValue = await _client
                  .rpc('current_feature_permissions')
                  .setHeader('x-sko-card-contract', '142')
                  .setHeader('Authorization', 'Bearer ${captured.accessToken}');
            }
          } catch (_) {
            // Feature permission enrichment must not erase the membership role.
          }
        }(),
        () async {
          try {
            if (raw.length == 1) {
              payrollAdjustmentPermissionValue = await _client
                  .rpc('current_payroll_adjustment_permissions')
                  .setHeader('x-sko-card-contract', '142')
                  .setHeader('Authorization', 'Bearer ${captured.accessToken}');
            }
          } catch (_) {
            // Payroll permission enrichment must not erase the membership role.
          }
        }(),
        () async {
          if (role == 'manager' || role == 'viewer') {
            try {
              taxRateAccess = await _client
                  .rpc(
                    'my_tax_rate_card_access',
                    params: {'p_company_id': selectedCompany},
                  )
                  .setHeader('x-sko-card-contract', '142')
                  .setHeader('Authorization', 'Bearer ${captured.accessToken}');
            } catch (_) {
              // A delegated card must stay hidden without a verified grant.
            }
          }
        }(),
        () async {
          if (const {'owner', 'admin', 'manager', 'viewer'}.contains(role)) {
            try {
              loadedCardAccess = await _client
                  .rpc(
                    'my_member_card_access',
                    params: {'p_company_id': selectedCompany},
                  )
                  .setHeader('x-sko-card-contract', '142')
                  .setHeader('Authorization', 'Bearer ${captured.accessToken}');
            } catch (_) {
              // A missing/denied V2 contract never enables a delegated card.
            }
          }
        }(),
      ]);
      final cardAccess = loadedCardAccess;

      final permissions = <String, bool>{
        if (permissionValue is Map)
          for (final entry in permissionValue.entries)
            entry.key.toString(): entry.value == true,
        if (payrollAdjustmentPermissionValue is Map) ...{
          'can_view_payroll_adjustments':
              payrollAdjustmentPermissionValue['can_view'] == true,
          'can_manage_payroll_adjustments':
              payrollAdjustmentPermissionValue['can_manage'] == true,
        },
      };
      permissions['can_review_employee_onboarding'] = canReviewOnboarding;
      // Only the company-scoped RPC can enable this delegated card.
      permissions.remove('can_view_company_tax_rates');
      if (taxRateAccess == 'read' || taxRateAccess == 'edit') {
        permissions['can_view_company_tax_rates'] = true;
      }

      // Legacy feature payloads cannot mint a per-card capability.
      permissions.removeWhere(
        (key, _) =>
            key.startsWith('can_view_card_') ||
            key.startsWith('can_edit_card_'),
      );
      permissions.remove('can_view_individual_payroll_settings');
      permissions.remove('can_manage_individual_payroll_settings');
      for (final key in knownMemberCardKeys) {
        permissions['can_view_card_$key'] = false;
        permissions['can_edit_card_$key'] = false;
      }
      if ((role == 'manager' || role == 'viewer') &&
          cardAccess is Map &&
          cardAccess['contract_version'] == 2 &&
          cardAccess['company_id'] == selectedCompany &&
          cardAccess['cards'] is Map) {
        final cards = cardAccess['cards'] as Map;
        if (cards.keys.every(
              (key) => key is String && knownMemberCardKeys.contains(key),
            ) &&
            cards.values.every(
              (mode) => mode == 'none' || mode == 'read' || mode == 'edit',
            )) {
          for (final key in knownMemberCardKeys) {
            final mode = cards[key];
            permissions['can_view_card_$key'] =
                mode == 'read' || mode == 'edit';
            permissions['can_edit_card_$key'] = mode == 'edit';
          }
          permissions['can_view_individual_payroll_settings'] =
              permissions['can_view_card_payroll_settings'] == true;
          permissions['can_manage_individual_payroll_settings'] =
              permissions['can_edit_card_payroll_settings'] == true;
        }
      }

      permissions['can_view_message_box'] = false;
      try {
        final scope = await lease.rpc('message_box_context172', {
          'p_company': selectedCompany,
        });
        final binding = AppleSessionNavigationBinding.fromSession(captured);
        if (scope is Map &&
            scope['protocol'] == 'sko-message-box-v172' &&
            scope['actor_id'] == user.id &&
            scope['session_id'] == binding?.sessionId &&
            scope['company_id'] == selectedCompany &&
            scope['can_view'] is bool) {
          permissions['can_view_message_box'] = scope['can_view'] == true;
        }
      } catch (_) {
        // Optional new module fails closed without interrupting ordinary login.
      }

      for (final key in supportReadAddonKeys170) {
        permissions['can_view_card_$key'] =
            supportSubAccount && supportAddons[key] == true;
        permissions['can_edit_card_$key'] = false;
      }
      if (role == 'manager' || role == 'viewer') {
        permissions['can_manage_attendance'] =
            permissions['can_edit_card_attendance_list'] == true;
        permissions['can_view_attendance_list'] =
            permissions['can_view_card_attendance_list'] == true;
        permissions['can_view_admin_site_data'] =
            permissions['can_view_card_admin_sites'] == true;
        permissions['can_manage_admin_site_data'] =
            permissions['can_edit_card_admin_sites'] == true;
      }

      final companyName = companies.isNotEmpty
          ? (companies.first['name']?.toString() ?? 'SKO')
          : 'SKO';
      final displayName =
          profiles.isNotEmpty &&
              (profiles.first['display_name']?.toString().trim().isNotEmpty ??
                  false)
          ? profiles.first['display_name'].toString()
          : user.phone ?? user.email ?? 'ユーザー';

      await lease.ready();
      return HomeIdentity(
        role: role,
        companyId: selectedCompany,
        companyName: companyName,
        displayName: displayName,
        permissions: permissions,
        supportFullBusiness: supportFullBusiness,
        supportSubAccount: supportSubAccount,
        moduleAvailability: HomeModuleAvailability.fromResponse(
          cardAccess,
          selectedCompany,
        ),
      );
    } catch (_) {
      final state = WidgetsBinding.instance.lifecycleState;
      final foreground = state == null || state == AppLifecycleState.resumed;
      if (retry &&
          !lease.isCurrent &&
          foreground &&
          SecondaryResetSessionGuard.identityOf(captured) != null &&
          SecondaryResetSessionGuard.identityOf(captured) ==
              SecondaryResetSessionGuard.identityOf(
                _client.auth.currentSession,
              )) {
        lease.dispose();
        return _loadIdentityOnce(companyId: companyId, retry: false);
      }
      rethrow;
    } finally {
      lease.dispose();
    }
  }
}

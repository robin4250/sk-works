import '../notifications/shared_company_notification_repository75.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../home/home_membership_repository.dart';

/// Categories preserve their own existing approval authorization. Membership in
/// the registration reviewer group never grants financial-card access.
enum ApprovalInboxKind {
  onboarding,
  sharedCompany,
  dailyReport,
  attendance,
  paidLeave,
  site,
  personnel,
  qualification,
  routeBilling,
}

class ApprovalInboxScope {
  const ApprovalInboxScope(this.identity);
  final HomeIdentity identity;
  Set<ApprovalInboxKind> get allowed {
    if (!identity.isAdmin && !identity.isSubAdmin) return const {};
    final p = identity.permissions;
    final admin = identity.isAdmin;
    final registration = admin || p['can_review_employee_onboarding'] == true;
    final attendance =
        admin || (registration && p['can_manage_attendance'] == true);
    return {
      if (registration) ApprovalInboxKind.onboarding,
      if (admin && p['can_view_card_trade_companies'] == true)
        ApprovalInboxKind.sharedCompany,
      if (p['can_approve_daily_report_edits'] == true)
        ApprovalInboxKind.dailyReport,
      if (attendance) ApprovalInboxKind.attendance,
      if (attendance) ApprovalInboxKind.paidLeave,
      if (admin || p['can_manage_admin_site_data'] == true)
        ApprovalInboxKind.site,
      if (admin || p['can_view_card_employee_resources'] == true)
        ApprovalInboxKind.personnel,
      if (admin || p['can_manage_qualifications'] == true)
        ApprovalInboxKind.qualification,
      if (admin ||
          (identity.isSubAdmin && p['can_edit_card_invoice_payments'] == true))
        ApprovalInboxKind.routeBilling,
    };
  }
}

class ApprovalInboxSnapshot {
  const ApprovalInboxSnapshot({
    required this.counts,
    this.unavailable = const {},
  });
  final Map<ApprovalInboxKind, int> counts;
  final Set<ApprovalInboxKind> unavailable;
  int get count => counts.values.fold(0, (a, b) => a + b);
  bool get complete => unavailable.isEmpty;
}

typedef ApprovalInboxRead = Future<Object?> Function(ApprovalInboxKind kind);

/// Exact request IDs are deduplicated within a category; identical UUIDs in
/// unrelated categories are separate business requests.
Future<ApprovalInboxSnapshot> readApprovalInbox({
  required Set<ApprovalInboxKind> allowed,
  required ApprovalInboxRead read,
}) async {
  final counts = <ApprovalInboxKind, int>{};
  final unavailable = <ApprovalInboxKind>{};
  await Future.wait(
    allowed.map((kind) async {
      try {
        final rows = await read(kind);
        if (rows is! List) throw const FormatException('Invalid approval list');
        final ids = <String>{};
        for (final row in rows) {
          if (row is! Map) throw const FormatException('Invalid approval row');
          if (kind == ApprovalInboxKind.site &&
              (row['status'] != 'pending' || row['can_review'] != true)) {
            continue;
          }
          if (kind == ApprovalInboxKind.qualification &&
              (row['status'] != 'pending' || row['can_review'] != true)) {
            continue;
          }
          final id =
              row[switch (kind) {
                ApprovalInboxKind.onboarding => 'invite_id',
                ApprovalInboxKind.attendance => 'request_id',
                ApprovalInboxKind.paidLeave => 'batch_id',
                _ => 'id',
              }];
          if (id is! String ||
              !RegExp(
                r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
              ).hasMatch(id)) {
            throw const FormatException('Invalid approval identity');
          }
          ids.add(id);
        }
        counts[kind] = ids.length;
      } catch (_) {
        unavailable.add(kind);
      }
    }),
  );
  return ApprovalInboxSnapshot(
    counts: Map.unmodifiable(counts),
    unavailable: Set.unmodifiable(unavailable),
  );
}

class ApprovalInboxRepository {
  ApprovalInboxRepository(this.client);
  final SupabaseClient client;

  static final _pending = Expando<Map<String, Future<ApprovalInboxSnapshot>>>();

  /// The home and menu badges can request the same count in the same frame.
  /// Share only that in-flight read; completed grants/counts are never cached.
  Future<ApprovalInboxSnapshot> load(HomeIdentity identity) {
    final session = client.auth.currentSession;
    if (session == null) return _loadOnce(identity);
    final kinds = ApprovalInboxScope(
      identity,
    ).allowed.map((k) => k.name).toList()..sort();
    final key = '${identity.companyId}:${identity.role}:${kinds.join(',')}';
    final reads = _pending[session] ??= {};
    return reads[key] ??= _loadOnce(identity).then(
      (value) {
        reads.remove(key);
        return value;
      },
      onError: (Object error, StackTrace trace) {
        reads.remove(key);
        Error.throwWithStackTrace(error, trace);
      },
    );
  }

  Future<ApprovalInboxSnapshot> _loadOnce(HomeIdentity identity) async {
    final token = client.auth.currentSession?.accessToken;
    final actor = client.auth.currentUser?.id;
    final cid = identity.companyId;
    if (token == null ||
        actor == null ||
        cid == null ||
        client.auth.currentSession!.isExpired) {
      throw StateError('ログインと会社を確認してください。');
    }
    Future<void> requireScope() async {
      if (client.auth.currentSession?.accessToken != token) {
        throw StateError('ログイン状態が変わりました。');
      }
      final rows = await client
          .from('company_members')
          .select('company_id')
          .eq('user_id', actor)
          .isFilter('employment_ended_at', null)
          .limit(2)
          .setHeader('Authorization', 'Bearer $token');
      if (client.auth.currentSession?.accessToken != token ||
          rows.length != 1 ||
          rows.single['company_id'] != cid) {
        throw StateError('対象会社が変わりました。ホームから開き直してください。');
      }
    }

    await requireScope();
    // Re-read grants instead of treating a Home widget captured before a role
    // change as authority for approval counts.
    final effective = await HomeMembershipRepository.forClient(
      client,
    ).loadIdentity(companyId: cid);
    await requireScope();
    final snapshot = await readApprovalInbox(
      allowed: ApprovalInboxScope(effective).allowed,
      read: (kind) async {
        if (kind == ApprovalInboxKind.sharedCompany) {
          return SharedCompanyNotificationRepository75(client).pending(cid);
        }
        if (kind == ApprovalInboxKind.onboarding) {
          final allowed = await client
              .rpc('can_review_employee_onboarding')
              .setHeader('Authorization', 'Bearer $token');
          if (allowed != true) throw StateError('承認担当が変更されています。');
        }
        if (kind == ApprovalInboxKind.dailyReport) {
          return client
              .from('daily_report_edit_requests')
              .select('id')
              .eq('status', 'pending')
              .eq('company_id', cid)
              .setHeader('Authorization', 'Bearer $token');
        }
        final rpc = switch (kind) {
          ApprovalInboxKind.sharedCompany => throw StateError(
            'Unexpected sharing source',
          ),
          ApprovalInboxKind.onboarding =>
            'pending_employee_onboarding_review_rows',
          ApprovalInboxKind.attendance => 'pending_attendance_correction_rows',
          ApprovalInboxKind.paidLeave => 'pending_paid_leave_request_batches',
          ApprovalInboxKind.site => 'site_information_request',
          ApprovalInboxKind.personnel => 'pending_worker_personnel_changes',
          ApprovalInboxKind.qualification =>
            'personal_qualification_submission',
          ApprovalInboxKind.routeBilling =>
            'pending_route_billing_quantity_rows',
          ApprovalInboxKind.dailyReport => throw StateError(
            'Unexpected approval source',
          ),
        };
        final result = await client
            .rpc(
              rpc,
              params:
                  kind == ApprovalInboxKind.qualification ||
                      kind == ApprovalInboxKind.site
                  ? {'p_action': 'list', 'p_data': <String, dynamic>{}}
                  : null,
            )
            .setHeader('Authorization', 'Bearer $token');
        if (kind == ApprovalInboxKind.qualification && result is Map) {
          return result['items'];
        }
        return result;
      },
    );
    await requireScope();
    return snapshot;
  }
}

import 'shared_company_notification_repository75.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import 'app_notification_repository.dart';
import 'scoped_required_document_attention_repository.dart';
import 'required_document_evidence.dart';
import 'attention_center_item.dart';
import 'notification_business_status.dart';

class AttentionCenterData {
  const AttentionCenterData({
    required this.snapshot,
    required this.notificationsById,
    required this.notificationIdsByItemKey,
    required this.unavailableSources,
  });

  final AttentionCenterSnapshot snapshot;
  final Map<String, AppNotificationRecord> notificationsById;
  final Map<String, List<String>> notificationIdsByItemKey;
  final Set<String> unavailableSources;
}

class AttentionCenterRepository {
  AttentionCenterRepository._(this._client, this._notifications);
  final SupabaseClient _client;
  final AppNotificationRepository _notifications;

  static AttentionCenterRepository? maybeCreate() {
    final notifications = AppNotificationRepository.maybeCreate();
    if (notifications == null) {
      return null;
    }
    return AttentionCenterRepository._(SupabaseBackend.client, notifications);
  }

  Future<AttentionCenterData> load({
    Set<String>? availableActionKeys,
    String? companyId,
    String? Function()? currentCompany,
  }) async {
    final failures = <String>{};
    var notifications = const <AppNotificationRecord>[];
    final items = <AttentionCenterItem>[];
    Future<void> readSource(String source, Future<void> Function() read) async {
      try {
        await read();
      } catch (_) {
        failures.add(source);
      }
    }

    await Future.wait([
      readSource('notifications', () async {
        notifications = await _notifications.load();
        items.addAll(
          notifications.map(
            (item) => mapAttentionNotification(
              item,
              availableActionKeys: availableActionKeys,
            ),
          ),
        );
      }),
      readSource('required_documents', () async {
        items.addAll(
          mapRequiredDocumentAttention(
            await ScopedRequiredDocumentAttentionRepository(
              _client,
            ).load(companyId: companyId, currentCompany: currentCompany),
            availableActionKeys: availableActionKeys,
          ),
        );
      }),
      readSource('shared_company_requests', () async {
        if (companyId == null) return;
        List<Map<String, dynamic>> rows;
        try {
          rows = await SharedCompanyNotificationRepository75(
            _client,
          ).pending(companyId);
        } on PostgrestException catch (e) {
          if (e.code == '42501') return;
          rethrow;
        }
        if (currentCompany != null && currentCompany() != companyId) {
          throw StateError('Company changed');
        }
        items.addAll(
          rows.map(
            (r) => AttentionCenterItem(
              id: r['id'] as String,
              source: 'shared_company_requests',
              title: '共有会社の連携申請',
              body: r['company_name'] as String,
              state: AttentionCenterState.pending,
              actionKey: sharedCompanyRequestAction75,
              actionId: r['id'] as String,
              createdAt: DateTime.tryParse(r['created_at'] as String? ?? ''),
              read: true,
              actionable: _canOpen(
                sharedCompanyRequestAction75,
                availableActionKeys,
              ),
              evidenceRank: 30,
            ),
          ),
        );
      }),
      readSource('employee_onboarding', () async {
        final token = _client.auth.currentSession?.accessToken;
        if (token == null) throw StateError('Sign-in required');
        final allowed = await _client.rpc('can_review_employee_onboarding');
        if (allowed != true) return;
        final rows = await _client.rpc(
          'pending_employee_onboarding_review_rows',
        );
        if (_client.auth.currentSession?.accessToken != token ||
            (companyId != null &&
                currentCompany != null &&
                currentCompany() != companyId)) {
          throw StateError('Company or account changed');
        }
        items.addAll(
          mapEmployeeOnboardingAttention(
            rows,
            companyId: companyId,
            availableActionKeys: availableActionKeys,
          ),
        );
      }),
      readSource('paid_leave', () async {
        items.addAll(
          mapPaidLeaveAttention(
            await _client.rpc('pending_paid_leave_request_batches'),
            availableActionKeys: availableActionKeys,
          ),
        );
      }),
      readSource('route_billing_quantity', () async {
        items.addAll(
          mapRouteBillingQuantityAttention(
            await _client.rpc('pending_route_billing_quantity_rows'),
          ),
        );
      }),
      readSource('qualification_photos', () async {
        items.addAll(
          mapQualificationPhotoAttention(
            await _client.rpc(
              'personal_qualification_submission',
              params: {'p_action': 'list', 'p_data': <String, dynamic>{}},
            ),
          ),
        );
      }),
      readSource('generation_settings', () async {
        items.addAll(
          mapGenerationAttention(
            await _client.rpc('current_generation_setting_attention'),
            availableActionKeys: availableActionKeys,
          ),
        );
      }),
    ]);
    final idsByKey = <String, List<String>>{};
    for (final item in notifications) {
      final key = mapAttentionNotification(item).deduplicationKey;
      idsByKey.putIfAbsent(key, () => []).add(item.id);
    }
    return AttentionCenterData(
      snapshot: AttentionCenterSnapshot(items, now: DateTime.now()),
      notificationsById: Map.unmodifiable({
        for (final item in notifications) item.id: item,
      }),
      notificationIdsByItemKey: Map.unmodifiable({
        for (final entry in idsByKey.entries)
          entry.key: List<String>.unmodifiable(entry.value),
      }),
      unavailableSources: Set.unmodifiable(failures),
    );
  }
}

bool _canOpen(String? action, Set<String>? available) =>
    action != null &&
    action.isNotEmpty &&
    (available == null || available.contains(action));
String? _text(Object? value) => value?.toString();
DateTime? _date(Object? value) => DateTime.tryParse(value?.toString() ?? '');

AttentionCenterItem mapAttentionNotification(
  AppNotificationRecord item, {
  Set<String>? availableActionKeys,
}) {
  final state = item.hasBusinessTarget
      ? switch (item.businessStatus.state) {
          NotificationBusinessState.pending => AttentionCenterState.pending,
          NotificationBusinessState.completed => AttentionCenterState.completed,
          NotificationBusinessState.rejected => AttentionCenterState.rejected,
          NotificationBusinessState.cancelled => AttentionCenterState.cancelled,
          NotificationBusinessState.unknown => AttentionCenterState.unknown,
        }
      : AttentionCenterState.information;
  return AttentionCenterItem(
    id: item.id,
    source: 'notification',
    title:
        item.kind == 'resident_tax_reminder' &&
            state == AttentionCenterState.completed
        ? '${item.title}（更新確認済み）'
        : item.title,
    body: item.body,
    metadata: item.kind == 'resident_tax_reminder'
        ? {
            'resident_tax_reminder': true,
            'tax_year': item.businessStatus.targetDate?.year,
          }
        : const {},
    state: state,
    actionKey: item.actionKey,
    actionId: item.actionId,
    targetName: item.businessStatus.targetName,
    targetDate: item.businessStatus.targetDate,
    createdAt: item.createdAt,
    read: item.read,
    actionable: _canOpen(item.actionKey, availableActionKeys),
    evidenceRank: state == AttentionCenterState.unknown ? 0 : 20,
  );
}

List<AttentionCenterItem> mapRequiredDocumentAttention(
  Object? raw, {
  Set<String>? availableActionKeys,
}) {
  if (raw is Map && raw.containsKey('evidence_contract_version')) {
    final evidence = RequiredDocumentEvidenceSnapshot.fromJson(raw);
    return [
      for (final item in evidence.items)
        if (item.state == RequiredDocumentEvidenceState.missing ||
            item.state == RequiredDocumentEvidenceState.unknown)
          AttentionCenterItem(
            id: '${evidence.companyId}:${evidence.workerId}:${item.id}',
            source: 'required_document',
            title: evidence.labelFor(item),
            body: item.statusLabel,
            state: item.state == RequiredDocumentEvidenceState.missing
                ? AttentionCenterState.pending
                : AttentionCenterState.unknown,
            actionKey: 'document_register',
            metadata: {
              'document_name': item.name,
              'document_scope': item.scope,
              'document_qualify_scope':
                  evidence.items
                      .where((entry) => entry.name == item.name)
                      .length >
                  1,
              'requirement_id': item.id,
              'company_id': evidence.companyId,
              'worker_id': evidence.workerId,
            },
            evidenceRank: 10,
            actionable: _canOpen('document_register', availableActionKeys),
          ),
    ];
  }
  if (raw is! Map || raw['missing_names'] is! List) {
    return const [];
  }
  final unknown = raw['unknown_names'];
  if (unknown != null &&
      (unknown is! List ||
          unknown.any((name) => name is! String || name.trim().isEmpty) ||
          unknown.toSet().length != unknown.length ||
          unknown.any(
            (name) => (raw['missing_names'] as List).contains(name),
          ))) {
    throw const FormatException('Required-document evidence is inconsistent');
  }
  return [
    for (final name in raw['missing_names'] as List)
      if (name is String && name.trim().isNotEmpty)
        AttentionCenterItem(
          id: name,
          source: 'required_document',
          title: name,
          state: AttentionCenterState.pending,
          actionKey: 'document_register',
          metadata: {'document_name': name},
          evidenceRank: 10,
          actionable: _canOpen('document_register', availableActionKeys),
        ),
    if (unknown is List)
      for (final name in unknown)
        AttentionCenterItem(
          id: name as String,
          source: 'required_document',
          title: name,
          body: '添付・登録情報を確認できません。再読み込みしてください。',
          state: AttentionCenterState.unknown,
          actionKey: 'document_register',
          metadata: {'document_name': name},
          evidenceRank: 10,
          actionable: _canOpen('document_register', availableActionKeys),
        ),
  ];
}

List<AttentionCenterItem> mapPaidLeaveAttention(
  Object? raw, {
  Set<String>? availableActionKeys,
}) {
  if (raw is! List) {
    return const [];
  }
  return [
    for (final row in raw)
      if (row is Map && (_text(row['batch_id'])?.isNotEmpty ?? false))
        AttentionCenterItem(
          id: row['batch_id'].toString(),
          source: 'paid_leave',
          title: '有給申請',
          body: _text(row['reason']) ?? '',
          state: AttentionCenterState.pending,
          actionKey: 'paid_leave_request',
          actionId: row['batch_id'].toString(),
          targetName: _text(row['requested_by_name']),
          targetDate: _date(row['first_date']),
          createdAt: _date(row['submitted_at']),
          metadata: {
            'first_date': row['first_date'],
            'last_date': row['last_date'],
            'date_count': row['date_count'],
            'requested_by': row['requested_by'],
          },
          evidenceRank: 10,
          actionable: _canOpen('paid_leave_request', availableActionKeys),
        ),
  ];
}

List<AttentionCenterItem> mapGenerationAttention(
  Object? raw, {
  Set<String>? availableActionKeys,
}) {
  if (raw is! Map || raw['issues'] is! List) {
    return const [];
  }
  return [
    for (final row in raw['issues'] as List)
      if (row is Map &&
          (_text(row['type'])?.isNotEmpty ?? false) &&
          (_text(row['key'])?.isNotEmpty ?? false))
        AttentionCenterItem(
          id: '${row['type'].toString().length}:${row['type']}:${row['key']}',
          source: 'generation_setting',
          title: _text(row['message']) ?? '',
          state: AttentionCenterState.pending,
          actionKey: _text(row['action_key']),
          actionId: _text(row['action_id']),
          metadata: {
            'type': row['type'],
            'key': row['key'],
            'message': row['message'],
            'action_key': row['action_key'],
            'action_id': row['action_id'],
          },
          deadline: _date(row['deadline']),
          evidenceRank: 10,
          actionable: _canOpen(_text(row['action_key']), availableActionKeys),
        ),
  ];
}

/// This RPC returns only pending requests the authenticated actor can review.
/// Approval access is independent of home shortcut visibility.
List<AttentionCenterItem> mapRouteBillingQuantityAttention(Object? raw) {
  if (raw is! List) return const [];
  final uuid = RegExp(
    r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
  );
  return [
    for (final row in raw)
      if (row is Map &&
          row['status'] == 'pending' &&
          uuid.hasMatch(row['id']?.toString() ?? ''))
        AttentionCenterItem(
          id: row['id'].toString(),
          source: 'route_billing_quantity',
          title: 'ルート請求数量の承認待ち',
          body: _text(row['worker_name']) ?? '',
          state: AttentionCenterState.pending,
          actionKey: 'route_billing_quantity_request',
          actionId: row['id'].toString(),
          targetName: _text(row['customer_name']),
          targetDate: _date(row['work_date']),
          createdAt: _date(row['created_at']),
          evidenceRank: 30,
          actionable: true,
        ),
  ];
}

List<AttentionCenterItem> mapQualificationPhotoAttention(Object? raw) {
  if (raw is! List) throw StateError('資格写真申請を確認できません。');
  final uuid = RegExp(
    r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
  );
  return [
    for (final row in raw)
      if (row is Map &&
          row['status'] == 'pending' &&
          row['can_review'] == true &&
          row['photo_contract_version'] == 1 &&
          uuid.hasMatch(row['id']?.toString() ?? ''))
        AttentionCenterItem(
          id: row['id'].toString(),
          source: 'qualification_photos',
          title: '資格写真の承認待ち',
          body: _text(row['qualification_name']) ?? '',
          state: AttentionCenterState.pending,
          actionKey: 'qualification_photo_request',
          actionId: row['id'].toString(),
          targetName: _text(row['worker_name']),
          createdAt: _date(row['created_at']),
          evidenceRank: 30,
          actionable: true,
        ),
  ];
}

/// Pending registrations come from the approval endpoint, including when their
/// notification is already read or older than the notification page limit.
List<AttentionCenterItem> mapEmployeeOnboardingAttention(
  Object? raw, {
  String? companyId,
  Set<String>? availableActionKeys,
}) {
  if (raw is! List) {
    throw const FormatException('Invalid registration approval rows');
  }
  final uuid = RegExp(
    r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
  );
  final seen = <String>{};
  return [
    for (final row in raw)
      ...(() {
        if (row is! Map ||
            row['invite_id'] is! String ||
            !uuid.hasMatch(row['invite_id'] as String) ||
            row['company_id'] is! String ||
            !uuid.hasMatch(row['company_id'] as String) ||
            (companyId != null && row['company_id'] != companyId) ||
            row['name'] is! String ||
            (row['name'] as String).trim().isEmpty ||
            !seen.add(row['invite_id'] as String)) {
          throw const FormatException('Invalid registration approval identity');
        }
        return [
          AttentionCenterItem(
            id: row['invite_id'] as String,
            source: 'employee_onboarding',
            title: '従業員の本登録承認',
            body: row['name'] as String,
            targetName: row['name'] as String,
            state: AttentionCenterState.pending,
            actionKey: 'employee_onboarding_approval',
            actionId: row['invite_id'] as String,
            createdAt: _date(row['submitted_at']),
            actionable: _canOpen(
              'employee_onboarding_approval',
              availableActionKeys,
            ),
            evidenceRank: 20,
          ),
        ];
      })(),
  ];
}

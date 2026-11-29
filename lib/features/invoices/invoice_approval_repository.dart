import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../shared/invoice_payment_card_session.dart';

class InvoiceApproverCandidate {
  const InvoiceApproverCandidate({
    required this.userId,
    required this.displayName,
    required this.role,
    this.selectedPosition,
  });

  final String userId;
  final String displayName;
  final String role;
  final int? selectedPosition;
}

class InvoiceApprovalRecord {
  const InvoiceApprovalRecord({
    required this.userId,
    required this.name,
    required this.position,
    required this.status,
    required this.canCurrentUserApprove,
    this.approvedAt,
    this.displayDate,
    this.displayDateOverride,
    this.displayDateMode = 'actual',
    this.stampRole = 'confirmation',
    this.canCurrentUserCancel = false,
    this.canCurrentUserEditDisplayDate = false,
    this.stampSurname,
    this.displaySurname,
    this.draftStampSurname,
    this.canCurrentUserSetStampSurname = false,
  });

  final String userId;
  final String name;
  final int position;
  final String status;
  final DateTime? approvedAt;
  final bool canCurrentUserApprove;
  final DateTime? displayDate;
  final DateTime? displayDateOverride;
  final String displayDateMode;
  final String stampRole;
  final bool canCurrentUserCancel;
  final bool canCurrentUserEditDisplayDate;
  final String? stampSurname;

  /// Existing explicit display-name setting; never substitutes approval identity.
  final String? displaySurname;
  final String? draftStampSurname;
  final bool canCurrentUserSetStampSurname;

  // Display dates never modify or substitute the actual approval timestamp.
  DateTime? get stampDisplayDate {
    if (!approved) return null;
    if (displayDateOverride != null) return displayDateOverride;
    if (displayDateMode == 'none') return null;
    if (displayDate != null) return displayDate;
    return displayDateMode == 'actual'
        ? InvoiceApprovalRepository._japanDate(approvedAt)
        : null;
  }

  bool get approved => status == 'approved';
}

class InvoiceStampSurnameReadException implements Exception {
  const InvoiceStampSurnameReadException();
  @override
  String toString() => '承認印の名字を確認できません。再確認してから帳票を開いてください。';
}

class InvoiceStampSurnameMetadata {
  const InvoiceStampSurnameMetadata({
    this.snapshotSurname,
    this.draftSurname,
    this.canSet = false,
  });
  final String? snapshotSurname;
  final String? draftSurname;
  final bool canSet;

  static InvoiceStampSurnameMetadata match(
    String invoiceId,
    Map<String, dynamic> approval,
    Map<String, dynamic>? name,
  ) {
    if (name == null) return const InvoiceStampSurnameMetadata();
    if (name['invoice_id'] != invoiceId ||
        name['user_id'] != approval['approver_user_id'] ||
        name['status'] != approval['status']) {
      throw const InvoiceStampSurnameReadException();
    }
    if (approval['status'] == 'approved') {
      final actual = DateTime.tryParse(
        approval['approved_at']?.toString() ?? '',
      );
      final captured = DateTime.tryParse(name['approved_at']?.toString() ?? '');
      if (approval['approved_at'] == null &&
          name['approved_at'] == null &&
          name['snapshot_surname'] == null) {
        return const InvoiceStampSurnameMetadata();
      }
      if (actual == null ||
          captured == null ||
          !actual.isAtSameMomentAs(captured)) {
        throw const InvoiceStampSurnameReadException();
      }
      final snapshot = _surname(name['snapshot_surname']);
      if (name['snapshot_surname'] != null && snapshot == null) {
        throw const InvoiceStampSurnameReadException();
      }
      return InvoiceStampSurnameMetadata(snapshotSurname: snapshot);
    }
    if (approval['status'] == 'pending' && name['snapshot_surname'] != null) {
      throw const InvoiceStampSurnameReadException();
    }
    if (approval['status'] == 'pending' &&
        approval['approved_at'] == null &&
        name['approved_at'] == null &&
        name['can_set_surname'] == true) {
      return InvoiceStampSurnameMetadata(
        draftSurname: _surname(name['draft_surname']),
        canSet: true,
      );
    }
    return const InvoiceStampSurnameMetadata();
  }

  static String? _surname(dynamic value) {
    if (value is! String ||
        value.trim().isEmpty ||
        value.length > 30 ||
        value.contains(RegExp(r'[\r\n]'))) {
      return null;
    }
    return value;
  }
}

class InvoiceApprovalRepository {
  InvoiceApprovalRepository._(this._client) : cardSession = null;

  InvoiceApprovalRepository.forTesting(this._client) : cardSession = null;

  InvoiceApprovalRepository.forCard(this._client, this.cardSession);

  final SupabaseClient _client;
  final InvoicePaymentCardSession? cardSession;

  Future<dynamic> _rpc(String name, {Map<String, dynamic>? params}) async {
    final scope = cardSession;
    if (scope == null) return _client.rpc(name, params: params);
    const writes = {
      'set_invoice_approvers',
      'approve_invoice',
      'approve_invoice_with_stamp_surname',
      'set_invoice_stamp_surname',
      'cancel_invoice_approval',
      'set_invoice_stamp_display_date',
      'set_invoice_stamp_date_policy',
      'enqueue_due_invoice_approval_notifications',
    };
    if (name == 'invoice_approver_rows') {
      return (await scope.adminWorkspace(reuseLoaded: true))['approvers'];
    }
    if (name == 'set_invoice_approvers') {
      await scope.writeAdmin('approvers', {'user_ids': params?['p_user_ids']});
      return null;
    }
    if (name == 'set_invoice_stamp_date_policy') {
      await scope.writeAdmin('date_policy', {'mode': params?['p_mode']});
      return null;
    }
    if (name == 'enqueue_due_invoice_approval_notifications') {
      throw StateError('通知の送信は管理者設定から操作してください。');
    }
    final invoiceId = params?['p_invoice_id'];
    if (invoiceId != null) {
      await scope.refresh();
      if (writes.contains(name) && !scope.canEdit) {
        throw StateError('請求書の編集権限を確認してください。');
      }
      final saved = await scope.workspace();
      if (!(saved['invoices'] as List).whereType<Map>().any(
        (r) => r['id'] == invoiceId,
      )) {
        throw StateError('この会社の請求書ではありません。');
      }
    }
    return scope.rpc(name, params ?? const {}, edit: writes.contains(name));
  }

  static InvoiceApprovalRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return InvoiceApprovalRepository._(client);
  }

  Future<List<InvoiceApproverCandidate>> loadCandidates() async {
    final raw = await _rpc('invoice_approver_rows');
    if (raw is! List) return const [];
    return raw.map((value) {
      final row = Map<String, dynamic>.from(value as Map);
      return InvoiceApproverCandidate(
        userId: row['user_id']?.toString() ?? '',
        displayName: row['display_name']?.toString() ?? 'SKOユーザー',
        role: row['role']?.toString() ?? '',
        selectedPosition: (row['selected_position'] as num?)?.toInt(),
      );
    }).toList();
  }

  Future<void> saveApprovers(List<String> userIds) async {
    await _rpc('set_invoice_approvers', params: {'p_user_ids': userIds});
  }

  Future<List<InvoiceApprovalRecord>> loadForInvoice(
    String invoiceId, {
    bool allowLegacyInitialization = true,
  }) async {
    if (invoiceId.isEmpty) return const [];
    dynamic raw;
    var legacy = false;
    try {
      raw = await _rpc(
        'invoice_approval_status_rows_v2',
        params: {'p_invoice_id': invoiceId},
      );
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202' && error.code != '42883') rethrow;
      if (!allowLegacyInitialization) rethrow;
      legacy = true;
      raw = await _rpc(
        'invoice_approval_status_rows',
        params: {'p_invoice_id': invoiceId},
      );
    }
    if (raw is! List) return const [];
    Map<String, dynamic>? surnameContract;
    try {
      surnameContract = await _loadSurnameContract(invoiceId);
    } catch (_) {
      // An unknown snapshot must never become a different legacy approval seal.
      throw const InvoiceStampSurnameReadException();
    }
    final names = <String, Map<String, dynamic>>{};
    final nameRows = surnameContract?['names'];
    if (nameRows is List) {
      for (final value in nameRows) {
        if (value is Map && value['user_id'] is String) {
          names[value['user_id'] as String] = Map<String, dynamic>.from(value);
        }
      }
    }
    final legacyNames = <String, Map<String, dynamic>>{};
    final displayActor = _client.auth.currentUser?.id;
    final displayToken = _client.auth.currentSession?.accessToken;
    if (raw.whereType<Map>().any(
      (row) =>
          row['status'] == 'approved' &&
          names[row['approver_user_id']]?['snapshot_surname'] == null,
    )) {
      try {
        final display = await _rpc(
          'invoice_legacy_stamp_surname96',
          params: {'p_invoice_id': invoiceId},
        );
        if (_client.auth.currentUser?.id != displayActor ||
            _client.auth.currentSession?.accessToken != displayToken ||
            display is! Map ||
            display['contract_version'] != 1 ||
            display['invoice_id'] != invoiceId ||
            display['actor_id'] != displayActor ||
            display['rows'] is! List) {
          throw const InvoiceStampSurnameReadException();
        }
        for (final value in display['rows'] as List) {
          if (value is Map && value['user_id'] is String) {
            legacyNames[value['user_id'] as String] = Map<String, dynamic>.from(
              value,
            );
          }
        }
      } on PostgrestException catch (error) {
        if (error.code != 'PGRST202' && error.code != '42883') rethrow;
      }
    }
    return raw.map((value) {
      final row = Map<String, dynamic>.from(value as Map);
      if (surnameContract != null &&
          !names.containsKey(row['approver_user_id'])) {
        throw const InvoiceStampSurnameReadException();
      }
      final surname = InvoiceStampSurnameMetadata.match(
        invoiceId,
        row,
        names[row['approver_user_id']],
      );
      final display = legacyNames[row['approver_user_id']];
      final displaySurname = display?['legacy_display_surname'];
      final displayTime = DateTime.tryParse('${display?['approved_at']}');
      final approvalTime = DateTime.tryParse('${row['approved_at']}');
      final displayMatches =
          row['status'] == 'approved' &&
          displayTime != null &&
          approvalTime != null &&
          displayTime.isAtSameMomentAs(approvalTime);
      return InvoiceApprovalRecord(
        userId: row['approver_user_id']?.toString() ?? '',
        name: row['approver_name']?.toString() ?? 'SKOユーザー',
        stampSurname: surname.snapshotSurname,
        displaySurname:
            displayMatches &&
                displaySurname is String &&
                displaySurname.trim().isNotEmpty &&
                displaySurname.runes.length <= 64 &&
                !RegExp(r'[\u0000-\u001f\u007f]').hasMatch(displaySurname)
            ? displaySurname.trim()
            : null,
        draftStampSurname: surname.draftSurname,
        canCurrentUserSetStampSurname:
            surname.canSet && (cardSession == null || cardSession!.canEdit),
        position: (row['position'] as num?)?.toInt() ?? 1,
        status: row['status']?.toString() ?? 'pending',
        approvedAt: DateTime.tryParse(row['approved_at']?.toString() ?? ''),
        canCurrentUserApprove:
            row['can_current_user_approve'] == true &&
            (cardSession == null || cardSession!.canEdit),
        displayDate: legacy
            ? _japanDate(row['approved_at'])
            : DateTime.tryParse(row['display_date']?.toString() ?? ''),
        displayDateOverride: DateTime.tryParse(
          row['display_date_override']?.toString() ?? '',
        ),
        displayDateMode: row['display_date_mode']?.toString() ?? 'actual',
        stampRole: row['stamp_role']?.toString() ?? 'confirmation',
        canCurrentUserCancel:
            row['can_current_user_cancel'] == true &&
            (cardSession == null || cardSession!.canEdit),
        canCurrentUserEditDisplayDate:
            row['can_current_user_edit_display_date'] == true &&
            (cardSession == null || cardSession!.canEdit),
      );
    }).toList()..sort((a, b) => a.position.compareTo(b.position));
  }

  Future<bool> approve(String invoiceId) async {
    final actor = _client.auth.currentUser?.id;
    if (actor == null) throw StateError('SKOへのログインが必要です。');
    void checkActor() {
      if (_client.auth.currentUser?.id != actor) {
        throw StateError('アカウントが変わりました。請求書を開き直してください。');
      }
    }

    final surnameContract = await _loadSurnameContract(invoiceId);
    checkActor();
    final raw = await _rpc(
      surnameContract?['enabled'] == true
          ? 'approve_invoice_with_stamp_surname'
          : 'approve_invoice',
      params: {'p_invoice_id': invoiceId},
    );
    checkActor();
    return raw == true;
  }

  Future<Map<String, dynamic>?> _loadSurnameContract(String invoiceId) async {
    try {
      final raw = await _rpc(
        'invoice_stamp_surname_rows',
        params: {'p_invoice_id': invoiceId},
      );
      if (raw is! Map || raw['enabled'] is! bool || raw['names'] is! List) {
        throw const InvoiceStampSurnameReadException();
      }
      return Map<String, dynamic>.from(raw);
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202' || error.code == '42883') return null;
      rethrow;
    }
  }

  Future<void> setStampSurname(String invoiceId, String surname) async {
    final value = surname.trim();
    if (value.isEmpty ||
        value.length > 30 ||
        value.contains(RegExp(r'[\r\n]'))) {
      throw ArgumentError('承認印に表示する名字を1〜30文字で入力してください。');
    }
    await _rpc(
      'set_invoice_stamp_surname',
      params: {'p_invoice_id': invoiceId, 'p_surname': value},
    );
  }

  static DateTime? _japanDate(dynamic value) {
    final timestamp = DateTime.tryParse(value?.toString() ?? '');
    if (timestamp == null) return null;
    final japan = timestamp.toUtc().add(const Duration(hours: 9));
    return DateTime(japan.year, japan.month, japan.day);
  }

  Future<void> cancel(String invoiceId) async {
    await _rpc('cancel_invoice_approval', params: {'p_invoice_id': invoiceId});
  }

  Future<void> setDisplayDate(
    String invoiceId,
    String approverUserId,
    DateTime? date,
  ) async {
    await _rpc(
      'set_invoice_stamp_display_date',
      params: {
        'p_invoice_id': invoiceId,
        'p_approver_user_id': approverUserId,
        'p_display_date': date == null
            ? null
            : '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      },
    );
  }

  Future<String?> loadDatePolicy() async {
    final scope = cardSession;
    if (scope != null) {
      final raw = await scope.rpc('invoice_payment_document_settings61', {
        'p_company_id': scope.companyId,
      });
      if (raw is! Map || raw['company_id'] != scope.companyId) {
        throw StateError('帳票設定の会社が一致しません。');
      }
      return raw['invoice_stamp_date_mode']?.toString();
    }
    try {
      final raw = await _rpc('invoice_stamp_date_policy');
      return raw is Map ? raw['mode']?.toString() : null;
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202' || error.code == '42883') return null;
      rethrow;
    }
  }

  Future<void> saveDatePolicy(String mode) async {
    if (!const ['actual', 'closing', 'none'].contains(mode)) {
      throw ArgumentError.value(mode, 'mode');
    }
    await _rpc('set_invoice_stamp_date_policy', params: {'p_mode': mode});
  }

  Future<List<InvoiceApprovalHistoryRecord>> loadHistory(
    String invoiceId,
  ) async {
    final raw = await _rpc(
      'invoice_approval_history',
      params: {'p_invoice_id': invoiceId},
    );
    if (raw is! List) return const [];
    return raw.map((value) {
      final row = Map<String, dynamic>.from(value as Map);
      return InvoiceApprovalHistoryRecord(
        actorName: row['actor_name']?.toString() ?? 'SKOユーザー',
        action: row['action']?.toString() ?? '',
        createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
      );
    }).toList();
  }

  Future<void> enqueueDueNotifications() async {
    await _rpc('enqueue_due_invoice_approval_notifications');
  }
}

class InvoiceApprovalHistoryRecord {
  const InvoiceApprovalHistoryRecord({
    required this.actorName,
    required this.action,
    required this.createdAt,
  });
  final String actorName;
  final String action;
  final DateTime? createdAt;
}

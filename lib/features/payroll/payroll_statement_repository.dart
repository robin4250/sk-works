import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import 'own_draft_bank_admission.dart';

class PayrollStatementRecord {
  const PayrollStatementRecord({
    required this.id,
    required this.companyName,
    required this.workerName,
    required this.periodStart,
    required this.periodEnd,
    required this.grossPay,
    required this.deductions,
    required this.netPay,
    required this.detail,
    this.issuedAt,
    this.reviewConfirmed = false,
    this.reviewedAt,
    this.workflowState,
    this.revision,
    this.ownDraftBankPurpose = false,
    this.ownDraftBankAdmission,
    this.managementBankHidden = false,
  });

  final bool managementBankHidden;
  final bool ownDraftBankPurpose;
  final OwnDraftBankAdmission? ownDraftBankAdmission;
  final int? revision;
  final String? workflowState;
  bool get isDraft => workflowState == 'draft';

  final String id;
  final String companyName;
  final String workerName;
  final DateTime periodStart;
  final DateTime periodEnd;
  final int grossPay;
  final int deductions;
  final int netPay;
  final Map<String, dynamic> detail;
  final DateTime? issuedAt;
  final bool reviewConfirmed;
  final DateTime? reviewedAt;

  bool get isPartnerAllowance => detail['special_salary_policy_version'] is num;
  String get documentLabel => isPartnerAllowance ? '手当明細' : '給与明細';
  String get documentTitle => isPartnerAllowance ? '手当明細書' : '給与明細書';

  String get monthLabel => '${periodEnd.year}年${periodEnd.month}月';
}

class PayrollStatementRepository {
  PayrollStatementRepository._(this._client);

  final SupabaseClient _client;

  static PayrollStatementRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return PayrollStatementRepository._(client);
  }

  Future<Map<String, dynamic>?> loadEmploymentContract(
    String statementId,
    int revision,
  ) async {
    try {
      final result = await _client.rpc(
        'payroll_employment_contract_snapshot',
        params: {'p_statement_id': statementId, 'p_revision': revision},
      );
      return result == null ? null : Map<String, dynamic>.from(result as Map);
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202') return null;
      rethrow;
    }
  }

  Future<List<PayrollStatementRecord>> loadMyStatements() async {
    final rows = await _client.rpc(
      'my_payroll_statement_rows_with_adjustments',
    );

    final statusById = <String, Map<String, dynamic>>{};
    try {
      final statusRows = await _client.rpc('my_payroll_review_statuses');
      if (statusRows is List) {
        for (final raw in statusRows) {
          if (raw is! Map) continue;
          final row = Map<String, dynamic>.from(raw);
          final id = row['statement_id']?.toString() ?? '';
          if (id.isNotEmpty) statusById[id] = row;
        }
      }
    } catch (_) {
      // Keep payroll statements available while review-status migration rolls out.
    }

    return [
      for (final raw in (rows as List<dynamic>))
        if (raw is Map)
          asOwnDraftStatement(
            payrollStatementFromRow(
              Map<String, dynamic>.from(raw),
              statusById[raw['id']?.toString() ?? ''],
            ),
          ),
    ];
  }
}

String savedPayrollCompanyName(
  Map<String, dynamic> row,
  Map<String, dynamic> detail,
) {
  final name = row['company_name']?.toString() ?? '';
  return name.trim().isNotEmpty
      ? name
      : detail['company_name']?.toString() ?? '';
}

PayrollStatementRecord payrollStatementFromRow(
  Map<String, dynamic> row,
  Map<String, dynamic>? review, {
  bool managementBankHidden = false,
}) {
  final detail = row['detail'] is Map
      ? Map<String, dynamic>.from(row['detail'] as Map)
      : const <String, dynamic>{};
  final workflowState =
      row['workflow_state']?.toString() ?? detail['workflow_state']?.toString();
  final currentReview = review ?? row;
  final draftReviewConfirmed = currentReview['review_confirmed'] == true;
  return PayrollStatementRecord(
    revision: strictPayrollRevision(row['revision'] ?? detail['revision']),
    workflowState: workflowState,
    id: row['id']?.toString() ?? '',
    companyName: savedPayrollCompanyName(row, detail),
    workerName: row['worker_name']?.toString() ?? '',
    periodStart:
        DateTime.tryParse(row['period_start']?.toString() ?? '') ??
        DateTime.now(),
    periodEnd:
        DateTime.tryParse(row['period_end']?.toString() ?? '') ??
        DateTime.now(),
    grossPay: (row['gross_pay'] as num?)?.toInt() ?? 0,
    deductions: (row['deductions'] as num?)?.toInt() ?? 0,
    netPay: (row['net_pay'] as num?)?.toInt() ?? 0,
    detail: managementBankHidden
        ? {...sanitizeOwnDraftBank(detail), 'bank_account': <String, dynamic>{}}
        : detail,
    managementBankHidden: managementBankHidden,
    issuedAt: DateTime.tryParse(row['issued_at']?.toString() ?? '')?.toLocal(),
    reviewedAt: DateTime.tryParse(
      row['reviewed_at']?.toString() ?? detail['reviewed_at']?.toString() ?? '',
    ),
    reviewConfirmed: workflowState == 'draft'
        ? draftReviewConfirmed
        : row['review_confirmed'] == true || detail['review_confirmed'] == true,
  );
}

/// Current month confirmation can describe drafts, never replace saved history.
PayrollStatementRecord payrollStatementWithDraftReview(
  PayrollStatementRecord original, {
  bool? confirmed,
  String draftCompanyName = '',
}) {
  if (!original.isDraft || confirmed == null) {
    return original;
  }
  return PayrollStatementRecord(
    id: original.id,
    companyName: original.companyName.isEmpty
        ? draftCompanyName
        : original.companyName,
    workerName: original.workerName,
    periodStart: original.periodStart,
    periodEnd: original.periodEnd,
    grossPay: original.grossPay,
    deductions: original.deductions,
    netPay: original.netPay,
    detail: original.detail,
    issuedAt: original.issuedAt,
    reviewConfirmed: confirmed,
    reviewedAt: original.reviewedAt,
    revision: original.revision,
    workflowState: original.workflowState,
    managementBankHidden: original.managementBankHidden,
    ownDraftBankPurpose: original.ownDraftBankPurpose,
    ownDraftBankAdmission: original.ownDraftBankAdmission,
  );
}

int? strictPayrollRevision(dynamic raw) => raw is int && raw > 0 ? raw : null;

/// Marks ONLY the authenticated self-reader path. Managers/frozen rows retain their original model.
PayrollStatementRecord asOwnDraftStatement(
  PayrollStatementRecord source, {
  OwnDraftBankAdmission? admission,
}) {
  if (!source.isDraft) return source;
  final detail = sanitizeOwnDraftBank(source.detail);
  if (admission != null && admission.permits(source.id, source.revision)) {
    detail['bank_account'] = admission.bankFor(source.id, source.revision);
  }
  return PayrollStatementRecord(
    id: source.id,
    companyName: source.companyName,
    workerName: source.workerName,
    periodStart: source.periodStart,
    periodEnd: source.periodEnd,
    grossPay: source.grossPay,
    deductions: source.deductions,
    netPay: source.netPay,
    detail: detail,
    issuedAt: source.issuedAt,
    reviewConfirmed: source.reviewConfirmed,
    reviewedAt: source.reviewedAt,
    revision: source.revision,
    workflowState: source.workflowState,
    ownDraftBankPurpose: true,
    ownDraftBankAdmission: admission,
  );
}

/// Explicit manager purpose, never an assertion that the employee has no bank.
PayrollStatementRecord asManagementBankHiddenStatement(
  PayrollStatementRecord source,
) => PayrollStatementRecord(
  id: source.id,
  companyName: source.companyName,
  workerName: source.workerName,
  periodStart: source.periodStart,
  periodEnd: source.periodEnd,
  grossPay: source.grossPay,
  deductions: source.deductions,
  netPay: source.netPay,
  detail: {
    ...sanitizeOwnDraftBank(source.detail),
    'bank_account': <String, dynamic>{},
  },
  issuedAt: source.issuedAt,
  reviewConfirmed: source.reviewConfirmed,
  reviewedAt: source.reviewedAt,
  revision: source.revision,
  workflowState: source.workflowState,
  managementBankHidden: true,
);

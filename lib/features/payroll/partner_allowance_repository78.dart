import 'package:supabase_flutter/supabase_flutter.dart';

import 'common_allowance_entry_access.dart';
import 'payroll_review_repository.dart';
import 'payroll_statement_repository.dart';

class PartnerAllowanceContext78 {
  const PartnerAllowanceContext78({
    required this.companyId,
    required this.tradeCompanyId,
    required this.configured,
    this.workerId,
    this.workerName,
    this.partnerCompanyId,
    this.canEdit = false,
    this.canRefresh = false,
    this.dailyYen,
  });
  final String companyId, tradeCompanyId;
  final bool configured, canEdit, canRefresh;
  final String? workerId, workerName, partnerCompanyId;
  final int? dailyYen;

  factory PartnerAllowanceContext78.fromReceipt(
    Object? raw, {
    required String actorId,
    required String companyId,
    required String tradeCompanyId,
  }) {
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['actor_id'] != actorId ||
        raw['company_id'] != companyId ||
        raw['trade_company_id'] != tradeCompanyId ||
        !const ['configured', 'not_configured'].contains(raw['status'])) {
      throw StateError('手当明細の会社と対象者を確認できません。');
    }
    if (raw['status'] == 'not_configured') {
      return PartnerAllowanceContext78(
        companyId: companyId,
        tradeCompanyId: tradeCompanyId,
        configured: false,
      );
    }
    bool uuid(Object? value) =>
        value is String &&
        RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(value);
    if (raw['can_view'] != true ||
        raw['can_edit'] is! bool ||
        raw['can_refresh'] is! bool ||
        !uuid(raw['worker_id']) ||
        !uuid(raw['partner_company_id']) ||
        raw['worker_name'] is! String ||
        raw['effective_daily_yen'] is! int ||
        (raw['effective_daily_yen'] as int) < 0) {
      throw StateError('手当明細の設定を確認できません。');
    }
    final policy = raw['policy'];
    if (policy is! Map ||
        policy['version'] != 1 ||
        policy['same_rate_all_categories'] != true ||
        policy['overtime_enabled'] != false ||
        policy['early_enabled'] != false ||
        policy['additional_allowances_enabled'] != false) {
      throw StateError('手当の適用条件を確認できません。');
    }
    return PartnerAllowanceContext78(
      companyId: companyId,
      tradeCompanyId: tradeCompanyId,
      configured: true,
      workerId: raw['worker_id'] as String,
      workerName: raw['worker_name'] as String,
      partnerCompanyId: raw['partner_company_id'] as String,
      canEdit: raw['can_edit'] as bool,
      dailyYen: raw['effective_daily_yen'] as int,
      canRefresh: raw['can_refresh'] as bool,
    );
  }
}

class PartnerAllowanceGeneration78 {
  const PartnerAllowanceGeneration78(this.ready, this.reasons);
  final bool ready;
  final List<String> reasons;
}

abstract class PartnerAllowanceDataSource78 {
  Future<PartnerAllowanceContext78> loadContext();
  Future<List<PayrollReviewItem>> loadStatements(
    PartnerAllowanceContext78 context,
    DateTime month,
  );
  Future<PartnerAllowanceGeneration78> generate(DateTime month);
}

class PartnerAllowanceRepository78 implements PartnerAllowanceDataSource78 {
  PartnerAllowanceRepository78(
    this.client, {
    required this.companyId,
    required this.tradeCompanyId,
    required this.entryAccess,
  }) : review = PayrollReviewRepository.forClient(client, companyId: companyId);
  final SupabaseClient client;
  final String companyId, tradeCompanyId;
  final CommonAllowanceEntryAccess entryAccess;
  final PayrollReviewRepository review;

  Session _session() {
    final value = client.auth.currentSession;
    if (value == null || value.isExpired) throw StateError('ログインし直してください。');
    return value;
  }

  void _unchanged(Session session) {
    if (client.auth.currentSession?.accessToken != session.accessToken ||
        client.auth.currentUser?.id != session.user.id) {
      throw StateError('ログイン状態が変わりました。画面を開き直してください。');
    }
  }

  @override
  Future<PartnerAllowanceContext78> loadContext() async {
    final session = _session();
    final raw = await client
        .rpc(
          'partner_allowance_context78',
          params: {
            'p_trade_company_id': tradeCompanyId,
            'p_access': entryAccess.access,
          },
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    _unchanged(session);
    return PartnerAllowanceContext78.fromReceipt(
      raw,
      actorId: session.user.id,
      companyId: companyId,
      tradeCompanyId: tradeCompanyId,
    );
  }

  @override
  Future<List<PayrollReviewItem>> loadStatements(
    PartnerAllowanceContext78 context,
    DateTime month,
  ) async {
    if (!context.configured ||
        context.companyId != companyId ||
        context.tradeCompanyId != tradeCompanyId) {
      throw StateError('手当明細の対象を選び直してください。');
    }
    final session = _session();
    final workspace = await review.loadWorkspace(month);
    _unchanged(session);
    return workspace.items
        .where(
          (item) =>
              item.workerId == context.workerId &&
              item.statement.isPartnerAllowance,
        )
        .toList(growable: false);
  }

  @override
  Future<PartnerAllowanceGeneration78> generate(DateTime month) async {
    final session = _session();
    final day =
        '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-01';
    final raw = await client
        .rpc(
          'partner_allowance_refresh78',
          params: {
            'p_trade_company_id': tradeCompanyId,
            'p_month': day,
            'p_confirmed': true,
            'p_access': entryAccess.access,
          },
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    _unchanged(session);
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['actor_id'] != session.user.id ||
        raw['company_id'] != companyId ||
        raw['trade_company_id'] != tradeCompanyId ||
        raw['month'] != day ||
        raw['ready'] is! bool ||
        raw['reasons'] is! List) {
      throw StateError('保存結果を確認できません。再生成せず、再読み込みしてください。');
    }
    PartnerAllowanceContext78.fromReceipt(
      raw,
      actorId: session.user.id,
      companyId: companyId,
      tradeCompanyId: tradeCompanyId,
    );
    if ((raw['reasons'] as List).any((v) => v is! String)) {
      throw StateError('計算結果を確認できません。再読み込みしてください。');
    }
    return PartnerAllowanceGeneration78(
      raw['ready'] as bool,
      List<String>.from(raw['reasons'] as List),
    );
  }

  Future<PayrollStatementRecord> readForOutput(
    PayrollStatementRecord original,
  ) async {
    final context = await loadContext();
    final matches = (await loadStatements(
      context,
      original.periodStart,
    )).where((v) => v.statement.id == original.id).toList();
    if (matches.length != 1) throw StateError('この手当明細を閲覧できません。');
    return matches.single.statement;
  }
}

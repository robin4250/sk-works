import '../../branding/company_logo_text113.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/language_controller.dart';
import '../auth/secondary_protected_page.dart';
import 'common_allowance_entry_access.dart';
import 'contract_settlement_page.dart';
import 'company_common_allowance_entry_page.dart';
import 'individual_payroll_settings_page.dart';
import 'partner_allowance_repository78.dart';
import 'payroll_review_repository.dart';
import 'payroll_statement_source_repository.dart';
import 'payroll_statements_page.dart';

const partnerAllowanceConditions78 =
    'この手当明細は出勤日数×日額で計算します。日勤・夜勤・休日は同じ日額で、残業・早出・追加手当は含めません。保険料・税は対象月の設定を使います。10月・11月の日額は4,500円を保持し、12月以降は保存した日額を使います。';

Widget partnerAllowanceEntry78({
  required SupabaseClient client,
  required String companyId,
  required String tradeCompanyId,
  required String companyName,
}) {
  final entry = CommonAllowanceEntryAccess(client, companyId);
  final repository = PartnerAllowanceRepository78(
    client,
    companyId: companyId,
    tradeCompanyId: tradeCompanyId,
    entryAccess: entry,
  );
  return SecondaryProtectedPage(
    title: '手当明細',
    entryAccess: () => entry,
    child: PartnerAllowancePage78(
      companyName: companyName,
      repository: repository,
      onOpenSettings: (context, target, insurance) =>
          Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => IndividualPayrollSettingsPage(
                workerId: target.workerId,
                companyId: target.companyId,
                commonOverrideAccess: entry,
                openDeductions: insurance,
                dailyAllowanceMode: true,
                scopeDescription: partnerAllowanceConditions78,
              ),
            ),
          ),
      onOpenSettlement: (context, target, month) =>
          Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => ContractSettlementPage(
                companyName: companyName,
                initialMonth: month,
                repository: ContractSettlementRepository(
                  client,
                  entry,
                  companyId,
                  target.partnerCompanyId!,
                  target.workerId!,
                ),
              ),
            ),
          ),
      onOpenCommon: (context, target) => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => SecondaryProtectedPage(
            title: '共通手当設定',
            child: CompanyCommonAllowanceEntryPage(companyId: target.companyId),
          ),
        ),
      ),
      onOpenStatement: (context, item) {
        final confirmation = repository.review.scopedConfirmationRepository();
        return Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => PayrollStatementPreviewPage(
              statement: item.statement,
              includeEmploymentContract: false,
              allowFinalization: false,
              allowMonthConfirmation: false,
              confirmationRepository: confirmation,
              sourceRepository: PayrollStatementSourceRepository(
                readManagement: (month) async {
                  final target = await repository.loadContext();
                  return (await repository.loadStatements(
                    target,
                    month,
                  )).map((v) => v.statement).toList();
                },
                readSelf: () async => [],
                readConfirmation: confirmation.loadStatus,
              ),
              refreshForOutput: repository.readForOutput,
            ),
          ),
        );
      },
      initialAuthToken: client.auth.currentSession?.accessToken,
      authChanges: client.auth.onAuthStateChange.map(
        (e) => e.session?.accessToken,
      ),
    ),
  );
}

class PartnerAllowancePage78 extends StatefulWidget {
  const PartnerAllowancePage78({
    super.key,
    required this.companyName,
    required this.repository,
    this.initialMonth,
    this.onOpenSettings,
    this.onOpenCommon,
    this.onOpenSettlement,
    this.onOpenStatement,
    this.authChanges,
    this.initialAuthToken,
  });
  final String companyName;
  final PartnerAllowanceDataSource78 repository;
  final DateTime? initialMonth;
  final Future<void> Function(BuildContext, PartnerAllowanceContext78, bool)?
  onOpenSettings;
  final Future<void> Function(BuildContext, PartnerAllowanceContext78)?
  onOpenCommon;
  final Future<void> Function(BuildContext, PayrollReviewItem)? onOpenStatement;
  final Future<void> Function(
    BuildContext,
    PartnerAllowanceContext78,
    DateTime,
  )?
  onOpenSettlement;
  final Stream<String?>? authChanges;
  final String? initialAuthToken;
  @override
  State<PartnerAllowancePage78> createState() => _PartnerAllowancePage78State();
}

class _PartnerAllowancePage78State extends State<PartnerAllowancePage78> {
  late DateTime _month;
  PartnerAllowanceContext78? _target;
  List<PayrollReviewItem> _items = [];
  bool _loading = true, _saving = false, _uncertain = false;
  String? _error, _notice;
  int _generation = 0;
  StreamSubscription<String?>? _auth;
  String? _lastToken;
  bool _receivedToken = false;
  String tr(String s) => SkoLanguageController.tr(s);

  @override
  void initState() {
    super.initState();
    final now = widget.initialMonth ?? DateTime.now();
    _month = DateTime(now.year, now.month);
    _lastToken = widget.initialAuthToken;
    _receivedToken = widget.initialAuthToken != null;
    _auth = widget.authChanges?.listen((token) {
      if (_receivedToken && token != _lastToken) {
        _generation++;
        if (mounted) {
          setState(() {
            _target = null;
            _items = [];
            _loading = false;
            _error = tr('ログイン状態が変わりました。画面を開き直してください。');
          });
        }
      }
      _receivedToken = true;
      _lastToken = token;
    });
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _auth?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final month = _month;
    setState(() {
      _loading = true;
      _error = null;
      _notice = null;
      _target = null;
      _items = [];
    });
    try {
      final target = await widget.repository.loadContext();
      final items = target.configured
          ? await widget.repository.loadStatements(target, month)
          : <PayrollReviewItem>[];
      if (!mounted || generation != _generation) return;
      setState(() {
        _target = target;
        _items = items;
        _loading = false;
        _uncertain = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _error = tr('手当明細を確認できません。権限と接続状態を確認して再読み込みしてください。');
        });
      }
    }
  }

  Future<void> _move(int offset) async {
    if (_saving) return;
    setState(() => _month = DateTime(_month.year, _month.month + offset));
    await _load();
  }

  Future<void> _generate() async {
    if (_saving ||
        _uncertain ||
        _target?.canRefresh != true ||
        _month.isBefore(DateTime(2026, 12))) {
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: CompanyLogoText113(tr('手当明細の下書きを生成')),
        content: CompanyLogoText113(
          tr('選択月の保存済み出勤と設定から再計算します。支払証明書の下書きも合わせて更新します。承認済み明細は保持します。'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: CompanyLogoText113(tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: CompanyLogoText113(tr('下書きを生成')),
          ),
        ],
      ),
    );
    if (!mounted || yes != true) return;
    final generation = _generation;
    setState(() => _saving = true);
    try {
      final result = await widget.repository.generate(_month);
      if (!mounted || generation != _generation) return;
      await _load();
      if (mounted && _target != null) {
        setState(
          () => _notice = result.ready
              ? tr('下書きの生成結果を保存しました。内容を確認してください。')
              : '${tr('未確認の計算条件があります。')} ${result.reasons.map(_reason).join(' / ')}',
        );
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _uncertain = true;
          _error = tr('生成結果を確認できません。続けて生成せず、再読み込みで保存状態を確認してください。');
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _reason(String code) => tr(switch (code) {
    'source_not_ready' => '共有出勤の署名・確定・利用許可を確認してください。',
    'salary_original_preserved' => '確定・承認中の手当明細を保持しているため再生成できません。',
    'certificate_original_preserved' => '確定済みの支払明細を保持しています。',
    'special_salary_source_unverified' => '手当計算と出勤根拠の照合が必要です。',
    'settlement_source_unverified' => '社会保険・会費と支払計算の照合が必要です。',
    _ => '計算条件を確認して再読み込みしてください。',
  });

  String _statementStatus(PayrollReviewItem item) {
    final statement = item.statement;
    final tax = statement.detail['tax_calculation'];
    if (statement.detail['calculation_blocked'] == true ||
        (tax is Map && tax['blocked'] == true)) {
      return tr('計算条件の確認が必要');
    }
    return tr(switch (statement.workflowState) {
      'finalized' => '確定済み',
      'draft' => '下書き',
      _ => '確認中',
    });
  }

  Future<void> _settings(bool insurance) async {
    final target = _target;
    if (target == null || _saving) return;
    await widget.onOpenSettings?.call(context, target, insurance);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final target = _target;
    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(tr('手当明細')),
        actions: [
          IconButton(
            tooltip: tr('再読み込み'),
            onPressed: _loading || _saving ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CompanyLogoText113(
                widget.companyName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (_loading) const LinearProgressIndicator(),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: CompanyLogoText113(_notice!),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: CompanyLogoText113(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (target != null && !target.configured)
                CompanyLogoText113(tr('この会社には手当明細の設定がありません。対象者との紐付けを確認してください。')),
              if (target?.configured == true) ...[
                CompanyLogoText113(target!.workerName!),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CompanyLogoText113(tr(partnerAllowanceConditions78)),
                        const SizedBox(height: 8),
                        CompanyLogoText113('${tr('12月以降の日額')}：${target.dailyYen}円'),
                      ],
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: CompanyLogoText113(tr('個別給料設定')),
                  subtitle: CompanyLogoText113(tr('自社から支給する手当の日額・対象者別の設定')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _saving ? null : () => _settings(false),
                ),
                ListTile(
                  leading: const Icon(Icons.health_and_safety_outlined),
                  title: CompanyLogoText113(tr('保険料設定')),
                  subtitle: CompanyLogoText113(tr('対象者の加入条件・標準報酬月額・適用月')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _saving ? null : () => _settings(true),
                ),
                if (widget.onOpenSettlement != null)
                  Card(
                    child: ListTile(
                      title: const CompanyLogoText113('契約に基づく精算項目'),
                      subtitle: CompanyLogoText113(tr('月次業務支援費精算：安全衛生管理及び業務支援に関する費用負担')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _saving
                          ? null
                          : () => widget.onOpenSettlement!(
                              context,
                              target,
                              _month,
                            ),
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.tune),
                  title: CompanyLogoText113(tr('共通手当設定')),
                  subtitle: CompanyLogoText113(tr('発行元会社全体の共通設定です。この協力会社専用の設定ではありません。')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _saving
                      ? null
                      : () async {
                          await widget.onOpenCommon?.call(context, target);
                          if (mounted) await _load();
                        },
                ),
                const Divider(height: 32),
                Row(
                  children: [
                    IconButton(
                      tooltip: tr('前月'),
                      onPressed: _saving ? null : () => _move(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: CompanyLogoText113(
                        '${_month.year}年${_month.month}月',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      tooltip: tr('翌月'),
                      onPressed: _saving ? null : () => _move(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                if (_month.isBefore(DateTime(2026, 12)))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: CompanyLogoText113(
                      tr('10月・11月は保存済みの手当明細を表示します。再計算は設定の「協力会社の特例登録」から行います。'),
                    ),
                  ),
                if (target.canRefresh && !_month.isBefore(DateTime(2026, 12)))
                  FilledButton.icon(
                    onPressed: _saving || _uncertain ? null : _generate,
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: CompanyLogoText113(tr(_saving ? '生成中…' : '手当明細の下書きを生成')),
                  ),
                if (_items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: CompanyLogoText113(tr('この月の手当明細はまだありません。出勤と設定を確認して下書きを生成してください。')),
                  ),
                for (final item in _items)
                  Card(
                    child: ListTile(
                      title: CompanyLogoText113('${item.statement.monthLabel} ${tr('手当明細')}'),
                      subtitle: CompanyLogoText113(
                        '${item.statement.workerName}\n${tr('差引支給額')} ${item.statement.netPay}円 / ${_statementStatus(item)}',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _saving
                          ? null
                          : () async {
                              await widget.onOpenStatement?.call(context, item);
                              if (mounted) await _load();
                            },
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

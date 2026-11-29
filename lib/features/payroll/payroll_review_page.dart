import 'dart:async';

import 'payroll_condition_warning.dart';

import 'package:flutter/material.dart';

import '../notifications/notification_bell.dart';
import '../../international/language_controller.dart';
import 'payroll_review_repository.dart';
import 'payroll_statements_page.dart';
import 'payroll_statement_repository.dart';
import 'payroll_statement_source_repository.dart';

class PayrollReviewPage extends StatefulWidget {
  const PayrollReviewPage({
    super.key,
    this.initialMonth,
    this.onOpenSettings,
    this.onOpenTaxRates,
    this.onOpenCommonAllowances,
    this.onOpenBasisEarnings,
    this.repository,
    this.companyId,
  });

  final FutureOr<void> Function()? onOpenSettings;
  final FutureOr<void> Function()? onOpenTaxRates;
  final FutureOr<void> Function()? onOpenCommonAllowances;
  final FutureOr<void> Function()? onOpenBasisEarnings;
  @visibleForTesting
  final PayrollReviewRepository? repository;
  final String? companyId;

  final DateTime? initialMonth;

  @override
  State<PayrollReviewPage> createState() => _PayrollReviewPageState();
}

class _PayrollReviewPageState extends State<PayrollReviewPage> {
  static const _draftRecalculationEnabled = bool.fromEnvironment(
    'SKO_PAYROLL_DRAFT_RECALCULATION',
  );
  late final PayrollReviewRepository? _repository;
  PayrollReviewWorkspace? _workspace;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _loading = true;
  bool _saving = false;
  String? _error;
  int _loadGeneration = 0;
  bool _openingSettings = false;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ??
        PayrollReviewRepository.maybeCreate(companyId: widget.companyId);
    final initial = widget.initialMonth;
    if (initial != null) {
      _month = DateTime(initial.year, initial.month);
    }
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = SkoLanguageController.isEnglish
            ? 'Payroll review is unavailable.'
            : '給料一覧を利用できません。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final workspace = await repository.loadWorkspace(_month);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _workspace = workspace;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _error = error is StateError
            ? error.message.toString()
            : (SkoLanguageController.isEnglish
                  ? 'The payroll list could not be loaded. Reload to try again.'
                  : '給料一覧を読み込めませんでした。再読み込みしてください。');
        _workspace = null;
      });
    }
  }

  Future<PayrollStatementRecord> _readForOutput(
    PayrollStatementRecord original,
  ) async {
    final repository = _repository;
    if (repository == null) throw StateError('給料一覧を再読み込みしてください。');
    final fresh = await repository.loadWorkspace(original.periodStart);
    final matches = fresh.items
        .where((item) => item.statement.id == original.id)
        .toList();
    if (matches.length != 1) throw StateError('この給与明細を閲覧できません。');
    return matches.single.statement;
  }

  Future<void> _previewItem(
    PayrollReviewItem item,
    PayrollReviewWorkspace workspace,
  ) async {
    final repository = _repository;
    if (repository == null) return;
    final scoped = repository.companyId != null;
    final confirmation = scoped
        ? repository.scopedConfirmationRepository()
        : null;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PayrollStatementPreviewPage(
          statement: item.statement,
          allowFinalization: !scoped || workspace.isAdmin,
          includeEmploymentContract: !scoped || workspace.isAdmin,
          confirmationRepository: confirmation,
          sourceRepository: scoped
              ? PayrollStatementSourceRepository(
                  readManagement: (month) async =>
                      (await repository.loadWorkspace(
                        month,
                      )).items.map((item) => item.statement).toList(),
                  readSelf: () async => const <PayrollStatementRecord>[],
                  readConfirmation: confirmation!.loadStatus,
                )
              : null,
          refreshForOutput: scoped ? _readForOutput : null,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openSettings(FutureOr<void> Function() open) async {
    if (_openingSettings) return;
    _openingSettings = true;
    try {
      await open();
      if (mounted) await _load();
    } finally {
      _openingSettings = false;
    }
  }

  Future<void> _setReviewCheck(PayrollReviewItem item, bool checked) async {
    final repository = _repository;
    if (repository == null) return;
    await repository.setReviewCheck(
      statementId: item.statement.id,
      revision: item.revision,
      checked: checked,
    );
    await _load();
  }

  Future<void> _recalculateDraft(PayrollReviewItem item) async {
    final repository = _repository;
    if (repository == null || _saving || _loading) return;
    final generation = _loadGeneration;
    setState(() => _saving = true);
    var sent = false;
    try {
      final preview = await repository.previewDraftRecalculation(item);
      if (!mounted || generation != _loadGeneration) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(SkoLanguageController.tr("給与下書きを再計算")),
          content: Text(
            SkoLanguageController.trParams(
              "{value0}　{value1}\n現在の総支給 {value2}\n現在の控除 {value3}\n現在の差引支給 {value4}\n\n保存済みの勤怠と対象月の料率で、この下書きだけを更新します。金額や版が変わった場合は内容を再確認してください。",
              {
                "value0": item.statement.workerName,
                "value1": item.statement.monthLabel,
                "value2": _yen(preview.grossPay),
                "value3": _yen(preview.deductions),
                "value4": _yen(preview.netPay),
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(SkoLanguageController.tr("キャンセル")),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(SkoLanguageController.tr("再計算")),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted || generation != _loadGeneration) {
        return;
      }
      sent = true;
      final result = await repository.recalculateDraft(preview);
      if (!mounted) return;
      await _load();
      if (!mounted || _error != null) return;
      final saved =
          _workspace?.items.any(
            (entry) =>
                entry.statement.id == item.statement.id &&
                entry.workerId == item.workerId &&
                entry.statement.periodStart == item.statement.periodStart &&
                (entry.statement.revision ?? 0) >= result.revision,
          ) ??
          false;
      if (!saved) {
        throw StateError('再計算後の明細の版を確認できません。');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.changed
                ? SkoLanguageController.tr("下書きを再計算しました。新しい内容を確認してください。")
                : SkoLanguageController.tr("下書きに変更はありませんでした。"),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      if (sent) await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sent
                ? SkoLanguageController.tr("再計算結果を確認できませんでした。保存済みの明細を確認してください。")
                : SkoLanguageController.tr("給与下書きの事前確認ができませんでした。"),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirm() async {
    final repository = _repository;
    final workspace = _workspace;
    if (repository == null || workspace == null || !workspace.canConfirm) {
      return;
    }
    if (workspace.items.isEmpty) return;
    if (workspace.items.any((item) => !item.reviewChecked)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.isEnglish
                ? 'Review every employee payslip before confirming.'
                : SkoLanguageController.tr("全従業員の給与明細を確認してから登録してください"),
          ),
        ),
      );
      return;
    }
    final warnings = [
      for (final item in workspace.items)
        for (final warning in payrollConditionWarnings(item.statement.detail))
          '${item.statement.workerName}：$warning',
    ];
    if (!await confirmPayrollConditions(context, warnings) || !mounted) return;
    setState(() => _saving = true);
    try {
      await repository.confirmMonth(_month);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.isEnglish
                ? "Your confirmation is saved. The process completes after all reviewers confirm."
                : SkoLanguageController.tr("自分の確認を登録しました。全確認者の確認後に完了します"),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${SkoLanguageController.isEnglish ? 'Could not confirm' : '確認を登録できませんでした'}: ${error is StateError ? SkoLanguageController.tr(error.message.toString()) : (SkoLanguageController.isEnglish ? 'Reload to verify the saved status.' : '再読み込みして保存状態を確認してください。')}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setHiddenFromSubAdmin(
    PayrollReviewWorkerVisibility worker,
    bool hidden,
  ) async {
    final repository = _repository;
    final workspace = _workspace;
    if (repository == null ||
        workspace == null ||
        !workspace.isAdmin ||
        !const {'owner', 'admin'}.contains(workspace.role)) {
      return;
    }
    await repository.setManagerVisibility(
      workerId: worker.workerId,
      visible: !hidden,
    );
    await _load();
  }

  Future<void> _moveMonth(int offset) async {
    if (_saving) return;
    setState(() => _month = DateTime(_month.year, _month.month + offset));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final workspace = _workspace;
    final items = workspace?.items ?? const <PayrollReviewItem>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          SkoLanguageController.isEnglish
              ? 'Payroll Review'
              : SkoLanguageController.tr("給料一覧"),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [SkoNotificationBell(companyId: widget.companyId)],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.onOpenSettings != null ||
                widget.onOpenTaxRates != null ||
                widget.onOpenCommonAllowances != null ||
                widget.onOpenBasisEarnings != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (widget.onOpenBasisEarnings != null) {
                      final columns = constraints.maxWidth < 720 ? 2 : 4;
                      final width =
                          (constraints.maxWidth - 10 * (columns - 1)) / columns;
                      final entries =
                          <(String, String, FutureOr<void> Function()?)>[
                            (
                              'payroll-tax-rates-entry',
                              SkoLanguageController.tr('税率設定'),
                              widget.onOpenTaxRates,
                            ),
                            (
                              'payroll-common-allowances-entry',
                              SkoLanguageController.tr('社内共通手当'),
                              widget.onOpenCommonAllowances,
                            ),
                            (
                              'payroll-basis-earnings-entry',
                              SkoLanguageController.isEnglish
                                  ? 'Included in basic pay'
                                  : '基本給に含める支給',
                              widget.onOpenBasisEarnings,
                            ),
                            (
                              'payroll-individual-settings-entry',
                              SkoLanguageController.tr('個別給料設定'),
                              widget.onOpenSettings,
                            ),
                          ];
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final (key, label, open) in entries)
                            SizedBox(
                              width: width,
                              child: OutlinedButton(
                                key: ValueKey(key),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: open == null
                                    ? null
                                    : () => _openSettings(open),
                                child: Text(label, textAlign: TextAlign.center),
                              ),
                            ),
                        ],
                      );
                    }
                    final buttonWidth = (constraints.maxWidth - 20) / 3;
                    final taxSize = (buttonWidth - 38) / 4;
                    final textSize = (buttonWidth - 12) / 6;
                    final fittingSize = taxSize < textSize ? taxSize : textSize;
                    final fontSize =
                        (fittingSize /
                                MediaQuery.textScalerOf(context).scale(1))
                            .clamp(1.0, 14.0);
                    final buttonStyle = OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: TextStyle(fontSize: fontSize),
                    );
                    return Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              key: const ValueKey('payroll-tax-rates-entry'),
                              style: buttonStyle,
                              onPressed: widget.onOpenTaxRates == null
                                  ? null
                                  : () => _openSettings(widget.onOpenTaxRates!),
                              icon: const Icon(
                                Icons.percent_outlined,
                                size: 18,
                              ),
                              label: Text(
                                SkoLanguageController.tr('税率設定'),
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              key: const ValueKey(
                                'payroll-common-allowances-entry',
                              ),
                              style: buttonStyle,
                              onPressed: widget.onOpenCommonAllowances == null
                                  ? null
                                  : () => _openSettings(
                                      widget.onOpenCommonAllowances!,
                                    ),
                              child: Text(
                                SkoLanguageController.tr('社内共通手当'),
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              key: const ValueKey(
                                'payroll-individual-settings-entry',
                              ),
                              style: buttonStyle,
                              onPressed: widget.onOpenSettings == null
                                  ? null
                                  : () => _openSettings(widget.onOpenSettings!),
                              child: Text(
                                SkoLanguageController.tr('個別給料設定'),
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          SkoLanguageController.tr(_error!),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : workspace == null
                  ? const SizedBox.shrink()
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                        children: [
                          PayrollConditionWarning(
                            warnings: [
                              for (final item in items)
                                for (final warning in payrollConditionWarnings(
                                  item.statement.detail,
                                ))
                                  '${item.statement.workerName}：$warning',
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => _moveMonth(-1),
                                icon: const Icon(Icons.chevron_left),
                              ),
                              Expanded(
                                child: Text(
                                  SkoLanguageController.isEnglish
                                      ? '${_month.month}/${_month.year}'
                                      : SkoLanguageController.trParams(
                                          "{value0}年{value1}月",
                                          {
                                            "value0": _month.year,
                                            "value1": _month.month,
                                          },
                                        ),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () => _moveMonth(1),
                                icon: const Icon(Icons.chevron_right),
                              ),
                            ],
                          ),
                          if (workspace.isAdmin &&
                              const {
                                'owner',
                                'admin',
                              }.contains(workspace.role)) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                workspace.canCompareRoster
                                    ? (SkoLanguageController.isEnglish
                                          ? 'Active employees: ${workspace.workers.length} / Monthly payslips: ${items.length}'
                                          : '在籍社員 ${workspace.workers.length}名 ／ 当月明細 ${items.length}件')
                                    : (SkoLanguageController.isEnglish
                                          ? 'Employee and payslip counts could not be verified.'
                                          : '在籍社員・当月明細の人数を確認できません'),
                                key: const ValueKey('payroll-roster-counts'),
                              ),
                            ),
                            if (workspace.canCompareRoster)
                              Text(
                                SkoLanguageController.isEnglish
                                    ? 'Active employees with payslips: ${workspace.workers.where((worker) => items.any((item) => item.workerId == worker.workerId)).length} / Without payslips: ${workspace.workers.where((worker) => !items.any((item) => item.workerId == worker.workerId)).length}. Monthly payslips may also include employees outside the current active roster.'
                                    : SkoLanguageController.trParams(
                                        "在籍社員の明細あり {value0}名 ／ 明細なし {value1}名。当月明細には現在の在籍社員以外の明細も含む場合があります。",
                                        {
                                          "value0": workspace.workers
                                              .where(
                                                (worker) => items.any(
                                                  (item) =>
                                                      item.workerId ==
                                                      worker.workerId,
                                                ),
                                              )
                                              .length,
                                          "value1": workspace.workers
                                              .where(
                                                (worker) => !items.any(
                                                  (item) =>
                                                      item.workerId ==
                                                      worker.workerId,
                                                ),
                                              )
                                              .length,
                                        },
                                      ),
                                key: const ValueKey('payroll-roster-coverage'),
                              ),
                            if (workspace.canCompareRoster &&
                                workspace.workers.any(
                                  (worker) => !items.any(
                                    (item) => item.workerId == worker.workerId,
                                  ),
                                ))
                              Card(
                                child: ExpansionTile(
                                  key: const ValueKey(
                                    'payroll-roster-without-statements',
                                  ),
                                  title: Text(
                                    SkoLanguageController.isEnglish
                                        ? 'Active employees without a payslip this month'
                                        : SkoLanguageController.tr(
                                            "この月の明細がない在籍社員",
                                          ),
                                  ),
                                  subtitle: Text(
                                    SkoLanguageController.isEnglish
                                        ? 'Payroll settings and monthly payslips are separate lists. Check the target month, payroll settings and attendance.'
                                        : SkoLanguageController.tr(
                                            "個別給与設定と当月の明細は対象が異なります。対象月・給与設定・勤務実績を確認してください。",
                                          ),
                                  ),
                                  children: [
                                    for (final worker in workspace.workers)
                                      if (!items.any(
                                        (item) =>
                                            item.workerId == worker.workerId,
                                      ))
                                        ListTile(
                                          title: Text(worker.workerName),
                                          subtitle: Text(
                                            SkoLanguageController.isEnglish
                                                ? 'No payslip for this month'
                                                : SkoLanguageController.tr(
                                                    "この月の給与明細がありません",
                                                  ),
                                          ),
                                        ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 8),
                            Card(
                              child: ExpansionTile(
                                title: Text(
                                  SkoLanguageController.isEnglish
                                      ? "Employees hidden from Sub-administrators"
                                      : SkoLanguageController.tr(
                                          "サブ管理者に見せない従業員",
                                        ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                subtitle: Text(
                                  SkoLanguageController.isEnglish
                                      ? "Check only employees to hide from Sub-administrators."
                                      : SkoLanguageController.tr(
                                          "非表示にする従業員だけチェックしてください",
                                        ),
                                ),
                                children: [
                                  for (final worker in workspace.workers)
                                    CheckboxListTile(
                                      value: !worker.visibleToManager,
                                      title: Text(worker.workerName),
                                      onChanged: (value) =>
                                          _setHiddenFromSubAdmin(
                                            worker,
                                            value ?? false,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (items.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(32),
                              child: Text(
                                SkoLanguageController.isEnglish
                                    ? 'No payslips have been issued for this month yet.'
                                    : SkoLanguageController.tr(
                                        "この月の給与明細はまだありません",
                                      ),
                                textAlign: TextAlign.center,
                              ),
                            )
                          else
                            for (final item in items)
                              Card(
                                child: ListTile(
                                  onTap: () => _previewItem(item, workspace),
                                  leading: workspace.canConfirm
                                      ? Checkbox(
                                          value: item.reviewChecked,
                                          onChanged: (value) => _setReviewCheck(
                                            item,
                                            value ?? false,
                                          ),
                                        )
                                      : null,
                                  title: Text(
                                    item.statement.workerName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  subtitle: Text(
                                    item.reviewConfirmed
                                        ? (SkoLanguageController.isEnglish
                                              ? 'Confirmed'
                                              : '確認済み')
                                        : (SkoLanguageController.isEnglish
                                              ? 'Unconfirmed'
                                              : '未確認'),
                                    style: TextStyle(
                                      color: item.reviewConfirmed
                                          ? Colors.green
                                          : Theme.of(context).colorScheme.error,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _yen(item.statement.netPay),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      if (_draftRecalculationEnabled &&
                                          workspace.isAdmin &&
                                          const {
                                            'owner',
                                            'admin',
                                          }.contains(workspace.role) &&
                                          item.statement.isDraft &&
                                          item.statement.revision != null &&
                                          item.workerId.isNotEmpty)
                                        IconButton(
                                          tooltip: SkoLanguageController.tr(
                                            "この給与下書きを再計算",
                                          ),
                                          onPressed: _saving
                                              ? null
                                              : () => _recalculateDraft(item),
                                          icon: const Icon(
                                            Icons.calculate_outlined,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                          if (workspace.canConfirm && items.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _saving ? null : _confirm,
                              icon: const Icon(Icons.verified_outlined),
                              label: Text(
                                _saving
                                    ? (SkoLanguageController.isEnglish
                                          ? 'Confirming…'
                                          : '登録中…')
                                    : (SkoLanguageController.isEnglish
                                          ? 'Confirm after reviewing all'
                                          : '確認を登録'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _yen(int value) {
    final digits = value.abs().toString();
    final groups = <String>[];
    for (var end = digits.length; end > 0; end -= 3) {
      final start = (end - 3).clamp(0, digits.length);
      groups.insert(0, digits.substring(start, end));
    }
    return '${value < 0 ? '-' : ''}¥${groups.join(',')}';
  }
}

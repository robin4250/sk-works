import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';
import 'expense_claim.dart';
import 'expense_settlement_choice.dart';

class ExpenseReviewDecision {
  const ExpenseReviewDecision(
    this.approve,
    this.destination,
    this.settlement,
    this.memo,
  );
  final bool approve;
  final ExpenseAllocation? destination;
  final ExpenseSettlementChoice? settlement;
  final String memo;
}

String expenseBurdenLabel(ExpenseCategory category) => switch (category) {
  ExpenseCategory.ownCompany => '自社',
  ExpenseCategory.subcontractor => '下請け会社',
  ExpenseCategory.customer => '取引会社',
  ExpenseCategory.other => 'その他（承認のみ）',
  ExpenseCategory.unallocated => '未振り分け',
};

class ExpenseReviewFlowDialog extends StatefulWidget {
  const ExpenseReviewFlowDialog({
    super.key,
    required this.claim,
    required this.destinations,
  });
  final ExpenseClaim claim;
  final List<ExpenseAllocation> destinations;
  @override
  State<ExpenseReviewFlowDialog> createState() =>
      _ExpenseReviewFlowDialogState();
}

class _ExpenseReviewFlowDialogState extends State<ExpenseReviewFlowDialog> {
  int _step = 0;
  bool _approve = true;
  ExpenseCategory? _category;
  ExpenseAllocation? _destination;
  ExpenseSettlementMethod? _method;
  final _memo = TextEditingController();
  @override
  void dispose() {
    _memo.dispose();
    super.dispose();
  }

  bool get _external =>
      _category == ExpenseCategory.subcontractor ||
      _category == ExpenseCategory.customer;

  Future<void> _chooseCategory(ExpenseCategory category) async {
    setState(() {
      _category = category;
      _destination =
          category == ExpenseCategory.ownCompany ||
              category == ExpenseCategory.other
          ? ExpenseAllocation(category)
          : null;
      _method = null;
    });
    if (!_external) return;
    final companies = widget.destinations
        .where(
          (company) =>
              company.category == category &&
              company.counterpartyId?.trim().isNotEmpty == true,
        )
        .toList();
    final selected = await showDialog<ExpenseAllocation>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(
          SkoLanguageController.trParams("{value0}を選択", {
            "value0": SkoLanguageController.tr(expenseBurdenLabel(category)),
          }),
        ),
        children: [
          if (companies.isEmpty)
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                SkoLanguageController.tr("選べる会社がありません。連携会社登録で会社と区分を確認してください。"),
              ),
            ),
          for (final company in companies)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, company),
              child: Text(
                company.counterpartyName ?? SkoLanguageController.tr("登録会社"),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => _destination = selected);
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final month = ExpenseSettlementChoice.applicationMonth(
      widget.claim.submittedAt,
    );
    final ready = switch (_step) {
      1 => _destination != null,
      2 => _method != null,
      _ => true,
    };
    final colors = Theme.of(context).colorScheme;
    IconData choiceIcon(String label) {
      if (label.startsWith('承認')) return Icons.check_circle_outline;
      if (label.startsWith('却下')) return Icons.cancel_outlined;
      if (label.startsWith('自社') || label.startsWith('取引')) {
        return Icons.business;
      }
      if (label.startsWith('下請け')) return Icons.groups_outlined;
      if (label.startsWith('支払済み')) return Icons.credit_card;
      if (label.startsWith('現金')) return Icons.payments_outlined;
      if (label.startsWith('給与')) return Icons.currency_yen;
      if (label.startsWith('立替')) return Icons.receipt_long_outlined;
      return Icons.more_horiz;
    }

    Widget choose(String label, bool selected, VoidCallback onTap) {
      final decisionColor = label.startsWith('承認')
          ? Colors.green.shade700
          : label.startsWith('却下')
          ? Colors.red.shade700
          : null;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Semantics(
          selected: selected,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              backgroundColor: selected
                  ? decisionColor ?? colors.primaryContainer
                  : colors.surface,
              foregroundColor: selected && decisionColor != null
                  ? Colors.white
                  : selected
                  ? colors.onPrimaryContainer
                  : colors.onSurface,
              side: BorderSide(
                color: selected
                    ? decisionColor ?? colors.primary
                    : colors.outlineVariant,
                width: selected ? 2 : 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: onTap,
            child: Row(
              children: [
                Icon(choiceIcon(label)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    SkoLanguageController.tr(label),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return TaskPage(
      title: Text(
        [
          SkoLanguageController.tr("① 承認・却下"),
          SkoLanguageController.tr("② 費用の負担先"),
          SkoLanguageController.tr("③ 精算方法"),
          SkoLanguageController.tr("④ メモ"),
          SkoLanguageController.tr("⑤ 最終確認"),
        ][_step],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              SkoLanguageController.trParams("{value0}　{value1}円", {
                "value0": widget.claim.applicantName,
                "value1": widget.claim.amountYen,
              }),
            ),
            Text(widget.claim.description),
            const SizedBox(height: 12),
            if (_step == 0) ...[
              choose(
                '承認する（振り分けへ進む）',
                _approve,
                () => setState(() => _approve = true),
              ),
              choose(
                '却下する（メモへ進む）',
                !_approve,
                () => setState(() => _approve = false),
              ),
            ],
            if (_step == 1) ...[
              for (final category in [
                ExpenseCategory.ownCompany,
                ExpenseCategory.subcontractor,
                ExpenseCategory.customer,
                ExpenseCategory.other,
              ])
                choose(
                  expenseBurdenLabel(category),
                  _category == category,
                  () => _chooseCategory(category),
                ),
              if (_external)
                Text(
                  _destination?.counterpartyName ??
                      SkoLanguageController.tr("会社を選択してください"),
                ),
            ],
            if (_step == 2) ...[
              for (final method in [
                ExpenseSettlementMethod.payroll,
                ExpenseSettlementMethod.cash,
                ExpenseSettlementMethod.paid,
              ])
                choose(
                  ExpenseSettlementChoice(method, month).rawLabel,
                  _method == method,
                  () => setState(() => _method = method),
                ),
              Text(
                SkoLanguageController.trParams(
                  "精算対象月（申請月）：{value0}年{value1}月",
                  {"value0": month.year, "value1": month.month},
                ),
              ),
            ],
            if (_step == 3)
              TextField(
                controller: _memo,
                maxLength: 1000,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _approve
                      ? SkoLanguageController.tr("メモ（任意）")
                      : SkoLanguageController.tr("却下理由・メモ"),
                ),
              ),
            if (_step == 4) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _approve ? Icons.check_circle : Icons.cancel,
                          color: _approve
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _approve
                                ? SkoLanguageController.tr("承認する")
                                : SkoLanguageController.tr("却下する"),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    if (_approve) ...[
                      Text(
                        SkoLanguageController.trParams("負担先：{value0}{value1}", {
                          "value0": SkoLanguageController.tr(
                            expenseBurdenLabel(_destination!.category),
                          ),
                          "value1": _destination!.counterpartyName == null
                              ? ''
                              : ' / ${_destination!.counterpartyName}',
                        }),
                      ),
                      Text(
                        SkoLanguageController.trParams("精算方法：{value0}", {
                          "value0": ExpenseSettlementChoice(
                            _method!,
                            month,
                          ).label,
                        }),
                      ),
                      Text(
                        SkoLanguageController.trParams(
                          "精算対象月（申請月）：{value0}年{value1}月",
                          {"value0": month.year, "value1": month.month},
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      SkoLanguageController.trParams("メモ：{value0}", {
                        "value0": _memo.text.trim().isEmpty
                            ? SkoLanguageController.tr("なし")
                            : _memo.text.trim(),
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(SkoLanguageController.tr("「確定」を押すまで保存されません。")),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(SkoLanguageController.tr("キャンセル")),
        ),
        if (_step > 0)
          TextButton(
            onPressed: () => setState(() {
              _step = _step == 3 && !_approve ? 0 : _step - 1;
            }),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
        FilledButton(
          onPressed: !ready
              ? null
              : () {
                  if (_step == 4) {
                    Navigator.pop(
                      context,
                      ExpenseReviewDecision(
                        _approve,
                        _approve ? _destination : null,
                        _approve
                            ? ExpenseSettlementChoice(_method!, month)
                            : null,
                        _memo.text.trim(),
                      ),
                    );
                  } else {
                    setState(
                      () => _step = _step == 0 && !_approve ? 3 : _step + 1,
                    );
                  }
                },
          child: Text(
            _step == 4
                ? SkoLanguageController.tr("確定")
                : SkoLanguageController.tr("次へ"),
          ),
        ),
      ],
    );
  }
}

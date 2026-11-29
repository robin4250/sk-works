import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';
import 'expense_claim.dart';
import 'expense_settlement_choice.dart';

class ExpenseSettlementDialog extends StatefulWidget {
  const ExpenseSettlementDialog({super.key, required this.claim});
  final ExpenseClaim claim;
  @override
  State<ExpenseSettlementDialog> createState() =>
      _ExpenseSettlementDialogState();
}

class _ExpenseSettlementDialogState extends State<ExpenseSettlementDialog> {
  ExpenseSettlementMethod? _method;
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final claim = widget.claim;
    final month = ExpenseSettlementChoice.applicationMonth(claim.submittedAt);
    final ready = _method != null;
    return TaskPage(
      title: Text(SkoLanguageController.tr("承認と精算方法")),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(claim.applicantName),
            Text(
              SkoLanguageController.trParams("{value0}円", {
                "value0": claim.amountYen,
              }),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(claim.description),
            const SizedBox(height: 16),
            Text(SkoLanguageController.tr("精算方法")),
            for (final method in [
              ExpenseSettlementMethod.payroll,
              ExpenseSettlementMethod.cash,
              ExpenseSettlementMethod.paid,
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _method == method
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _method == method
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                title: Text(ExpenseSettlementChoice(method, month).label),
                subtitle: method == ExpenseSettlementMethod.paid
                    ? Text(SkoLanguageController.tr("承認・振り分け機能の更新後に利用できます。"))
                    : null,
                onTap: method == ExpenseSettlementMethod.paid
                    ? null
                    : () => setState(() => _method = method),
              ),
            const SizedBox(height: 12),
            Text(SkoLanguageController.tr("精算対象月（申請月）")),
            Text(
              SkoLanguageController.trParams("{value0}年{value1}月", {
                "value0": month.year,
                "value1": month.month,
              }),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              SkoLanguageController.tr(
                "給与精算・現金精算・支払済み（対象外）から選択します。費用の負担先と精算方法は別に設定します。",
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(SkoLanguageController.tr("戻る")),
        ),
        FilledButton(
          onPressed: !ready
              ? null
              : () => Navigator.of(
                  context,
                ).pop(ExpenseSettlementChoice(_method!, month)),
          child: Text(SkoLanguageController.tr("承認して保存")),
        ),
      ],
    );
  }
}

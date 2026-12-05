import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';
import 'expense_claim.dart';
import 'expense_receipt_preview.dart';

enum _ReviewFilter { all, pending, approved, rejected, withdrawn }

/// The host supplies authoritative claims and authorized update callbacks.
/// This page never optimistically approves or reallocates a claim.
class ExpenseClaimsPage extends StatefulWidget {
  const ExpenseClaimsPage({
    super.key,
    required this.claims,
    this.applicantId,
    this.readOnly = false,
    this.header,
    this.canDecide,
    this.onApprove,
    this.onReject,
    this.onAllocate,
    this.destinations = const [],
    this.allowSettlementSetup = false,
    this.costAllocationEnabled = false,
    this.reviewFlowEnabled = false,
    this.onOpenDetail,
  });
  final ExpenseClaims claims;
  final String? applicantId;
  final bool readOnly;
  final Widget? header;
  final bool Function(ExpenseClaim)? canDecide;
  final Future<void> Function(ExpenseClaim claim)? onApprove;
  final Future<void> Function(ExpenseClaim claim)? onReject;
  final Future<void> Function(
    ExpenseClaim claim,
    ExpenseAllocation destination,
  )?
  onAllocate;
  final List<ExpenseAllocation> destinations;
  final bool allowSettlementSetup;
  final bool costAllocationEnabled;
  final bool reviewFlowEnabled;
  final Future<void> Function(ExpenseClaim claim)? onOpenDetail;
  @override
  State<ExpenseClaimsPage> createState() => _ExpenseClaimsPageState();
}

class _ExpenseClaimsPageState extends State<ExpenseClaimsPage> {
  ExpenseList _list = ExpenseList.allocation;
  _ReviewFilter _filter = _ReviewFilter.all;
  bool _busy = false;
  String? _error;
  int _generation = 0;
  @override
  void didUpdateWidget(covariant ExpenseClaimsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.claims, widget.claims) ||
        oldWidget.applicantId != widget.applicantId ||
        oldWidget.onApprove != widget.onApprove ||
        oldWidget.onReject != widget.onReject ||
        oldWidget.onAllocate != widget.onAllocate ||
        !identical(oldWidget.destinations, widget.destinations)) {
      _generation++;
      _error = null;
    }
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  Future<void> _request(int generation, Future<void> Function() action) async {
    if (_busy || generation != _generation) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '更新結果を確認できませんでした。保存先の状態を確認してください。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _listLabel(ExpenseList list) => switch (list) {
    ExpenseList.allocation => SkoLanguageController.tr('すべて'),
    ExpenseList.ownCompany => SkoLanguageController.tr('自社'),
    ExpenseList.customer => SkoLanguageController.tr('取引会社'),
    ExpenseList.subcontractor => SkoLanguageController.tr('下請け会社'),
  };

  String _categoryLabel(ExpenseCategory category) => switch (category) {
    ExpenseCategory.unallocated => SkoLanguageController.tr('承認後に振り分け'),
    ExpenseCategory.ownCompany => SkoLanguageController.tr('自社'),
    ExpenseCategory.customer => SkoLanguageController.tr('取引会社'),
    ExpenseCategory.subcontractor => SkoLanguageController.tr('下請け会社'),
    ExpenseCategory.other => SkoLanguageController.tr('その他（承認のみ）'),
  };

  String _filterLabel(_ReviewFilter filter) => switch (filter) {
    _ReviewFilter.all => SkoLanguageController.tr('全件'),
    _ReviewFilter.pending => SkoLanguageController.tr('承認待ち'),
    _ReviewFilter.approved => SkoLanguageController.tr('承認済み'),
    _ReviewFilter.rejected => SkoLanguageController.tr('却下'),
    _ReviewFilter.withdrawn => SkoLanguageController.tr('取り下げ'),
  };

  bool _matches(ExpenseClaim c) => switch (_filter) {
    _ReviewFilter.all => true,
    _ReviewFilter.withdrawn => c.withdrawn,
    _ReviewFilter.pending =>
      !c.withdrawn && c.approval == ExpenseApproval.pending,
    _ReviewFilter.approved =>
      !c.withdrawn && c.approval == ExpenseApproval.approved,
    _ReviewFilter.rejected =>
      !c.withdrawn && c.approval == ExpenseApproval.rejected,
  };

  void _help() => showTaskPage<void>(
    context: context,
    builder: (context) => TaskPage(
      title: Text(SkoLanguageController.tr("経費の承認・振り分け")),
      content: SingleChildScrollView(
        child: Text(
          SkoLanguageController.trParams(
            "{value0}一覧では利用月と申請者・内容・金額を確認します。\n\n{value1}3. 「すべて」は全状態の履歴です。負担先と承認状態を組み合わせて絞り込めます。申請者名を押すと、その人の申請一覧を閲覧できます。\n\n承認済みの表示金額は経費の合計で、支払済額ではありません。{value2}確定済み帳票は変更しません。\n\n通信結果が不明なときは、別の操作をせず「同じ操作を再確認」を使ってください。",
            {
              "value0": widget.reviewFlowEnabled
                  ? SkoLanguageController.tr(
                      "承認状態・負担先は一覧上部の選択欄で絞り込めます。承認済みでも精算方法が未設定なら「精算方法を設定」から確認して設定します。承認・却下→負担先→精算方法→メモ→最終確認の順に進みます。却下はメモから最終確認へ進みます。「確定」まで保存しません。精算対象月は申請月です。支払済み・現金精算・給与精算・立替精算を区別して保存します。\n\n",
                    )
                  : '',
              "value1": widget.reviewFlowEnabled
                  ? ''
                  : SkoLanguageController.tr(
                      "管理者・サブ管理者は承認時に現金精算／給料精算を選び、「承認して保存」を押します。精算対象月は申請月です。承認済みで未設定の申請は「精算方法を設定」から選択します。承認後に「振り分け」で負担先と会社を選びます。\n\n",
                    ),
              "value2": widget.costAllocationEnabled
                  ? SkoLanguageController.tr(
                      "取引会社・下請け会社へ確認して振り分けた経費は、利用月の請求書・支払証明書へ原額で別途加算します。税・福利厚生費は加算しません。内訳は2ページ目で確認できます。給料精算の給与支給への接続は準備中です。",
                    )
                  : SkoLanguageController.tr(
                      "現在の帳票連携は経費明細の表示です。支給・請求・支払額への追加は準備中です。",
                    ),
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(SkoLanguageController.tr("戻る")),
        ),
      ],
    ),
  );

  Future<void> _allocate(ExpenseClaim claim, int generation) async {
    final action = widget.onAllocate;
    if (_busy ||
        action == null ||
        claim.withdrawn ||
        claim.approval != ExpenseApproval.approved) {
      return;
    }
    final destinations = List<ExpenseAllocation>.unmodifiable(
      widget.destinations,
    );
    ExpenseCategory? category;
    ExpenseAllocation? destination;
    final result = await showTaskPage<ExpenseAllocation>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) {
          final options = destinations
              .where((d) => d.category == category)
              .toList();
          return TaskPage(
            title: Text(SkoLanguageController.tr("費用の負担先を選択")),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      SkoLanguageController.trParams("{value0} / {value1}円", {
                        "value0": claim.applicantName,
                        "value1": claim.amountYen,
                      }),
                    ),
                    Text(claim.description),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<ExpenseCategory>(
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("負担先の区分"),
                      ),
                      isExpanded: true,
                      items: [
                        for (final c in [
                          ExpenseCategory.ownCompany,
                          ExpenseCategory.customer,
                          ExpenseCategory.subcontractor,
                        ])
                          if (destinations.any((d) => d.category == c))
                            DropdownMenuItem(
                              value: c,
                              child: Text(_categoryLabel(c)),
                            ),
                      ],
                      onChanged: (value) => setDialog(() {
                        category = value;
                        destination = value == ExpenseCategory.ownCompany
                            ? destinations.firstWhere(
                                (d) => d.category == value,
                              )
                            : null;
                      }),
                    ),
                    if (category != null &&
                        category != ExpenseCategory.ownCompany) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        key: ValueKey(category),
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr("会社名"),
                        ),
                        isExpanded: true,
                        items: [
                          for (var i = 0; i < options.length; i++)
                            DropdownMenuItem(
                              value: i,
                              child: Text(
                                options[i].counterpartyName ??
                                    options[i].counterpartyId!,
                              ),
                            ),
                        ],
                        onChanged: (value) => setDialog(
                          () => destination = value == null
                              ? null
                              : options[value],
                        ),
                      ),
                    ],
                    if (destination != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        SkoLanguageController.trParams("変更後：{value0}{value1}", {
                          "value0": _categoryLabel(destination!.category),
                          "value1": destination!.counterpartyName == null
                              ? ''
                              : ' / ${destination!.counterpartyName}',
                        }),
                      ),
                      Text(switch (destination!.category) {
                        ExpenseCategory.customer =>
                          widget.costAllocationEnabled
                              ? SkoLanguageController.tr(
                                  "原額を別途加算：取引会社の請求書（税・福利厚生費の対象外）",
                                )
                              : SkoLanguageController.tr("経費明細の表示先：取引会社の請求書"),
                        ExpenseCategory.subcontractor =>
                          widget.costAllocationEnabled
                              ? SkoLanguageController.tr(
                                  "原額を別途加算：下請け会社の支払証明書（税・福利厚生費の対象外）",
                                )
                              : SkoLanguageController.tr(
                                  "経費明細の表示先：下請け会社の支払証明書",
                                ),
                        _ => SkoLanguageController.tr("自社が負担する経費として管理します。"),
                      }),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(SkoLanguageController.tr("キャンセル")),
              ),
              FilledButton(
                onPressed: destination == null
                    ? null
                    : () => Navigator.pop(context, destination),
                child: Text(SkoLanguageController.tr("確認して保存")),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted ||
        generation != _generation ||
        result == null ||
        widget.onAllocate != action) {
      return;
    }
    await _request(generation, () => action(claim, result));
  }

  Widget _card(ExpenseClaim claim, int generation) {
    final onApprove = widget.onApprove;
    final onReject = widget.onReject;
    final approved =
        claim.approval == ExpenseApproval.approved && !claim.withdrawn;
    final canDecide =
        !_busy && !claim.withdrawn && widget.canDecide?.call(claim) != false;
    return Card(
      key: ValueKey(claim.id),
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: .12),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: .09),
                  child: Icon(
                    Icons.receipt_long_outlined,
                    size: 22,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    claim.description,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  SkoLanguageController.trParams("{value0}円", {
                    "value0": claim.amountYen,
                  }),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Chip(
                  label: Text(
                    expenseClaimStatusLabel(claim),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            Text(
              SkoLanguageController.trParams("利用日：{value0}/{value1}/{value2}", {
                "value0": claim.incurredOn.year,
                "value1": claim.incurredOn.month,
                "value2": claim.incurredOn.day,
              }),
            ),
            if (claim.settlement != null)
              Text(
                SkoLanguageController.trParams(
                  "{value0}：{value1} / {value2}年{value3}月",
                  {
                    "value0": claim.approval == ExpenseApproval.approved
                        ? SkoLanguageController.tr("精算予定")
                        : SkoLanguageController.tr("前回の精算設定"),
                    "value1": claim.settlement!.label,
                    "value2": claim.settlement!.month.year,
                    "value3": claim.settlement!.month.month,
                  },
                ),
              ),
            if (claim.settlement == null)
              Text(SkoLanguageController.tr("精算方法：未設定")),
            const SizedBox(height: 8),
            if (claim.receiptObjectPath != null) ...[
              SizedBox(
                height: 80,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ExpenseReceiptPreview(
                    objectPath: claim.receiptObjectPath!,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            TextButton(
              onPressed: widget.applicantId != null
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ExpenseClaimsPage(
                          claims: widget.claims,
                          applicantId: claim.applicantId,
                          readOnly: widget.readOnly,
                        ),
                      ),
                    ),
              child: Text(claim.applicantName),
            ),
            Text(
              SkoLanguageController.trParams("費用の負担先：{value0}{value1}", {
                "value0": _categoryLabel(claim.allocation.category),
                "value1": claim.allocation.counterpartyName == null
                    ? ''
                    : ' / ${claim.allocation.counterpartyName}',
              }),
            ),
            if (claim.allocation.category == ExpenseCategory.customer)
              Text(SkoLanguageController.tr("経費明細の表示先：請求書")),
            if (claim.allocation.category == ExpenseCategory.subcontractor)
              Text(SkoLanguageController.tr("経費明細の表示先：支払証明書")),
            if (widget.applicantId == null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (!widget.readOnly)
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(112, 48),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimary,
                        disabledBackgroundColor: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                      ),
                      onPressed:
                          !canDecide ||
                              onApprove == null ||
                              (claim.approval == ExpenseApproval.approved &&
                                  !(widget.allowSettlementSetup &&
                                      claim.settlement == null))
                          ? null
                          : () => _request(generation, () => onApprove(claim)),
                      child: Text(
                        approved &&
                                widget.allowSettlementSetup &&
                                claim.settlement == null
                            ? SkoLanguageController.tr("精算方法を設定")
                            : widget.reviewFlowEnabled
                            ? SkoLanguageController.tr("承認・却下を選ぶ")
                            : SkoLanguageController.tr("承認"),
                      ),
                    ),
                  if (!widget.readOnly && !widget.reviewFlowEnabled)
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(112, 48),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed:
                          !canDecide ||
                              onReject == null ||
                              claim.approval == ExpenseApproval.rejected
                          ? null
                          : () => _request(generation, () => onReject(claim)),
                      child: Text(SkoLanguageController.tr("却下")),
                    ),
                  if (widget.onOpenDetail != null)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(112, 48),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _busy
                          ? null
                          : () => widget.onOpenDetail!(claim),
                      child: Text(
                        widget.readOnly
                            ? (SkoLanguageController.isEnglish
                                  ? 'Details'
                                  : '詳細')
                            : SkoLanguageController.tr("詳細・履歴"),
                      ),
                    ),
                  if (!widget.readOnly && approved && !widget.reviewFlowEnabled)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(112, 48),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed:
                          _busy ||
                              !approved ||
                              widget.onAllocate == null ||
                              (widget.costAllocationEnabled &&
                                  claim.settlement == null) ||
                              widget.destinations.isEmpty
                          ? null
                          : () => _allocate(claim, generation),
                      child: Text(SkoLanguageController.tr("振り分け")),
                    ),
                ],
              ),
              if (!widget.readOnly && approved && !widget.reviewFlowEnabled)
                Text(
                  widget.costAllocationEnabled && claim.settlement == null
                      ? SkoLanguageController.tr("先に管理者・サブ管理者が精算方法を設定してください。")
                      : SkoLanguageController.tr("費用の負担先を変える場合は「振り分け」を押します。"),
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final generation = _generation;
    final scope = widget.applicantId == null
        ? widget.claims
        : widget.claims.forApplicant(widget.applicantId!);
    final entries = scope.forList(_list);
    final visible = entries.where(_matches).toList()
      ..sort((a, b) {
        final latest = b.submittedAt.compareTo(a.submittedAt);
        return latest != 0 ? latest : a.id.compareTo(b.id);
      });
    final approved = entries
        .where((c) => !c.withdrawn && c.approval == ExpenseApproval.approved)
        .toList();
    final amount = approved.fold<int>(0, (sum, c) => sum + c.amountYen);
    return Scaffold(
      backgroundColor: const Color(0xfff5f7fa),
      appBar: AppBar(
        toolbarHeight: kToolbarHeight,
        title: Text(
          widget.readOnly
              ? (SkoLanguageController.isEnglish
                    ? 'Expense claims (read only)'
                    : '経費申請一覧（閲覧のみ）')
              : widget.applicantId == null
              ? SkoLanguageController.tr("経費の承認・振り分け")
              : SkoLanguageController.tr("個人の経費申請"),
        ),
        actions: [
          if (!widget.readOnly)
            IconButton(
              tooltip: SkoLanguageController.tr("経費の承認・振り分けのヘルプ"),
              onPressed: _help,
              icon: const Icon(Icons.help_outline),
            ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.header != null) widget.header!,
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.readOnly
                            ? (SkoLanguageController.isEnglish
                                  ? 'View submitted claims and receipts.'
                                  : '申請内容と領収書を閲覧できます。')
                            : SkoLanguageController.tr(
                                "まず申請内容を確認し、承認または却下します。",
                              ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<_ReviewFilter>(
                              key: const ValueKey('expense-status-filter'),
                              initialValue: _filter,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: SkoLanguageController.tr("承認状態"),
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                for (final filter in _ReviewFilter.values)
                                  DropdownMenuItem(
                                    value: filter,
                                    child: Text(_filterLabel(filter)),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _filter = value);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<ExpenseList>(
                              key: const ValueKey('expense-burden-filter'),
                              initialValue: _list,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: SkoLanguageController.tr("負担先"),
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                for (final kind in ExpenseList.values)
                                  DropdownMenuItem(
                                    value: kind,
                                    child: Text(
                                      '${_listLabel(kind)}（${scope.forList(kind).length}）',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _list = value);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        SkoLanguageController.trParams(
                          "表示：{value0}件 / この負担先の承認済み：{value1}件・{value2}円",
                          {
                            "value0": visible.length,
                            "value1": approved.length,
                            "value2": amount,
                          },
                        ),
                      ),
                      Text(SkoLanguageController.tr("承認済み金額は支払済額ではありません。")),
                      if (widget.onApprove == null &&
                          widget.onReject == null &&
                          widget.onAllocate == null)
                        Text(
                          SkoLanguageController.tr(
                            "閲覧専用です。承認・振り分けは担当者の一覧で行います。",
                          ),
                        ),
                      if (_error != null)
                        Text(SkoLanguageController.tr(_error!)),
                    ],
                  ),
                ),
                if (_busy) const LinearProgressIndicator(),
              ],
            ),
          ),
          if (visible.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(SkoLanguageController.tr("この条件に該当する申請はありません")),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _card(visible[index], generation),
                  childCount: visible.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

import '../../widgets/collapsible_controls133.dart';
import '../../widgets/task_page.dart';
import 'package:flutter/material.dart';
import '../../data/supabase_backend.dart';
import '../shared/invoice_payment_card_session.dart';
import '../shared/invoice_payment_card_boundary.dart';
import '../shared/trade_document_adjustment_model.dart';
import '../shared/trade_document_adjustment_page.dart';

import '../notifications/notification_preview_route_scope.dart';
import '../../domain/invoice_engine.dart';
import '../../international/language_controller.dart';
import '../notifications/notification_bell.dart';
import 'invoice_cloud_repository.dart';
import 'invoice_empty_state.dart';
import 'invoice_pending_dialog.dart';
import 'invoice_list_card.dart';
import '../route_billing/route_billing_quantity_approval_repository.dart';
import '../route_billing/route_billing_quantity_approvals_page.dart';
import 'invoice_approval_repository.dart';
import 'invoice_stamp_surname_dialog.dart';
import 'invoice_pdf_service.dart';
import 'invoice_settings_page.dart';

enum _InvoiceBrowseMode { all, company }

enum _InvoicePeriodMode { month, year }

class InvoiceCloudPage extends StatefulWidget {
  const InvoiceCloudPage({
    super.key,
    this.initialInvoiceId,
    this.repository,
    this.companyId,
  });

  final String? initialInvoiceId;
  final InvoiceCloudRepository? repository;
  final String? companyId;

  @override
  State<InvoiceCloudPage> createState() => _InvoiceCloudPageState();
}

class _InvoiceCloudPageState extends State<InvoiceCloudPage> {
  late final _repository =
      widget.repository ??
      (widget.companyId == null
          ? InvoiceCloudRepository.maybeCreate()
          : InvoiceCloudRepository.forCard(
              SupabaseBackend.client,
              widget.companyId!,
            ));
  final _invoices = <InvoiceCalculationResult>[];

  bool _loading = true;
  bool _creatingAttendanceDraft = false;
  bool _canManageSettings = false;
  bool _canEditDocuments = false;
  bool _hasPendingRouteQuantity = false;
  bool _routeQuantityCheckFailed = false;
  String? _error;
  _InvoiceBrowseMode _browseMode = _InvoiceBrowseMode.all;
  _InvoicePeriodMode _periodMode = _InvoicePeriodMode.month;
  DateTime _period = DateTime(DateTime.now().year, DateTime.now().month);
  String? _companyFilter;
  bool _openedInitialInvoice = false;

  Future<void> _createAttendanceDraft() async {
    final repository = _repository;
    if (repository == null || _creatingAttendanceDraft) return;
    final month = _period;
    final english = SkoLanguageController.isEnglish;
    setState(() => _creatingAttendanceDraft = true);
    void showMessage(String message) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr(message))),
      );
    }

    try {
      final target = await repository.loadAttendanceDraftCustomers();
      if (!mounted) return;
      if (target.customers.isEmpty) {
        showMessage(english ? "Register a client first." : '先に取引先を登録してください。');
        return;
      }
      String? selected;
      final customer = await showDialog<String>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(
              english
                  ? 'Create draft from attendance'
                  : SkoLanguageController.tr("勤怠から下書きを作成"),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(MaterialLocalizations.of(context).formatMonthYear(month)),
                DropdownButton<String>(
                  isExpanded: true,
                  value: selected,
                  hint: Text(
                    english
                        ? "Select client"
                        : SkoLanguageController.tr("取引先を選択"),
                  ),
                  items: [
                    for (final item in target.customers)
                      DropdownMenuItem(
                        value: item.id,
                        child: Text(item.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (value) => setDialogState(() => selected = value),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
              FilledButton(
                onPressed: selected == null
                    ? null
                    : () => Navigator.pop(context, selected),
                child: Text(
                  english ? 'Create draft' : SkoLanguageController.tr("下書きを作成"),
                ),
              ),
            ],
          ),
        ),
      );
      if (!mounted || customer == null) return;
      final created = await repository.createAttendanceDraft(
        actor: target.actor,
        companyId: target.companyId,
        customerId: customer,
        month: month,
      );
      if (!mounted) return;
      showMessage(
        created
            ? (english ? 'Invoice draft created.' : '請求下書きを作成しました。')
            : (english
                  ? 'Check for existing invoices or attendance for this month.'
                  : 'この月の既存請求書と対象勤怠を確認してください。'),
      );
      if (created) {
        setState(() {
          _periodMode = _InvoicePeriodMode.month;
          _period = month;
          _browseMode = _InvoiceBrowseMode.all;
          _companyFilter = null;
        });
        await _load();
      }
    } catch (_) {
      if (mounted) {
        showMessage(
          english
              ? 'Could not confirm draft creation. Refresh the invoice list.'
              : '下書きの作成を確認できませんでした。請求書一覧を再読み込みしてください。',
        );
      }
    } finally {
      if (mounted) setState(() => _creatingAttendanceDraft = false);
    }
  }

  Future<void> _openAdjustments() async {
    final repository = _repository;
    if (repository == null || !_canEditDocuments) return;
    final port = repository.createAdjustmentPort();
    try {
      final company = await repository.adjustmentCompanyId();
      if (!mounted) return;
      final month =
          '${_period.year.toString().padLeft(4, '0')}-${_period.month.toString().padLeft(2, '0')}-01';
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InvoicePaymentCardBoundary(
            scope: repository.cardSession,
            child: TradeDocumentAdjustmentPage(
              companyId: company,
              kind: TradeDocumentAdjustmentKind.invoice,
              month: month,
              port: port,
            ),
          ),
        ),
      );
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("項目の加減算を開けませんでした。会社とログイン状態をご確認ください。"),
            ),
          ),
        );
      }
    } finally {
      await port.dispose();
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _repository?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = SkoLanguageController.isEnglish
            ? 'Invoices are unavailable.'
            : '請求書を利用できません。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      Object? refreshError;
      try {
        await repository.refreshSignedCheckoutInvoices();
      } catch (error) {
        refreshError = error;
      }
      final values = await Future.wait([
        repository.loadAll(),
        repository.canManageFinancials(),
        repository.cardSession == null
            ? _hasReviewableRouteQuantity()
            : Future.value(false),
      ]);
      final rows = values[0] as List<InvoiceCalculationResult>;
      final canManage = values[1] as bool;
      final pendingRouteQuantity = values[2] as bool;
      if (!mounted) return;
      if (refreshError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.isEnglish
                  ? 'Could not refresh signed checkout billing. Showing saved invoices; try refreshing again.'
                  : SkoLanguageController.tr(
                      "退勤日報からの請求更新を確認できませんでした。保存済み請求書を表示します。再読み込みしてください。",
                    ),
            ),
          ),
        );
      }
      setState(() {
        _invoices
          ..clear()
          ..addAll(rows);
        _canEditDocuments = canManage;
        _canManageSettings = repository.cardSession?.canAdminister ?? canManage;
        _hasPendingRouteQuantity = pendingRouteQuantity;
        _loading = false;
        if (_companyFilter != null && !_companies.contains(_companyFilter)) {
          _companyFilter = null;
        }

        final hasCurrentPeriod = _invoices.any((invoice) {
          final month = _invoiceMonth(invoice);
          return month != null &&
              month.year == _period.year &&
              month.month == _period.month;
        });
        if (!hasCurrentPeriod && _invoices.isNotEmpty) {
          final months =
              _invoices.map(_invoiceMonth).whereType<DateTime>().toList()
                ..sort((a, b) => b.compareTo(a));
          if (months.isNotEmpty) {
            _period = DateTime(months.first.year, months.first.month);
          }
        }
      });

      if (!_openedInitialInvoice &&
          (widget.initialInvoiceId ?? '').isNotEmpty) {
        _openedInitialInvoice = true;
        final target = _invoices.where(
          (invoice) => invoice.invoiceId == widget.initialInvoiceId,
        );
        if (target.isNotEmpty && mounted) {
          await _openPreview(target.first);
        }
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<bool> _hasReviewableRouteQuantity() async {
    _routeQuantityCheckFailed = false;
    final repository = RouteBillingQuantityApprovalRepository.maybeCreate();
    if (repository == null) return false;
    try {
      // The existing RPC returns only requests the actor can actually review.
      // Do not infer route approval permission from daily-report edit access.
      return (await repository.pending()).isNotEmpty;
    } catch (_) {
      // Keep saved invoices readable, but distinguish failed discovery.
      _routeQuantityCheckFailed = true;
      return false;
    }
  }

  Future<void> _openRouteQuantityApprovals() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const RouteBillingQuantityApprovalsPage(),
      ),
    );
    if (mounted) await _load();
  }

  List<String> get _companies {
    final values =
        _invoices
            .map((invoice) => invoice.customerId.trim())
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return values;
  }

  DateTime? _invoiceMonth(InvoiceCalculationResult invoice) {
    final text = invoice.billingPeriod
        .replaceAll('年', '/')
        .replaceAll('月', '')
        .replaceAll('-', '/');
    final parts = text
        .split('/')
        .where((part) => part.trim().isNotEmpty)
        .toList();
    if (parts.length < 2) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return null;
    }
    return DateTime(year, month);
  }

  List<InvoiceCalculationResult> get _visibleInvoices {
    final result = _invoices.where((invoice) {
      final month = _invoiceMonth(invoice);
      if (month == null) return false;

      final periodMatches = _periodMode == _InvoicePeriodMode.month
          ? month.year == _period.year && month.month == _period.month
          : month.year == _period.year;

      if (!periodMatches) return false;

      if (_browseMode == _InvoiceBrowseMode.company &&
          _companyFilter != null &&
          invoice.customerId != _companyFilter) {
        return false;
      }

      return true;
    }).toList();

    result.sort((a, b) {
      final am = _invoiceMonth(a) ?? DateTime(1970);
      final bm = _invoiceMonth(b) ?? DateTime(1970);
      final byMonth = bm.compareTo(am);
      if (byMonth != 0) return byMonth;
      return a.customerId.compareTo(b.customerId);
    });
    return result;
  }

  void _movePeriod(int delta) {
    setState(() {
      if (_periodMode == _InvoicePeriodMode.month) {
        _period = DateTime(_period.year, _period.month + delta);
      } else {
        _period = DateTime(_period.year + delta, 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final visible = _visibleInvoices;

    return InvoicePaymentCardBoundary(
      scope: _repository?.cardSession,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            SkoLanguageController.isEnglish
                ? 'Invoices'
                : SkoLanguageController.tr("請求書"),
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          actions: [
            SkoNotificationBell(companyId: _repository?.cardSession?.companyId),
            if (_canManageSettings &&
                _repository?.cardSession == null &&
                _periodMode == _InvoicePeriodMode.month)
              IconButton(
                tooltip: SkoLanguageController.isEnglish
                    ? 'Create draft from attendance'
                    : '勤怠から下書きを作成',
                onPressed: _loading || _creatingAttendanceDraft
                    ? null
                    : _createAttendanceDraft,
                icon: const Icon(Icons.note_add_outlined),
              ),
            if (_canManageSettings)
              IconButton(
                tooltip: SkoLanguageController.isEnglish
                    ? 'Invoice Settings'
                    : '請求書設定',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => InvoiceSettingsPage(
                      cardSession: _repository?.cardSession,
                    ),
                  ),
                ),
                icon: const Icon(Icons.settings_outlined),
              ),
          ],
        ),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _ErrorState(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          children: [
                            CollapsibleControls133(
                              initiallyExpanded: false,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_canEditDocuments)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        8,
                                        12,
                                        4,
                                      ),
                                      child: OutlinedButton.icon(
                                        onPressed: _openAdjustments,
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                        ),
                                        label: Text(
                                          SkoLanguageController.tr(
                                            "項目を追加（＋／−）",
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (_hasPendingRouteQuantity)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        8,
                                        12,
                                        4,
                                      ),
                                      child: OutlinedButton.icon(
                                        onPressed: _openRouteQuantityApprovals,
                                        icon: const Icon(
                                          Icons.fact_check_outlined,
                                        ),
                                        label: Text(
                                          SkoLanguageController.isEnglish
                                              ? 'Review Route Billing Quantity'
                                              : SkoLanguageController.tr(
                                                  "ルート請求数量の承認",
                                                ),
                                        ),
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      8,
                                      12,
                                      4,
                                    ),
                                    child: SegmentedButton<_InvoiceBrowseMode>(
                                      segments: [
                                        ButtonSegment(
                                          value: _InvoiceBrowseMode.all,
                                          label: Text(
                                            SkoLanguageController.isEnglish
                                                ? 'All'
                                                : SkoLanguageController.tr(
                                                    "一覧",
                                                  ),
                                          ),
                                          icon: Icon(Icons.list_alt_outlined),
                                        ),
                                        ButtonSegment(
                                          value: _InvoiceBrowseMode.company,
                                          label: Text(
                                            SkoLanguageController.isEnglish
                                                ? 'By Company'
                                                : SkoLanguageController.tr(
                                                    "会社別",
                                                  ),
                                          ),
                                          icon: Icon(Icons.business_outlined),
                                        ),
                                      ],
                                      selected: {_browseMode},
                                      onSelectionChanged: (value) {
                                        setState(
                                          () => _browseMode = value.first,
                                        );
                                      },
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      6,
                                      12,
                                      4,
                                    ),
                                    child: SegmentedButton<_InvoicePeriodMode>(
                                      segments: [
                                        ButtonSegment(
                                          value: _InvoicePeriodMode.month,
                                          label: Text(
                                            SkoLanguageController.isEnglish
                                                ? 'Month'
                                                : SkoLanguageController.tr("月"),
                                          ),
                                        ),
                                        ButtonSegment(
                                          value: _InvoicePeriodMode.year,
                                          label: Text(
                                            SkoLanguageController.isEnglish
                                                ? 'Year'
                                                : SkoLanguageController.tr("年"),
                                          ),
                                        ),
                                      ],
                                      selected: {_periodMode},
                                      onSelectionChanged: (value) {
                                        setState(() {
                                          _periodMode = value.first;
                                          _period = DateTime(
                                            _period.year,
                                            _period.month,
                                          );
                                        });
                                      },
                                    ),
                                  ),
                                  if (_browseMode == _InvoiceBrowseMode.company)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        6,
                                        12,
                                        4,
                                      ),
                                      child: DropdownButtonFormField<String?>(
                                        initialValue: _companyFilter,
                                        decoration: InputDecoration(
                                          labelText:
                                              SkoLanguageController.isEnglish
                                              ? "Select client"
                                              : SkoLanguageController.tr(
                                                  "取引会社を選択",
                                                ),
                                          prefixIcon: Icon(
                                            Icons.business_center_outlined,
                                          ),
                                        ),
                                        items: [
                                          DropdownMenuItem<String?>(
                                            value: null,
                                            child: Text(
                                              SkoLanguageController.isEnglish
                                                  ? 'All Companies'
                                                  : SkoLanguageController.tr(
                                                      "すべての会社",
                                                    ),
                                            ),
                                          ),
                                          for (final company in _companies)
                                            DropdownMenuItem<String?>(
                                              value: company,
                                              child: Text(company),
                                            ),
                                        ],
                                        onChanged: (value) => setState(
                                          () => _companyFilter = value,
                                        ),
                                      ),
                                    ),
                                  if (_periodMode == _InvoicePeriodMode.year &&
                                      visible.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        0,
                                        12,
                                        8,
                                      ),
                                      child: Card(
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  visible.any(
                                                        (invoice) => invoice
                                                            .amountPending,
                                                      )
                                                      ? (SkoLanguageController
                                                                .isEnglish
                                                            ? '${visible.length} invoices / Total unconfirmed'
                                                            : SkoLanguageController.trParams(
                                                                "年間 {value0}件 / 合計未確定",
                                                                {
                                                                  "value0":
                                                                      visible
                                                                          .length,
                                                                },
                                                              ))
                                                      : (SkoLanguageController
                                                                .isEnglish
                                                            ? 'Year total: ${visible.length} invoices / ${_yen(visible.fold<int>(0, (sum, invoice) => sum + invoice.grandTotalYen))}'
                                                            : SkoLanguageController.trParams(
                                                                "年間 {value0}件 / 合計 {value1}",
                                                                {
                                                                  "value0":
                                                                      visible
                                                                          .length,
                                                                  "value1": _yen(
                                                                    visible.fold<
                                                                      int
                                                                    >(
                                                                      0,
                                                                      (
                                                                        sum,
                                                                        invoice,
                                                                      ) =>
                                                                          sum +
                                                                          invoice
                                                                              .grandTotalYen,
                                                                    ),
                                                                  ),
                                                                },
                                                              )),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                              PopupMenuButton<String>(
                                                tooltip:
                                                    SkoLanguageController
                                                        .isEnglish
                                                    ? "Annual export"
                                                    : '年間出力',
                                                onSelected: (value) =>
                                                    _annualAction(
                                                      value,
                                                      visible,
                                                    ),
                                                itemBuilder: (_) => [
                                                  PopupMenuItem(
                                                    value: 'preview',
                                                    child: Text(
                                                      SkoLanguageController
                                                              .isEnglish
                                                          ? 'Annual Preview'
                                                          : SkoLanguageController.tr(
                                                              "年間プレビュー",
                                                            ),
                                                    ),
                                                  ),
                                                  PopupMenuItem(
                                                    value: 'print',
                                                    child: Text(
                                                      SkoLanguageController
                                                              .isEnglish
                                                          ? "Print annual invoices"
                                                          : SkoLanguageController.tr(
                                                              "年間印刷",
                                                            ),
                                                    ),
                                                  ),
                                                  PopupMenuItem(
                                                    value: 'save',
                                                    child: Text(
                                                      SkoLanguageController
                                                              .isEnglish
                                                          ? "Save annual invoices"
                                                          : SkoLanguageController.tr(
                                                              "年間保存",
                                                            ),
                                                    ),
                                                  ),
                                                  PopupMenuItem(
                                                    value: 'mail',
                                                    child: Text(
                                                      SkoLanguageController
                                                              .isEnglish
                                                          ? "Email annual invoices"
                                                          : SkoLanguageController.tr(
                                                              "年間メール送信",
                                                            ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            _PeriodHeader(
                              label: _periodMode == _InvoicePeriodMode.month
                                  ? (SkoLanguageController.isEnglish
                                        ? '${_period.month}/${_period.year}'
                                        : '${_period.year}年${_period.month}月')
                                  : (SkoLanguageController.isEnglish
                                        ? '${_period.year}'
                                        : '${_period.year}年'),
                              onPrevious: () => _movePeriod(-1),
                              onNext: () => _movePeriod(1),
                            ),
                          ],
                        ),
                      ),
                      if (visible.isEmpty)
                        SliverToBoxAdapter(
                          child: InvoiceEmptyState(
                            onReload: _load,
                            showGenerationGuidance: _canManageSettings,
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                          sliver: SliverList.separated(
                            itemCount: visible.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 9),
                            itemBuilder: (context, index) {
                              final invoice = visible[index];
                              final month = _invoiceMonth(invoice);
                              return InvoiceListCard(
                                invoice: invoice,
                                periodLabel: month == null
                                    ? invoice.billingPeriod
                                    : (SkoLanguageController.isEnglish
                                          ? '${month.month}/${month.year}'
                                          : '${month.year}年${month.month}月'),
                                onTap: () => _openPreview(invoice),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _openPreview(InvoiceCalculationResult invoice) async {
    if (invoice.emptyAfterAttendanceMove) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          content: Text(
            SkoLanguageController.isEnglish
                ? 'No billable work or expenses remain on this draft.'
                : SkoLanguageController.tr("請求対象の勤務・経費がありません。"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                SkoLanguageController.isEnglish
                    ? 'Close'
                    : SkoLanguageController.tr("閉じる"),
              ),
            ),
          ],
        ),
      );
      return;
    }
    if (invoice.amountPending) {
      final action = await showDialog<InvoicePendingAction>(
        context: context,
        builder: (_) => InvoicePendingDialog(
          english: SkoLanguageController.isEnglish,
          routeSourcePending: invoice.routeSourcePending,
          canReviewQuantity: _hasPendingRouteQuantity,
          quantityCheckFailed: _routeQuantityCheckFailed,
        ),
      );
      if (!mounted) return;
      if (action == InvoicePendingAction.review) {
        await _openRouteQuantityApprovals();
      } else if (action == InvoicePendingAction.reload) {
        await _load();
      }
      return;
    }
    final reloadSource = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => InvoicePreviewPage(
          invoice: invoice,
          cardSession: _repository?.cardSession,
          onReloadSource: () => Navigator.of(context).pop(true),
        ),
      ),
    );
    if (reloadSource == true && mounted) await _load();
  }

  Future<void> _annualAction(
    String action,
    List<InvoiceCalculationResult> invoices,
  ) async {
    if (invoices.isEmpty) return;
    final pending = invoices.where(
      (invoice) => invoice.emptyAfterAttendanceMove || invoice.amountPending,
    );
    if (pending.isNotEmpty) {
      await _openPreview(pending.first);
      return;
    }
    final title = SkoLanguageController.isEnglish
        ? '${_period.year} Invoices'
        : '${_period.year}年 請求書';

    try {
      switch (action) {
        case 'print':
          await InvoicePdfService.printInvoices(
            invoices,
            title: title,
            cardSession: _repository?.cardSession,
          );
          break;
        case 'save':
          await InvoicePdfService.shareInvoices(
            cardSession: _repository?.cardSession,
            invoices,
            title: title,
            subject: title,
            body: SkoLanguageController.isEnglish
                ? 'Choose Save to Files from the share menu.'
                : '共有メニューから「ファイルに保存」を選択してください。',
          );
          break;
        case 'mail':
          await InvoicePdfService.shareInvoices(
            cardSession: _repository?.cardSession,
            invoices,
            title: title,
            subject: title,
            body: SkoLanguageController.isEnglish
                ? 'Annual invoice PDF attached.'
                : '年間請求書PDFを送付します。',
          );
          break;
        default:
          if (!mounted) return;
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => InvoicePdfPreviewPage(
                invoices: invoices,
                title: title,
                cardSession: _repository?.cardSession,
              ),
            ),
          );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${SkoLanguageController.isEnglish ? "Could not export invoice PDF" : '請求書PDFを出力できませんでした'}: $error',
          ),
        ),
      );
    }
  }
}

class _PeriodHeader extends StatelessWidget {
  const _PeriodHeader({
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              SkoLanguageController.tr(label),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
        ],
      ),
    );
  }
}

class InvoicePreviewPage extends StatefulWidget {
  const InvoicePreviewPage({
    super.key,
    required this.invoice,
    this.cardSession,
    this.allowLegacyApprovalInitialization = true,
    this.approvalFromNotification = false,
    this.approvalNotificationId,
    this.onReloadSource,
  });
  final InvoiceCalculationResult invoice;
  final InvoicePaymentCardSession? cardSession;
  final bool allowLegacyApprovalInitialization;
  final bool approvalFromNotification;
  final String? approvalNotificationId;
  final VoidCallback? onReloadSource;

  @override
  State<InvoicePreviewPage> createState() => _InvoicePreviewPageState();
}

class _InvoicePreviewPageState extends State<InvoicePreviewPage> {
  late final _approvals = widget.cardSession == null
      ? InvoiceApprovalRepository.maybeCreate()
      : InvoiceApprovalRepository.forCard(
          widget.cardSession!.client,
          widget.cardSession,
        );
  int _revision = 0;
  bool _busy = false;

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          SkoLanguageController.trParams(
            "承認情報を更新できませんでした。帳票機能の更新状況と権限を確認してください。\n{value0}",
            {"value0": error},
          ),
        ),
      ),
    );
  }

  Future<void> _manageApprovals() async {
    final repository = _approvals;
    if (repository == null || _busy) return;
    setState(() => _busy = true);
    try {
      final rows = await repository.loadForInvoice(
        widget.invoice.invoiceId,
        allowLegacyInitialization: widget.allowLegacyApprovalInitialization,
      );
      if (!mounted) return;
      final cancellationRequested = await showTaskSheetPage<bool>(
        pageTitle: SkoLanguageController.isEnglish
            ? "Review, approval and seals"
            : "確認・承認と印影",
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  SkoLanguageController.tr("確認・承認と印影"),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  SkoLanguageController.isEnglish
                      ? 'Explicit surnames are fixed when approved. Previous seals and approval history remain unchanged. Unconfigured seals keep their existing display.'
                      : SkoLanguageController.tr(
                          "名字は本人が入力し、承認時に固定します。過去の印影と承認履歴は変更しません。未設定の印影は従来の表示を保持します。",
                        ),
                ),
                for (final row in rows)
                  ListTile(
                    title: Text(
                      '${row.name}：${row.approved ? SkoLanguageController.tr("承認済み") : SkoLanguageController.tr("承認待ち")}',
                    ),
                    subtitle: Text(
                      row.approved
                          ? SkoLanguageController.trParams("印影日付：{value0}", {
                              "value0": _displayDate(row.stampDisplayDate),
                            })
                          : SkoLanguageController.tr("未承認の印影は表示されません"),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (row.canCurrentUserSetStampSurname)
                          IconButton(
                            tooltip: SkoLanguageController.isEnglish
                                ? 'Approval-seal surname'
                                : '承認印の名字',
                            icon: const Icon(Icons.badge_outlined),
                            onPressed: () async {
                              Navigator.pop(sheetContext);
                              final saved = await editInvoiceStampSurname(
                                context,
                                repository,
                                widget.invoice.invoiceId,
                                initialSurname: row.draftStampSurname,
                              );
                              if (saved && mounted) setState(() => _revision++);
                            },
                          ),
                        if (row.canCurrentUserEditDisplayDate &&
                            row.stampSurname == null)
                          IconButton(
                            tooltip: SkoLanguageController.tr("印影の表示日付"),
                            icon: const Icon(Icons.edit_calendar_outlined),
                            onPressed: () async {
                              Navigator.pop(sheetContext);
                              await _editDisplayDate(row);
                            },
                          ),
                        if (row.canCurrentUserCancel)
                          TextButton(
                            onPressed: () => Navigator.pop(sheetContext, true),
                            child: Text(SkoLanguageController.tr("承認を解除")),
                          ),
                      ],
                    ),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.history),
                  label: Text(SkoLanguageController.tr("実際の承認履歴")),
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await _showHistory();
                  },
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || cancellationRequested != true) return;
      final confirmed = await showInvoiceApprovalCancellationConfirmation(
        context,
      );
      if (!mounted || !confirmed) return;
      await repository.cancel(widget.invoice.invoiceId);
      if (!mounted) return;
      // Re-read server approval state before rebuilding the generated PDF.
      await repository.loadForInvoice(
        widget.invoice.invoiceId,
        allowLegacyInitialization: widget.allowLegacyApprovalInitialization,
      );
      if (!mounted) return;
      setState(() => _revision++);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("ご自身の承認を解除しました。"))),
      );
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editDisplayDate(InvoiceApprovalRecord row) async {
    final mode = await showDialog<String>(
      context: context,
      useRootNavigator: !NotificationPreviewRouteScope.isScoped(context),
      builder: (context) => SimpleDialog(
        title: Text(SkoLanguageController.tr("印影の表示日付")),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'select'),
            child: Text(SkoLanguageController.tr("日付を指定")),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'reset'),
            child: Text(SkoLanguageController.tr("会社設定に戻す")),
          ),
        ],
      ),
    );
    if (mode == null || !mounted) return;
    DateTime? date;
    if (mode == 'select') {
      final initial =
          row.displayDateOverride ?? row.stampDisplayDate ?? DateTime.now();
      date = await showDatePicker(
        context: context,
        useRootNavigator: !NotificationPreviewRouteScope.isScoped(context),
        initialDate: initial,
        firstDate: DateTime(1900),
        lastDate: DateTime(2200),
      );
      if (date == null || !mounted) return;
    }
    try {
      await _approvals!.setDisplayDate(
        widget.invoice.invoiceId,
        row.userId,
        date,
      );
      if (mounted) setState(() => _revision++);
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _showHistory() async {
    try {
      final history = await _approvals!.loadHistory(widget.invoice.invoiceId);
      if (!mounted) return;
      await showTaskPage<void>(
        context: context,
        useRootNavigator: !NotificationPreviewRouteScope.isScoped(context),
        builder: (context) => TaskPage(
          title: Text(SkoLanguageController.tr("実際の承認履歴")),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (history.isEmpty)
                    Text(SkoLanguageController.tr("承認履歴はありません")),
                  for (final entry in history)
                    ListTile(
                      title: Text(
                        '${entry.actorName}：${_actionLabel(entry.action)}',
                      ),
                      subtitle: Text(_actualTimestamp(entry.createdAt)),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(SkoLanguageController.tr('戻る')),
            ),
          ],
        ),
      );
    } catch (error) {
      _showError(error);
    }
  }

  static String _actionLabel(String action) => switch (action) {
    'approved' => SkoLanguageController.tr("承認"),
    'cancelled' => SkoLanguageController.tr("承認取消"),
    'invalidated' => SkoLanguageController.tr("内容変更による再承認"),
    'display_date_changed' => SkoLanguageController.tr("印影表示日付の変更"),
    _ => action,
  };

  static String _displayDate(DateTime? date) =>
      date == null ? '日付なし' : '${date.year}/${date.month}/${date.day}';

  static String _actualTimestamp(DateTime? timestamp) {
    if (timestamp == null) return '日時未記録';
    final japan = timestamp.toUtc().add(const Duration(hours: 9));
    return '${japan.year}/${japan.month}/${japan.day} '
        '${japan.hour.toString().padLeft(2, '0')}:${japan.minute.toString().padLeft(2, '0')}:${japan.second.toString().padLeft(2, '0')}（日本時間）';
  }

  @override
  Widget build(BuildContext context) => InvoicePdfPreviewPage(
    key: ValueKey(_revision),
    invoices: [widget.invoice],
    cardSession: widget.cardSession,
    allowLegacyApprovalInitialization: widget.allowLegacyApprovalInitialization,
    approvalFromNotification: widget.approvalFromNotification,
    approvalNotificationId: widget.approvalNotificationId,
    onReloadSource: widget.onReloadSource,
    title: SkoLanguageController.isEnglish ? 'Invoice Preview' : '請求書プレビュー',
    additionalActions: [
      if (_approvals != null && widget.invoice.invoiceId.isNotEmpty)
        TextButton.icon(
          onPressed: _busy ? null : _manageApprovals,
          icon: const Icon(Icons.fact_check_outlined, size: 20),
          label: Text(SkoLanguageController.tr("承認履歴・印影設定")),
        ),
    ],
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 42),
            const SizedBox(height: 12),
            Text(
              SkoLanguageController.isEnglish
                  ? 'Could not load invoices'
                  : SkoLanguageController.tr("請求書を読み込めませんでした"),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              SkoLanguageController.tr(message),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(
                SkoLanguageController.isEnglish
                    ? 'Retry'
                    : SkoLanguageController.tr("再試行"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _yen(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}¥$buffer';
}

Future<bool> showInvoiceApprovalCancellationConfirmation(
  BuildContext context,
) async =>
    await showDialog<bool>(
      context: context,
      useRootNavigator: !NotificationPreviewRouteScope.isScoped(context),
      builder: (dialogContext) => AlertDialog(
        title: Text(SkoLanguageController.tr("承認を解除しますか？")),
        content: Text(
          SkoLanguageController.tr(
            "ご自身の承認印を解除して未承認に戻します。ほかの承認者の承認と、これまでの承認履歴は保持されます。",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(SkoLanguageController.tr("承認を解除")),
          ),
        ],
      ),
    ) ??
    false;

import '../../branding/company_logo_pdf113.dart';
import '../../widgets/task_page.dart';
import 'payroll_adjustment_entry_access60.dart';
import '../../international/feature_display_label.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/supabase_backend.dart';

import '../notifications/notification_bell.dart';
import 'payroll_adjustment_repository.dart';

class PayrollAdjustmentPage extends StatefulWidget {
  const PayrollAdjustmentPage({
    super.key,
    this.repository,
    this.entryAccess,
    this.initialWorkerId,
    this.partnerDeliveryItemId,
  });

  final PayrollAdjustmentEntryAccess? entryAccess;
  final String? initialWorkerId;
  final String? partnerDeliveryItemId;

  @visibleForTesting
  final PayrollAdjustmentRepository? repository;

  @override
  State<PayrollAdjustmentPage> createState() => _PayrollAdjustmentPageState();
}

class _PayrollAdjustmentPageState extends State<PayrollAdjustmentPage> {
  late final _repository =
      widget.repository ??
      PayrollAdjustmentRepository.maybeCreate(entryAccess: widget.entryAccess);

  PayrollAdjustmentAccess? _access;
  List<PayrollAdjustmentWorker> _workers = const [];
  List<PayrollAdjustmentTypeOption> _types = const [];
  List<PayrollAdjustmentListItem> _items = const [];
  String? _workerFilter;
  String? _typeFilter;
  DateTime? _startFilter;
  DateTime? _endFilter;
  bool _loading = true;
  bool _busy = false;
  bool _openedInitialEntry = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _workerFilter = widget.initialWorkerId;
    _load();
  }

  Future<T?> _showAdjustmentDialog<T>({
    required WidgetBuilder builder,
    bool fullPage = false,
  }) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    final TransitionRoute<T> route = fullPage
        ? TaskPageRoute<T>(context: context, themes: themes, builder: builder)
        : DialogRoute<T>(context: context, themes: themes, builder: builder);
    final result = await navigator.push(route);
    await route.completed;
    return result;
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = '給与調整を利用できません。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final access = await repository.loadAccess();
      if (!access.canView) {
        if (!mounted) return;
        setState(() {
          _access = access;
          _loading = false;
          _error = '給与調整を閲覧する権限がありません。';
        });
        return;
      }

      final values = await Future.wait([
        repository.loadWorkers(),
        repository.loadTypes(),
        repository.loadAdjustments(workerId: _workerFilter),
      ]);

      if (!mounted) return;
      final workers = values[0] as List<PayrollAdjustmentWorker>;
      final initialWorkerId = widget.initialWorkerId;
      if (initialWorkerId != null &&
          (!access.canManage ||
              !workers.any((worker) => worker.id == initialWorkerId))) {
        setState(() {
          _loading = false;
          _error = 'この方の給与調整を登録できません。';
        });
        return;
      }
      setState(() {
        _access = access;
        _workers = workers;
        _types = values[1] as List<PayrollAdjustmentTypeOption>;
        _items = values[2] as List<PayrollAdjustmentListItem>;
        _loading = false;
      });
      if (initialWorkerId != null && !_openedInitialEntry) {
        _openedInitialEntry = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            _addAdjustment();
          }
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _reloadItems() async {
    final repository = _repository;
    if (repository == null) return;
    try {
      final values = await Future.wait([
        repository.loadTypes(),
        repository.loadAdjustments(workerId: _workerFilter),
      ]);
      if (!mounted) return;
      setState(() {
        _types = values[0] as List<PayrollAdjustmentTypeOption>;
        _items = values[1] as List<PayrollAdjustmentListItem>;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("再読み込みできませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
  }

  List<PayrollAdjustmentListItem> get _visibleItems => _filterItems(_items);

  List<PayrollAdjustmentListItem> _filterItems(
    List<PayrollAdjustmentListItem> items,
  ) {
    return items
        .where((item) {
          if (_typeFilter != null && item.typeId != _typeFilter) return false;
          if (_startFilter != null &&
              item.effectiveDate.isBefore(
                DateTime(
                  _startFilter!.year,
                  _startFilter!.month,
                  _startFilter!.day,
                ),
              )) {
            return false;
          }
          if (_endFilter != null &&
              item.effectiveDate.isAfter(
                DateTime(
                  _endFilter!.year,
                  _endFilter!.month,
                  _endFilter!.day,
                  23,
                  59,
                  59,
                ),
              )) {
            return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  Future<void> _exportAdjustments({required bool printDocument}) async {
    final repository = _repository;
    if (repository == null || _busy || _loading || _access?.canView != true) {
      return;
    }
    final actor = SupabaseBackend.isInitialized
        ? SupabaseBackend.client.auth.currentUser?.id
        : null;
    final worker = _workerFilter;
    final type = _typeFilter;
    final start = _startFilter;
    final end = _endFilter;
    bool current() =>
        mounted &&
        worker == _workerFilter &&
        type == _typeFilter &&
        start == _startFilter &&
        end == _endFilter &&
        (!SupabaseBackend.isInitialized ||
            (actor != null &&
                actor == SupabaseBackend.client.auth.currentUser?.id));
    setState(() => _busy = true);
    try {
      final access = await repository.loadAccess();
      if (!access.canView || !current()) return;
      final rows = _filterItems(
        await repository.loadAdjustments(workerId: worker),
      );
      String fingerprint(List<PayrollAdjustmentListItem> values) => values
          .map(
            (row) => [
              row.id,
              row.workerName,
              row.label,
              row.direction,
              row.amountYen,
              row.effectiveDate.toIso8601String(),
              row.cancelledAt?.toIso8601String(),
            ].join('|'),
          )
          .join('\n');
      final exportedFingerprint = fingerprint(rows);
      Future<void> recheckExport() async {
        final liveAccess = await repository.loadAccess();
        final liveRows = _filterItems(
          await repository.loadAdjustments(workerId: worker),
        );
        if (!current() ||
            !liveAccess.canView ||
            liveAccess.pageLabel != access.pageLabel ||
            fingerprint(liveRows) != exportedFingerprint) {
          throw StateError('給与調整または権限が変更されました。開き直してください。');
        }
      }

      final font = await PdfGoogleFonts.notoSansJPRegular();
      if (!current()) return;
      final document = pw.Document();
      document.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(base: font),
          build: (context) => [
            CompanyLogoPdf113.text(access.pageLabel, style: const pw.TextStyle(fontSize: 18)),
            pw.SizedBox(height: 12),
            if (rows.isEmpty)
              CompanyLogoPdf113.text('対象の給与調整はありません。')
            else
              pw.TableHelper.fromTextArray(
                headers: ['適用日', '従業員', '項目', '金額', '状態'],
                data: [
                  for (final item in rows)
                    [
                      _date(item.effectiveDate),
                      item.workerName,
                      item.label,
                      _signedYen(
                        item.isAddition ? item.amountYen : -item.amountYen,
                      ),
                      item.isCancelled ? '取消済み' : '',
                    ],
                ],
              ),
          ],
        ),
      );
      final bytes = await document.save();
      if (!current()) return;
      await recheckExport();
      const filename = 'SKO-payroll-adjustments.pdf';
      if (printDocument) {
        await Printing.layoutPdf(
          name: filename,
          onLayout: (_) async {
            await recheckExport();
            if (!current()) throw StateError('Account or filters changed');
            return bytes;
          },
        );
      } else {
        await Printing.sharePdf(bytes: bytes, filename: filename);
      }
    } catch (_) {
      if (mounted && current()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(SkoLanguageController.tr("給与調整を出力できませんでした。"))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final access = _access;
    final pageLabel = featureDisplayLabel(
      access?.pageLabel ?? '給与調整',
      defaultLabel: '給与調整',
    );
    final visibleItems = _visibleItems;
    final activeItems = visibleItems.where((item) => !item.isCancelled);
    final additions = activeItems
        .where((item) => item.isAddition)
        .fold<int>(0, (sum, item) => sum + item.amountYen);
    final deductions = activeItems
        .where((item) => !item.isAddition)
        .fold<int>(0, (sum, item) => sum + item.amountYen);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          pageLabel,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          if (access?.canView == true)
            PopupMenuButton<bool>(
              tooltip: SkoLanguageController.tr("印刷・PDF保存"),
              enabled: !_busy && !_loading,
              icon: const Icon(Icons.print_outlined),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: true,
                  child: Text(SkoLanguageController.tr("印刷")),
                ),
                PopupMenuItem(
                  value: false,
                  child: Text(SkoLanguageController.tr("PDF保存")),
                ),
              ],
              onSelected: (printDocument) =>
                  _exportAdjustments(printDocument: printDocument),
            ),
          if (access?.canRename == true)
            IconButton(
              tooltip: SkoLanguageController.tr("ページ名を変更"),
              onPressed: _busy ? null : _renamePage,
              icon: const Icon(Icons.edit_outlined),
            ),
          SkoNotificationBell(
            companyId: widget.entryAccess?.isOpen == true
                ? widget.entryAccess!.companyId
                : null,
            currentCompany: widget.entryAccess == null
                ? null
                : () => widget.entryAccess?.isOpen == true
                      ? widget.entryAccess!.companyId
                      : null,
          ),
          IconButton(
            tooltip: SkoLanguageController.tr("再読み込み"),
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: access?.canManage == true && !_loading
          ? FloatingActionButton.extended(
              onPressed: _busy ? null : _addAdjustment,
              icon: const Icon(Icons.add),
              label: Text(SkoLanguageController.tr("登録")),
            )
          : null,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorState(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 96),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DropdownButtonFormField<String?>(
                              initialValue: _workerFilter,
                              decoration: InputDecoration(
                                labelText: SkoLanguageController.tr("従業員"),
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text(SkoLanguageController.tr("全員")),
                                ),
                                for (final worker in _workers)
                                  DropdownMenuItem<String?>(
                                    value: worker.id,
                                    child: Text(worker.name),
                                  ),
                              ],
                              onChanged: (value) async {
                                setState(() => _workerFilter = value);
                                await _reloadItems();
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String?>(
                              initialValue: _typeFilter,
                              decoration: InputDecoration(
                                labelText: SkoLanguageController.tr("項目"),
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text(
                                    SkoLanguageController.tr("すべての項目"),
                                  ),
                                ),
                                for (final type in _types)
                                  DropdownMenuItem<String?>(
                                    value: type.id,
                                    child: Text(
                                      '${type.label}（${type.isAddition ? SkoLanguageController.tr("加算") : SkoLanguageController.tr("控除")}）',
                                    ),
                                  ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _typeFilter = value),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _pickPeriod,
                              icon: const Icon(Icons.date_range_outlined),
                              label: Text(
                                _startFilter == null && _endFilter == null
                                    ? SkoLanguageController.tr("期間を指定")
                                    : '${_startFilter == null ? SkoLanguageController.tr("開始なし") : _date(_startFilter!)} ～ '
                                          '${_endFilter == null ? SkoLanguageController.tr("終了なし") : _date(_endFilter!)}',
                              ),
                            ),
                            if (_startFilter != null || _endFilter != null) ...[
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: () => setState(() {
                                  _startFilter = null;
                                  _endFilter = null;
                                }),
                                child: Text(
                                  SkoLanguageController.tr("期間指定を解除"),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _SummaryChip(
                                  label: '加算',
                                  value: _yen(additions),
                                ),
                                _SummaryChip(
                                  label: '控除',
                                  value: _yen(deductions),
                                ),
                                _SummaryChip(
                                  label: '差引',
                                  value: _signedYen(additions - deductions),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (visibleItems.isEmpty)
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Column(
                            children: [
                              Icon(Icons.payments_outlined, size: 48),
                              SizedBox(height: 10),
                              Text(
                                SkoLanguageController.tr("給与調整の登録はまだありません"),
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      for (final item in visibleItems) ...[
                        _AdjustmentCard(
                          item: item,
                          canManage: access?.canManage == true,
                          onEdit: () => _editAdjustment(item),
                          onCancel: () => _cancelAdjustment(item),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              ),
      ),
    );
  }

  Future<void> _pickPeriod() async {
    final now = DateTime.now();
    final initial = DateTimeRange(
      start: _startFilter ?? DateTime(now.year, now.month, 1),
      end: _endFilter ?? now,
    );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: initial,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startFilter = picked.start;
      _endFilter = picked.end;
    });
  }

  Future<void> _editAdjustment(PayrollAdjustmentListItem item) async {
    final repository = _repository;
    if (repository == null || _access?.canManage != true || item.isCancelled) {
      return;
    }

    String? typeId = item.typeId;
    final amount = TextEditingController(text: item.amountYen.toString());
    final note = TextEditingController(text: item.note ?? '');
    var effectiveDate = item.effectiveDate;

    final saved = await _showAdjustmentDialog<bool>(
      fullPage: true,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => TaskPage(
          title: Text(SkoLanguageController.tr("給与調整を修正")),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: typeId,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("項目"),
                    ),
                    items: [
                      for (final type in _types.where((item) => item.isActive))
                        DropdownMenuItem(
                          value: type.id,
                          child: Text(
                            '${type.label}（${type.isAddition ? SkoLanguageController.tr("加算") : SkoLanguageController.tr("控除")}）',
                          ),
                        ),
                    ],
                    onChanged: (value) => setDialogState(() => typeId = value),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amount,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("金額"),
                      suffixText: SkoLanguageController.tr("円"),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(SkoLanguageController.tr("給与明細への反映対象日")),
                    subtitle: Text(
                      SkoLanguageController.trParams(
                        "{value0}（この日を含む給与期間へ反映）",
                        {"value0": _date(effectiveDate)},
                      ),
                    ),
                    trailing: const Icon(Icons.calendar_month_outlined),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: dialogContext,
                        initialDate: effectiveDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() => effectiveDate = picked);
                      }
                    },
                  ),
                  TextField(
                    controller: note,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("備考（任意）"),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(SkoLanguageController.tr("キャンセル")),
            ),
            FilledButton(
              onPressed: () async {
                final parsed = int.tryParse(
                  amount.text.replaceAll(',', '').trim(),
                );
                if (typeId == null || parsed == null || parsed <= 0) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(SkoLanguageController.tr("項目と金額を確認してください")),
                    ),
                  );
                  return;
                }
                try {
                  await repository.updateAdjustment(
                    id: item.id,
                    typeId: typeId!,
                    amountYen: parsed,
                    effectiveDate: effectiveDate,
                    note: note.text,
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        SkoLanguageController.trParams("修正できませんでした: {value0}", {
                          "value0": error,
                        }),
                      ),
                    ),
                  );
                }
              },
              child: Text(SkoLanguageController.tr("修正を保存")),
            ),
          ],
        ),
      ),
    );

    amount.dispose();
    note.dispose();

    if (saved == true) {
      await _reloadItems();
      if (!mounted) return;
      _show('給与調整を修正しました');
    }
  }

  Future<void> _renamePage() async {
    final repository = _repository;
    final access = _access;
    if (repository == null || access == null || !access.canRename) return;

    final controller = TextEditingController(text: access.pageLabel);
    final label = await _showAdjustmentDialog<String>(
      builder: (dialogContext) => TaskPage(
        title: Text(SkoLanguageController.tr("ページ名を変更")),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(
            labelText: SkoLanguageController.tr("表示名"),
            hintText: SkoLanguageController.tr("例：前借り"),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(SkoLanguageController.tr("キャンセル")),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: Text(SkoLanguageController.tr("保存")),
          ),
        ],
      ),
    );
    controller.dispose();

    if (label == null || label.isEmpty) return;
    setState(() => _busy = true);
    try {
      await repository.setPageLabel(label);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("ページ名を変更できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _entryDialog({
    required String title,
    required Widget content,
    required List<Widget> actions,
  }) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.copyWith(
          bodyLarge: theme.textTheme.bodyLarge?.copyWith(fontSize: 16),
          bodyMedium: theme.textTheme.bodyMedium?.copyWith(fontSize: 16),
          labelLarge: theme.textTheme.labelLarge?.copyWith(fontSize: 14),
        ),
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: const OutlineInputBorder(),
          labelStyle: theme.textTheme.bodyMedium?.copyWith(fontSize: 14),
        ),
      ),
      child: TaskPage(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        titleTextStyle: theme.textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: theme.textTheme.bodyMedium?.copyWith(fontSize: 16),
        title: Text(SkoLanguageController.tr(title)),
        content: content,
        actions: actions,
      ),
    );
  }

  Future<void> _addAdjustment() async {
    final repository = _repository;
    final access = _access;
    if (repository == null || access?.canManage != true) return;

    if (widget.partnerDeliveryItemId != null &&
        access?.canImportPartnerAllowance != true) {
      _show(SkoLanguageController.tr('この機能は管理者のみ利用できます'));
      return;
    }

    if (_workers.isEmpty) {
      _show('登録可能な従業員がいません。');
      return;
    }

    final initialWorkerId = widget.initialWorkerId;
    bool eligibleType(PayrollAdjustmentTypeOption item) =>
        item.isActive && (initialWorkerId == null || item.isAddition);
    if (_types.where(eligibleType).isEmpty) {
      if (initialWorkerId != null) {
        _show('給与調整で加算項目を登録してください。');
        return;
      }
      final created = await _addType();
      if (!created || !mounted) return;
    }

    String workerId = initialWorkerId ?? _workerFilter ?? _workers.first.id;
    String? typeId = _types.where(eligibleType).isNotEmpty
        ? _types.where(eligibleType).first.id
        : null;
    final now = DateTime.now();
    DateTime effectiveDate = initialWorkerId == null
        ? await repository.loadLatestStatementPeriodEnd(workerId) ?? now
        : DateTime(now.year, now.month + 1, 0);
    if (!mounted) return;
    final amount = TextEditingController();
    final note = TextEditingController();
    final noteFocus = FocusNode();
    var saving = false;

    final saved = await _showAdjustmentDialog<bool>(
      fullPage: true,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final activeTypes = _types.where(eligibleType).toList();
          if (typeId != null && !activeTypes.any((item) => item.id == typeId)) {
            typeId = activeTypes.isEmpty ? null : activeTypes.first.id;
          }

          return _entryDialog(
            title: SkoLanguageController.trParams('{pageLabel}を登録', {
              'pageLabel': featureDisplayLabel(
                access?.pageLabel ?? '給与調整',
                defaultLabel: '給与調整',
              ),
            }),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(fontSize: 16),
                      initialValue: workerId,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("従業員"),
                      ),
                      items: [
                        for (final worker in _workers)
                          DropdownMenuItem(
                            value: worker.id,
                            child: Text(
                              worker.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: initialWorkerId != null
                          ? null
                          : (value) async {
                              if (value == null) return;
                              final targetDate = await repository
                                  .loadLatestStatementPeriodEnd(value);
                              if (!dialogContext.mounted) return;
                              setDialogState(() {
                                workerId = value;
                                if (targetDate != null) {
                                  effectiveDate = targetDate;
                                }
                              });
                            },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            style: Theme.of(
                              context,
                            ).textTheme.bodyLarge?.copyWith(fontSize: 16),
                            initialValue: typeId,
                            decoration: InputDecoration(
                              labelText: SkoLanguageController.tr("項目"),
                            ),
                            items: [
                              for (final type in activeTypes)
                                DropdownMenuItem(
                                  value: type.id,
                                  child: Text(
                                    '${type.label}（${type.isAddition ? SkoLanguageController.tr("加算") : SkoLanguageController.tr("控除")}）',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (value) =>
                                setDialogState(() => typeId = value),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (initialWorkerId == null)
                          IconButton.outlined(
                            tooltip: '項目追加',
                            onPressed: () async {
                              final created = await _addType();
                              if (!created || !mounted) return;
                              final types = await repository.loadTypes();
                              if (!mounted) return;
                              setState(() => _types = types);
                              setDialogState(() {
                                final active = types
                                    .where((item) => item.isActive)
                                    .toList();
                                if (active.isNotEmpty) {
                                  typeId = active.last.id;
                                }
                              });
                            },
                            icon: const Icon(Icons.add),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amount,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => noteFocus.requestFocus(),
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("金額"),
                        suffixText: SkoLanguageController.tr("円"),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(SkoLanguageController.tr("対象日")),
                      subtitle: Text(_date(effectiveDate)),
                      trailing: const Icon(Icons.calendar_month_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: effectiveDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() => effectiveDate = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        SkoLanguageController.tr("対象日は最新明細の期間末日が初期値です。"),
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: note,
                      focusNode: noteFocus,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => noteFocus.unfocus(),
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("備考（任意）"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: Text(SkoLanguageController.tr("入力完了")),
              ),
              TextButton(
                onPressed: saving
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: Text(SkoLanguageController.tr("キャンセル")),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (saving) return;
                        final parsed = int.tryParse(
                          amount.text.replaceAll(',', '').trim(),
                        );
                        if (typeId == null || parsed == null || parsed <= 0) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                SkoLanguageController.tr("項目と金額を確認してください"),
                              ),
                            ),
                          );
                          return;
                        }

                        setDialogState(() => saving = true);
                        try {
                          final itemId = widget.partnerDeliveryItemId;
                          if (itemId == null) {
                            await repository.createAdjustment(
                              workerId: workerId,
                              typeId: typeId!,
                              amountYen: parsed,
                              effectiveDate: effectiveDate,
                              note: note.text,
                            );
                          } else {
                            await repository.registerPartnerAllowance(
                              itemId: itemId,
                              workerId: workerId,
                              typeId: typeId!,
                              amountYen: parsed,
                              effectiveDate: effectiveDate,
                              note: note.text,
                            );
                          }
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } catch (error) {
                          if (!dialogContext.mounted) return;
                          setDialogState(() => saving = false);
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                SkoLanguageController.trParams(
                                  "登録できませんでした: {value0}",
                                  {"value0": error},
                                ),
                              ),
                            ),
                          );
                        }
                      },
                child: Text(SkoLanguageController.tr("登録")),
              ),
            ],
          );
        },
      ),
    );

    amount.dispose();
    note.dispose();
    noteFocus.dispose();

    if (saved == true) {
      await _reloadItems();
      if (!mounted) return;
      _show('給与調整を登録しました');
    }
  }

  Future<bool> _addType() async {
    final repository = _repository;
    if (repository == null || _access?.canManage != true) return false;

    final label = TextEditingController();
    var direction = 'deduction';

    final saved = await _showAdjustmentDialog<bool>(
      fullPage: true,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => _entryDialog(
          title: '給与調整の項目を追加',
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: label,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    maxLength: 60,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("項目名"),
                      hintText: SkoLanguageController.tr("例：前借り、道具代、交通費"),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'deduction',
                        label: Text(SkoLanguageController.tr("控除")),
                        icon: Icon(Icons.remove_circle_outline),
                      ),
                      ButtonSegment(
                        value: 'addition',
                        label: Text(SkoLanguageController.tr("加算")),
                        icon: Icon(Icons.add_circle_outline),
                      ),
                    ],
                    selected: {direction},
                    onSelectionChanged: (value) =>
                        setDialogState(() => direction = value.first),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: Text(SkoLanguageController.tr("入力完了")),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(SkoLanguageController.tr("キャンセル")),
            ),
            FilledButton(
              onPressed: () async {
                if (label.text.trim().isEmpty) return;
                try {
                  await repository.saveType(
                    label: label.text,
                    direction: direction,
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        SkoLanguageController.trParams(
                          "項目を追加できませんでした: {value0}",
                          {"value0": error},
                        ),
                      ),
                    ),
                  );
                }
              },
              child: Text(SkoLanguageController.tr("追加")),
            ),
          ],
        ),
      ),
    );

    label.dispose();
    if (saved == true) {
      final types = await repository.loadTypes();
      if (mounted) setState(() => _types = types);
      return true;
    }
    return false;
  }

  Future<void> _cancelAdjustment(PayrollAdjustmentListItem item) async {
    final repository = _repository;
    if (repository == null || _access?.canManage != true || item.isCancelled) {
      return;
    }

    final reason = TextEditingController();
    final confirmed = await _showAdjustmentDialog<bool>(
      builder: (dialogContext) => TaskPage(
        title: Text(SkoLanguageController.tr("この登録を取消しますか？")),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${item.workerName} / ${item.label} / ${_yen(item.amountYen)}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reason,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: SkoLanguageController.tr("取消理由（任意）"),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(SkoLanguageController.tr("取消する")),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      reason.dispose();
      return;
    }

    setState(() => _busy = true);
    try {
      await repository.cancelAdjustment(id: item.id, reason: reason.text);
      await _reloadItems();
    } catch (error) {
      if (!mounted) return;
      _show('取消できませんでした: $error');
    } finally {
      reason.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(SkoLanguageController.tr(message))));
  }

  static String _date(DateTime value) =>
      '${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')}';

  static String _yen(int value) {
    final digits = value.abs().toString();
    final groups = <String>[];
    for (var end = digits.length; end > 0; end -= 3) {
      final start = (end - 3).clamp(0, digits.length);
      groups.insert(0, digits.substring(start, end));
    }
    return '¥${groups.join(',')}';
  }

  static String _signedYen(int value) =>
      '${value > 0
          ? '+'
          : value < 0
          ? '-'
          : ''}${_yen(value.abs())}';
}

class _AdjustmentCard extends StatelessWidget {
  const _AdjustmentCard({
    required this.item,
    required this.canManage,
    required this.onEdit,
    required this.onCancel,
  });

  final PayrollAdjustmentListItem item;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final scheme = Theme.of(context).colorScheme;

    return Opacity(
      opacity: item.isCancelled ? 0.55 : 1,
      child: Card(
        child: ListTile(
          leading: CircleAvatar(
            child: Icon(
              item.isAddition
                  ? Icons.add_circle_outline
                  : Icons.remove_circle_outline,
            ),
          ),
          title: Text(
            '${item.workerName}  ${item.label}',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          subtitle: Text(
            [
              _PayrollAdjustmentPageState._date(item.effectiveDate),
              if (item.note?.trim().isNotEmpty == true) item.note!.trim(),
              if (item.isCancelled) SkoLanguageController.tr("取消済み"),
              if (item.cancellationReason?.trim().isNotEmpty == true)
                SkoLanguageController.trParams("理由: {value0}", {
                  "value0": item.cancellationReason!.trim(),
                }),
            ].join(' / '),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${item.isAddition ? '+' : '-'}${_PayrollAdjustmentPageState._yen(item.amountYen)}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: item.isCancelled
                      ? scheme.onSurfaceVariant
                      : item.isAddition
                      ? scheme.primary
                      : scheme.error,
                ),
              ),
              if (canManage && !item.isCancelled)
                PopupMenuButton<String>(
                  tooltip: SkoLanguageController.tr("操作"),
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'cancel') onCancel();
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(SkoLanguageController.tr("修正")),
                    ),
                    PopupMenuItem(
                      value: 'cancel',
                      child: Text(SkoLanguageController.tr("取消")),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Chip(
      label: Text(
        '$label  $value',
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }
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
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            Text(
              SkoLanguageController.tr(message),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(SkoLanguageController.tr("再読み込み")),
            ),
          ],
        ),
      ),
    );
  }
}

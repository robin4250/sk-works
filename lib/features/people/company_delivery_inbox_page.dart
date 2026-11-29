import '../../branding/company_logo113.dart';
import '../../branding/company_logo_pdf113.dart';
import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'company_document_exchange_repository.dart';
import 'partner_employment_contract_page.dart';
import '../payroll/payroll_adjustment_page.dart';
import '../payroll/payroll_adjustment_entry_access60.dart';
import '../auth/secondary_protected_page.dart';
import '../../data/supabase_backend.dart';
import '../shared/pdf_bytes_cache.dart';
import '../shared/resource_registration_card.dart';
import '../shared/pdf_pinch_pages.dart';

class CompanyDeliveryInboxPage extends StatefulWidget {
  const CompanyDeliveryInboxPage({super.key, this.companyId});

  final String? companyId;

  @override
  State<CompanyDeliveryInboxPage> createState() =>
      _CompanyDeliveryInboxPageState();
}

class _CompanyDeliveryInboxPageState extends State<CompanyDeliveryInboxPage> {
  final _repository = CompanyDocumentExchangeRepository.maybeCreate();
  final _noteController = TextEditingController();

  final List<_ReceivedTransferItem> _items = [];
  final Set<String> _selectedKeys = {};
  Map<String, DateTime> _savedState = const {};
  List<Map<String, dynamic>> _incomingConnections = const [];
  bool _loading = true;
  bool _forwarding = false;
  List<Map<String, dynamic>> _transferTargets = const [];
  String? _targetCompanyId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = '会社間データ受渡しを利用できません。';
      });
      return;
    }

    try {
      final valuesTop = await Future.wait([
        repository.listDeliveries(),
        repository.listTransferTargets(),
        repository.loadConnectionInbox(),
        repository.loadSavedDeliveryState(),
      ]);
      final deliveries = valuesTop[0] as List<Map<String, dynamic>>;
      final transferTargets = valuesTop[1] as List<Map<String, dynamic>>;
      final connectionInbox = valuesTop[2] as Map<String, dynamic>;
      final savedState = valuesTop[3] as Map<String, DateTime>;
      final incomingRaw = connectionInbox['incoming'];
      final incomingConnections = incomingRaw is List
          ? incomingRaw
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList(growable: false)
          : const <Map<String, dynamic>>[];
      final received = deliveries
          .where((row) => row['received'] == true)
          .toList(growable: false);

      final loaded = <_ReceivedTransferItem>[];
      for (final delivery in received) {
        final deliveryId = delivery['id']?.toString() ?? '';
        if (deliveryId.isEmpty) continue;

        final values = await Future.wait([
          repository.listDeliveryItems(deliveryId),
          repository.listDeliveryDataItems(deliveryId),
        ]);
        final files = values[0];
        final data = values[1];

        for (final row in files) {
          loaded.add(
            _ReceivedTransferItem.file(
              row,
              deliveryId: deliveryId,
              savedAt: delivery['saved_at']?.toString() ?? '',
              fallbackCompany: delivery['sender_name']?.toString() ?? '協力会社',
            ),
          );
        }
        for (final row in data) {
          loaded.add(
            _ReceivedTransferItem.data(
              row,
              deliveryId: deliveryId,
              savedAt: delivery['saved_at']?.toString() ?? '',
              fallbackCompany: delivery['sender_name']?.toString() ?? '協力会社',
            ),
          );
        }
      }

      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(loaded);
        _selectedKeys.clear();
        _transferTargets = transferTargets;
        _savedState = savedState;
        _incomingConnections = incomingConnections;
        if (_targetCompanyId != null &&
            !transferTargets.any(
              (row) => row['company_id']?.toString() == _targetCompanyId,
            )) {
          _targetCompanyId = null;
        }
        if (_targetCompanyId == null && transferTargets.length == 1) {
          _targetCompanyId = transferTargets.first['company_id']?.toString();
        }
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _openPrintPreview(
    String title,
    List<_ReceivedTransferItem> items,
  ) async {
    if (items.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ReceivedDataPdfPreview(title: title, items: items),
      ),
    );
  }

  Future<void> _saveReceivedItems(Iterable<_ReceivedTransferItem> items) async {
    final repository = _repository;
    if (repository == null) return;
    final keys = items.map((item) => item.key).toList(growable: false);
    if (keys.isEmpty) return;
    await repository.saveDeliveryItems(keys);
    final savedState = await repository.loadSavedDeliveryState();
    if (!mounted) return;
    setState(() => _savedState = savedState);
  }

  Future<void> _openReceivedAttachment(_ReceivedTransferItem item) async {
    final repository = _repository;
    if (repository == null) return;
    await showResourceAttachments(
      context,
      title: item.title,
      attachments: [
        ResourceAttachment(
          label: item.title,
          path: item.attachmentPath,
          reloadOnOpen: true,
          loadBytes: () => repository.downloadDeliveryFile(
            deliveryId: item.deliveryId,
            itemId: item.id,
          ),
        ),
      ],
    );
  }

  Future<void> _openPartnerPayrollAction(
    _ReceivedTransferItem item, {
    bool openContract = false,
  }) async {
    final repository = _repository;
    if (repository == null) return;
    try {
      final workerId = await repository.resolvePartnerAllowanceWorker(item.id);
      if (!mounted) return;
      if (workerId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(SkoLanguageController.tr("この方の給与対象を確認できません。")),
          ),
        );
        return;
      }
      final adjustmentEntry = openContract || !SupabaseBackend.isInitialized
          ? null
          : PayrollAdjustmentEntryAccess(
              SupabaseBackend.client,
              widget.companyId,
            );
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => openContract
              ? PartnerEmploymentContractPage(
                  workerName: item.title,
                  repository: repository,
                  deliveryItemId: item.id,
                )
              : SecondaryProtectedPage(
                  title: '給与調整',
                  entryAccess: adjustmentEntry == null
                      ? null
                      : () => adjustmentEntry,
                  child: PayrollAdjustmentPage(
                    entryAccess: adjustmentEntry,
                    initialWorkerId: workerId,
                    partnerDeliveryItemId: item.id,
                  ),
                ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("給与対象を確認できませんでした。"))),
      );
    }
  }

  Future<void> _showReceivedDetail(_ReceivedTransferItem item) async {
    final alreadySaved = _savedState.containsKey(item.key);
    final shouldSave = await showTaskPage<bool>(
      context: context,
      builder: (dialogContext) => TaskPage(
        title: CompanyLogoText113(
          SkoLanguageController.trParams("{value0}からデータが届いています", {
            "value0": item.originCompany,
          }),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CompanyLogoText113(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            CompanyLogoText113(item.subtitle),
            const SizedBox(height: 12),
            CompanyLogoText113(
              alreadySaved
                  ? SkoLanguageController.tr("このデータは保存済みです。")
                  : SkoLanguageController.tr("保存しますか"),
            ),
            const SizedBox(height: 4),
            CompanyLogoText113(SkoLanguageController.tr("保存先：協力会社 → 出所会社 → データ種別")),
          ],
        ),
        actions: [
          if (alreadySaved && item.isPersonnelDetail)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
                _openPartnerPayrollAction(item);
              },
              child: CompanyLogoText113(SkoLanguageController.tr("追加手当")),
            ),
          if (alreadySaved && item.isPersonnelDetail)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
                _openPartnerPayrollAction(item, openContract: true);
              },
              child: CompanyLogoText113(SkoLanguageController.tr("雇用契約")),
            ),
          if (item.attachmentPath != null)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext, false);
                _openReceivedAttachment(item);
              },
              icon: const Icon(Icons.attach_file),
              label: CompanyLogoText113(SkoLanguageController.tr("添付を開く")),
            ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext, false);
              _openPrintPreview(item.title, [item]);
            },
            icon: const Icon(Icons.print_outlined),
            label: CompanyLogoText113(SkoLanguageController.tr("印刷プレビュー")),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: CompanyLogoText113(
              alreadySaved
                  ? SkoLanguageController.tr('戻る')
                  : SkoLanguageController.tr("あとで"),
            ),
          ),
          if (!alreadySaved)
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: CompanyLogoText113(SkoLanguageController.tr("保存する")),
            ),
        ],
      ),
    );
    if (shouldSave != true) return;
    try {
      await _saveReceivedItems([item]);
      if (!mounted) return;
      final openSaved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: CompanyLogoText113(SkoLanguageController.tr("保存しました")),
          content: CompanyLogoText113(
            SkoLanguageController.trParams("{value0}の協力会社フォルダへ保存しました。", {
              "value0": item.originCompany,
            }),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: CompanyLogoText113(SkoLanguageController.tr("閉じる")),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: CompanyLogoText113(SkoLanguageController.tr("保存したデータを開く")),
            ),
          ],
        ),
      );
      if (openSaved == true && mounted) {
        await _showReceivedDetail(item);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("保存できませんでした: {value0}", {
              "value0": error.toString(),
            }),
          ),
        ),
      );
    }
  }

  Future<void> _saveCompanyFolder(
    String companyName,
    List<_ReceivedTransferItem> items,
  ) async {
    final unsaved = items
        .where((item) => !_savedState.containsKey(item.key))
        .toList();
    if (unsaved.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("{value0}のデータはすべて保存済みです", {
              "value0": companyName,
            }),
          ),
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("会社単位で一括保存")),
        content: CompanyLogoText113(
          SkoLanguageController.trParams(
            "{value0}から受信した{value1}件を協力会社フォルダへ保存します。",
            {"value0": companyName, "value1": unsaved.length.toString()},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: CompanyLogoText113(SkoLanguageController.tr("一括保存")),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _saveReceivedItems(unsaved);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: CompanyLogoText113(
          SkoLanguageController.trParams("{value0}のデータを一括保存しました", {
            "value0": companyName,
          }),
        ),
      ),
    );
  }

  Future<void> _respondConnection(
    Map<String, dynamic> request,
    bool accept,
  ) async {
    final repository = _repository;
    if (repository == null) return;
    final id = request['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final name = request['child_company_name']?.toString() ?? '会社';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: CompanyLogoText113(
          accept
              ? SkoLanguageController.tr("会社接続を承認しますか？")
              : SkoLanguageController.tr("会社接続を拒否しますか？"),
        ),
        content: CompanyLogoText113(name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: CompanyLogoText113(
              accept
                  ? SkoLanguageController.tr("承認する")
                  : SkoLanguageController.tr("拒否する"),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await repository.respondCompanyConnection(connectionId: id, accept: accept);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final grouped = <String, List<_ReceivedTransferItem>>{};
    for (final item in _items) {
      grouped.putIfAbsent(item.originCompany, () => []).add(item);
    }

    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(SkoLanguageController.tr("協力会社")),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("再読み込み"),
            onPressed: _loading ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorState(message: _error!, onRetry: _reload)
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_incomingConnections.isNotEmpty) ...[
                    CompanyLogoText113(
                      SkoLanguageController.tr("要対応"),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final request in _incomingConnections)
                      Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.link_outlined),
                          ),
                          title: CompanyLogoText113(
                            request['child_company_name']?.toString() ??
                                SkoLanguageController.tr("会社"),
                          ),
                          subtitle: CompanyLogoText113(
                            SkoLanguageController.tr("会社接続申請が届いています"),
                          ),
                          trailing: Wrap(
                            children: [
                              IconButton(
                                tooltip: SkoLanguageController.tr("拒否"),
                                onPressed: () =>
                                    _respondConnection(request, false),
                                icon: const Icon(Icons.close),
                              ),
                              IconButton(
                                tooltip: SkoLanguageController.tr("承認"),
                                onPressed: () =>
                                    _respondConnection(request, true),
                                icon: const Icon(Icons.check_circle_outline),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                  CompanyLogoText113(
                    SkoLanguageController.tr(
                      "出所会社ごとに整理しています。受け取った情報は出所を保持したまま上位会社へ再転送できます。",
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (grouped.isEmpty)
                    Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: CompanyLogoText113(SkoLanguageController.tr("受信データはまだありません")),
                      ),
                    )
                  else
                    for (final entry in grouped.entries)
                      Card(
                        child: ExpansionTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.folder_outlined),
                          ),
                          title: CompanyLogoText113(
                            entry.key,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          subtitle: CompanyLogoText113(_companySubtitle(entry.value)),
                          trailing: Wrap(
                            children: [
                              IconButton(
                                tooltip: SkoLanguageController.tr("一覧を印刷"),
                                onPressed: () =>
                                    _openPrintPreview(entry.key, entry.value),
                                icon: const Icon(Icons.print_outlined),
                              ),
                              IconButton(
                                tooltip: SkoLanguageController.tr("会社単位で一括保存"),
                                onPressed: () =>
                                    _saveCompanyFolder(entry.key, entry.value),
                                icon: const Icon(Icons.save_alt_outlined),
                              ),
                            ],
                          ),
                          children: [
                            for (final category
                                in _ReceivedTransferCategory.values)
                              if (entry.value.any(
                                (item) => item.category == category,
                              )) ...[
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    12,
                                    20,
                                    4,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: CompanyLogoText113(
                                      category.label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                                for (final item in entry.value.where(
                                  (item) => item.category == category,
                                ))
                                  CheckboxListTile(
                                    value: _selectedKeys.contains(item.key),
                                    onChanged: (value) {
                                      setState(() {
                                        if (value == true) {
                                          _selectedKeys.add(item.key);
                                        } else {
                                          _selectedKeys.remove(item.key);
                                        }
                                      });
                                    },
                                    title: CompanyLogoText113(
                                      item.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    subtitle: CompanyLogoText113(
                                      _savedState.containsKey(item.key)
                                          ? SkoLanguageController.trParams(
                                              "{value0} / 保存済み",
                                              {"value0": item.subtitle},
                                            )
                                          : item.subtitle,
                                    ),
                                    secondary: IconButton(
                                      tooltip: _savedState.containsKey(item.key)
                                          ? SkoLanguageController.tr(
                                              "保存したデータを開く",
                                            )
                                          : SkoLanguageController.tr("詳細・保存"),
                                      onPressed: () =>
                                          _showReceivedDetail(item),
                                      icon: Icon(
                                        _savedState.containsKey(item.key)
                                            ? Icons.folder_open_outlined
                                            : Icons.download_outlined,
                                      ),
                                    ),
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                  ),
                              ],
                          ],
                        ),
                      ),
                  if (_selectedKeys.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    CompanyLogoText113(
                      SkoLanguageController.tr("上位会社へ再転送"),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _targetCompanyId,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("接続済み親会社"),
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final target in _transferTargets)
                          DropdownMenuItem(
                            value: target['company_id']?.toString(),
                            child: CompanyLogoText113(
                              target['company_name']?.toString() ??
                                  SkoLanguageController.tr("会社"),
                            ),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _targetCompanyId = value),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _noteController,
                      maxLines: 3,
                      maxLength: 2000,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("案内・備考（任意）"),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _targetCompanyId == null || _forwarding
                          ? null
                          : _confirmAndForward,
                      icon: const Icon(Icons.forward_to_inbox_outlined),
                      label: CompanyLogoText113(
                        SkoLanguageController.trParams(
                          "内容を確認して再転送（{value0}件）",
                          {"value0": _selectedKeys.length},
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Future<void> _confirmAndForward() async {
    final repository = _repository;
    final targetId = _targetCompanyId;
    if (repository == null || targetId == null) return;
    final targetRow = _transferTargets.where(
      (row) => row['company_id']?.toString() == targetId,
    );
    if (targetRow.isEmpty) return;
    final target = targetRow.first['company_name']?.toString() ?? '選択した会社';

    final selected = _items
        .where((item) => _selectedKeys.contains(item.key))
        .toList(growable: false);
    if (selected.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("再転送の最終確認")),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyLogoText113(
                SkoLanguageController.trParams("送信先: {value0}", {
                  "value0": target,
                }),
              ),
              CompanyLogoText113(
                SkoLanguageController.trParams("対象: {value0}件", {
                  "value0": selected.length,
                }),
              ),
              const SizedBox(height: 10),
              for (final item in selected)
                CompanyLogoText113(
                  SkoLanguageController.trParams("・{value0}", {
                    "value0": item.title,
                  }),
                ),
              const SizedBox(height: 12),
              CompanyLogoText113(SkoLanguageController.tr("元の出所会社と転送経路を保持したまま送信します。")),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: CompanyLogoText113(SkoLanguageController.tr("この内容で再転送")),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _forwarding = true);
    try {
      await repository.sendConnected(
        requestId: _newRequestId(),
        targetCompanyId: targetId,
        items: [
          for (final item in selected)
            {
              'id': item.id,
              'kind': item.isStructured ? 'received_data' : 'received',
            },
        ],
        note: _noteController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("{value0}へ再転送しました", {
              "value0": target,
            }),
          ),
        ),
      );
      _noteController.clear();
      setState(() {
        _selectedKeys.clear();
      });
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("再転送できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _forwarding = false);
    }
  }

  String _companySubtitle(List<_ReceivedTransferItem> items) {
    final saved =
        items
            .map((item) => _savedState[item.key])
            .whereType<DateTime>()
            .toList()
          ..sort();
    if (saved.isEmpty) return items.length.toString() + '件';
    final latest = saved.last;
    String two(int n) => n.toString().padLeft(2, '0');
    return items.length.toString() +
        '件 / 最終データ保存日 ' +
        latest.year.toString() +
        '/' +
        two(latest.month) +
        '/' +
        two(latest.day);
  }

  void _reload() {
    setState(() => _loading = true);
    _load();
  }

  String _newRequestId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

enum _ReceivedTransferCategory {
  personnel('社員'),
  qualifications('資格'),
  workerDocuments('必要書類'),
  companyDocuments('会社提出書類'),
  signatures('サイン一覧');

  const _ReceivedTransferCategory(this.label);

  final String label;
}

class _ReceivedTransferItem {
  const _ReceivedTransferItem({
    required this.id,
    required this.deliveryId,
    required this.savedAt,
    required this.isStructured,
    required this.category,
    required this.originCompany,
    required this.title,
    required this.subtitle,
    this.attachmentPath,
    this.isPersonnelDetail = false,
  });

  final String id;
  final String deliveryId;
  final String savedAt;
  final bool isStructured;
  final _ReceivedTransferCategory category;
  final String originCompany;
  final String title;
  final String subtitle;
  final String? attachmentPath;
  final bool isPersonnelDetail;

  String get key => '${isStructured ? 'data' : 'file'}:$id';

  factory _ReceivedTransferItem.file(
    Map<String, dynamic> row, {
    required String deliveryId,
    required String savedAt,
    required String fallbackCompany,
  }) {
    final path = _companyPath(row['company_path']);
    final bucket = row['bucket']?.toString() ?? '';
    final category = switch (bucket) {
      'qualification-certificates' => _ReceivedTransferCategory.qualifications,
      'worker-documents' => _ReceivedTransferCategory.workerDocuments,
      'company-required-documents' ||
      'partner-archive-documents' => _ReceivedTransferCategory.companyDocuments,
      _ => _ReceivedTransferCategory.companyDocuments,
    };
    return _ReceivedTransferItem(
      id: row['id']?.toString() ?? '',
      deliveryId: deliveryId,
      savedAt: savedAt,
      isStructured: false,
      attachmentPath: switch (bucket) {
        'company-required-documents' ||
        'partner-archive-documents' ||
        'qualification-certificates' ||
        'worker-documents' => row['path']?.toString(),
        _ => null,
      },
      category: category,
      originCompany: _origin(path, fallbackCompany),
      title: row['name']?.toString() ?? '書類',
      subtitle: [
        '書類',
        if (path.isNotEmpty) '経路 ${path.join(' → ')}',
      ].join(' / '),
    );
  }

  factory _ReceivedTransferItem.data(
    Map<String, dynamic> row, {
    required String deliveryId,
    required String savedAt,
    required String fallbackCompany,
  }) {
    final path = _companyPath(row['company_path']);
    final payload = row['payload'] is Map
        ? Map<String, dynamic>.from(row['payload'] as Map)
        : <String, dynamic>{};
    final kind = row['payload_kind']?.toString() ?? 'data';
    final title = switch (kind) {
      'personnel' ||
      'personnel_detail' => payload['name']?.toString() ?? '社員情報',
      'qualification' =>
        '${payload['worker_name']?.toString() ?? ''} / ${payload['qualification_name']?.toString() ?? '資格'}',
      'signature' =>
        (payload['report_date']?.toString() ?? '') +
            ' / ' +
            (payload['site_name']?.toString() ?? '現場') +
            ' / ' +
            (payload['signer_name']?.toString() ?? 'サイン'),
      _ => '受信データ',
    };
    final category = switch (kind) {
      'personnel' || 'personnel_detail' => _ReceivedTransferCategory.personnel,
      'qualification' => _ReceivedTransferCategory.qualifications,
      'signature' => _ReceivedTransferCategory.signatures,
      _ => _ReceivedTransferCategory.personnel,
    };
    return _ReceivedTransferItem(
      id: row['id']?.toString() ?? '',
      deliveryId: deliveryId,
      savedAt: savedAt,
      isStructured: true,
      isPersonnelDetail: kind == 'personnel_detail',
      category: category,
      originCompany: _origin(path, fallbackCompany),
      title: title,
      subtitle: [
        kind == 'personnel' || kind == 'personnel_detail'
            ? '社員情報'
            : kind == 'qualification'
            ? '資格'
            : kind,
        if (path.isNotEmpty) '経路 ${path.join(' → ')}',
      ].join(' / '),
    );
  }

  static List<String> _companyPath(Object? value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList(growable: false);
  }

  static String _origin(List<String> path, String fallback) {
    if (path.isEmpty) return fallback;
    return path.last;
  }
}

class _ReceivedDataPdfPreview extends StatefulWidget {
  const _ReceivedDataPdfPreview({required this.title, required this.items});

  final String title;
  final List<_ReceivedTransferItem> items;

  @override
  State<_ReceivedDataPdfPreview> createState() =>
      _ReceivedDataPdfPreviewState();
}

class _ReceivedDataPdfPreviewState extends State<_ReceivedDataPdfPreview> {
  final _pdfBytes = PdfBytesCache();

  @override
  void didUpdateWidget(covariant _ReceivedDataPdfPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title || oldWidget.items != widget.items) {
      _pdfBytes.invalidate();
    }
  }

  Future<Uint8List> _buildPreviewPdf(PdfPageFormat _) =>
      _pdfBytes.get(_buildPdf);

  Future<Uint8List> _buildPdf() async {
    await CompanyLogo113.ensureLoaded();
    final regular = await PdfGoogleFonts.notoSansJPRegular();
    final bold = await PdfGoogleFonts.notoSansJPBold();
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(14 * PdfPageFormat.mm),
        build: (_) => [
          CompanyLogoPdf113.text(
            widget.title,
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          for (final item in widget.items)
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 7),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  CompanyLogoPdf113.text(
                    item.title,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  CompanyLogoPdf113.text(item.category.label + ' / ' + item.originCompany),
                  if (item.subtitle.isNotEmpty) CompanyLogoPdf113.text(item.subtitle),
                ],
              ),
            ),
        ],
      ),
    );
    return document.save();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: CompanyLogoText113(SkoLanguageController.tr("印刷プレビュー"))),
      body: PdfPreview.builder(
        pagesBuilder: (_, pages) => PdfPinchPages(pages: pages),
        build: _buildPreviewPdf,
        canChangePageFormat: false,
        canChangeOrientation: false,
        allowPrinting: true,
        allowSharing: true,
        pdfFileName: widget.title + '.pdf',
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
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            CompanyLogoText113(
              SkoLanguageController.trError(message),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: CompanyLogoText113(SkoLanguageController.tr("再試行")),
            ),
          ],
        ),
      ),
    );
  }
}

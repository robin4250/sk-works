import 'document_creation_new_company115.dart';
import 'trade_document_card_page.dart';
import '../document_warehouse/document_warehouse_page87.dart';
import '../document_warehouse/document_warehouse_transport87.dart';
import '../../data/supabase_backend.dart';
import 'document_creation_party_page86.dart';
import '../../international/language_controller.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import 'standalone_trade_document_operation_gate.dart';
import 'standalone_trade_document_page.dart';
import 'trade_documents_hub_contract.dart';
import 'trade_documents_hub_repository.dart';

class TradeDocumentsHubPage extends StatefulWidget {
  const TradeDocumentsHubPage({
    super.key,
    this.repositoryOverride,
    this.generatorBuilder,
  });
  @visibleForTesting
  final TradeDocumentsHubRepository? repositoryOverride;
  @visibleForTesting
  final Widget Function(
    TradeDocumentsHubParty,
    bool,
    StandaloneTradeDocumentOperationGate,
  )?
  generatorBuilder;
  @override
  State<TradeDocumentsHubPage> createState() => _TradeDocumentsHubPageState();
}

class _TradeDocumentsHubPageState extends State<TradeDocumentsHubPage> {
  TradeDocumentsHubRepository? _repository;
  TradeDocumentsHubSnapshot? _value;
  TradeDocumentsOperationLease? _activeLease;
  bool _loading = true, _opening = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _repository =
        widget.repositoryOverride ?? TradeDocumentsHubRepository.maybeCreate();
    _repository?.addListener(_scopeChanged);
    _load();
  }

  void _scopeChanged() {
    try {
      _repository?.requireCurrent();
      if (mounted) {
        setState(() => _value = _repository?.snapshot);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _value = null;
          _error = '注文・請書を開き直してください。';
        });
      }
    }
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = 'ログイン状態を確認してください。';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final value = await repository.load();
      if (mounted) {
        setState(() {
          _value = value;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _value = null;
          _loading = false;
          _error = '注文・請書の権限・機能設定を確認できません。再読み込みしてください。';
        });
      }
    }
  }

  Future<void> _warehouse() async {
    final repository = _repository;
    final company = _value?.companyId;
    if (repository == null || company == null || _opening) return;
    repository.requireCurrent();
    final transport = DocumentWarehouseTransport87(
      SupabaseBackend.client,
      companyId: company,
      currentCompany: () => repository.snapshot?.companyId,
    );
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DocumentWarehousePage87(
            repository: transport,
            companyId: company,
          ),
        ),
      );
    } finally {
      transport.dispose();
    }
  }

  Future<void> _open(bool acceptance) async {
    if (_opening || _loading) {
      return;
    }
    final repository = _repository;
    if (repository == null) {
      return;
    }
    setState(() => _opening = true);
    TradeDocumentsOperationLease? lease;
    try {
      final value = await repository.load();
      if (!mounted) {
        return;
      }
      if (!value.availability.enabled) {
        throw StateError('機能はOFFです。');
      }
      final parties = value.parties
          .where((p) => p.permits(acceptance))
          .toList();
      final party = await Navigator.of(context).push<TradeDocumentsHubParty>(
        MaterialPageRoute(
          builder: (_) => DocumentCreationPartyPage86<TradeDocumentsHubParty>(
            documentTitle: acceptance
                ? SkoLanguageController.tr('請書を作成')
                : SkoLanguageController.tr('注文書を作成'),
            choices: [
              for (final party in parties)
                DocumentCreationPartyChoice86(
                  id: party.id,
                  name: party.name,
                  value: party,
                ),
            ],
            onCreateNewCompany: () async {
              final details = await enterDocumentCompany115(
                context,
                requireScope: repository.requireCurrent,
              );
              if (details == null) return null;
              return TradeDocumentsHubParty(
                id: '',
                name: details['name']!,
                role: acceptance ? 'customer' : 'subcontractor',
                documentOnlyParty: details,
              );
            },
            scopeChanges: repository,
            requireScope: repository.requireCurrent,
          ),
        ),
      );
      if (!mounted || party == null) {
        return;
      }
      final activeLease = TradeDocumentsOperationLease(
        repository: repository,
        companyId: value.companyId,
        tradeCompanyId: party.id,
        acceptance: acceptance,
        documentOnly: party.documentOnlyParty != null,
      );
      lease = activeLease;
      _activeLease = activeLease;
      await activeLease.refresh();
      if (!mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              widget.generatorBuilder?.call(party, acceptance, activeLease) ??
              StandaloneTradeDocumentPage(
                tradeCompanyId: party.id,
                acceptance: acceptance,
                documentOnlyParty: party.documentOnlyParty,
                operationGate: activeLease,
              ),
        ),
      );
      if (mounted) {
        await _load();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = '生成を開始できません。機能設定・権限・登録会社を確認してください。');
      }
    } finally {
      lease?.dispose();
      if (identical(_activeLease, lease)) _activeLease = null;
      if (mounted) {
        setState(() => _opening = false);
      }
    }
  }

  @override
  void dispose() {
    // A root navigation/auth reset may dispose this route while a pushed editor
    // is still awaited; do not leave its refresh timer alive until the next tick.
    _activeLease?.dispose();
    _activeLease = null;
    _repository?.removeListener(_scopeChanged);
    _repository?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final value = _value;
    final enabled = value?.availability.enabled == true;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          SkoLanguageController.isEnglish ? 'Document creation' : '書類制作',
        ),
        actions: [
          IconButton(
            onPressed: _loading || _opening ? null : _load,
            tooltip: SkoLanguageController.tr("再読み込み"),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  FilledButton.icon(
                    key: const Key('new-document-warehouse'),
                    onPressed: value == null || _opening ? null : _warehouse,
                    icon: const Icon(Icons.folder_copy_outlined),
                    label: Text(
                      SkoLanguageController.isEnglish
                          ? 'Template warehouse'
                          : '書類倉庫（ひな型）',
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: value == null || _opening
                        ? null
                        : () {
                            _repository!.requireCurrent();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TradeDocumentCardPage(
                                  companyId: value.companyId,
                                ),
                              ),
                            );
                          },
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: Text(
                      SkoLanguageController.isEnglish
                          ? 'Created documents'
                          : '作成済み書類',
                    ),
                  ),
                  Text(
                    SkoLanguageController.isEnglish
                        ? 'Existing orders and acknowledgements'
                        : '既存の注文書・請書',
                  ),
                  const DocumentCreationFlowIntro86(),
                  const SizedBox(height: 16),
                  Text(
                    value == null || !value.availability.supported
                        ? SkoLanguageController.tr("利用設定を確認できません（新規生成は停止）")
                        : value.availability.enabled
                        ? SkoLanguageController.tr("マスター設定：ON")
                        : SkoLanguageController.tr("マスター設定：OFF"),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (value?.availability.supported != true)
                    Text(
                      SkoLanguageController.tr(
                        "注文・請書の接続を準備中です。保存済み書類は既存の一覧から確認できます。",
                      ),
                    ),
                  if (_error != null) Text(SkoLanguageController.tr(_error!)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('trade-hub-order'),
                    onPressed: enabled && !_opening ? () => _open(false) : null,
                    icon: const Icon(Icons.description_outlined),
                    label: Text(SkoLanguageController.tr("注文書生成")),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('trade-hub-acceptance'),
                    onPressed: enabled && !_opening ? () => _open(true) : null,
                    icon: const Icon(Icons.task_alt),
                    label: Text(SkoLanguageController.tr("請書生成")),
                  ),
                ],
              ),
      ),
    );
  }
}

/// A failed refresh or expiry retires this operation permanently. It cannot be
/// re-enabled by navigating back or switching a local boolean.
class TradeDocumentsOperationLease extends ChangeNotifier
    implements StandaloneTradeDocumentOperationGate {
  TradeDocumentsOperationLease({
    required this.repository,
    required this.companyId,
    required this.tradeCompanyId,
    required this.acceptance,
    this.documentOnly = false,
    Stopwatch? stopwatch,
  }) : _freshness = stopwatch ?? Stopwatch() {
    repository.addListener(_changed);
  }
  final TradeDocumentsHubRepository repository;
  final bool documentOnly;
  @override
  final String companyId, tradeCompanyId;
  @override
  final bool acceptance;
  bool _retired = false, _disposed = false;
  final Stopwatch _freshness;
  Timer? _timer;
  Future<void>? _refreshing;
  bool get _expired =>
      _freshness.isRunning && _freshness.elapsed >= const Duration(seconds: 15);
  void _retire() {
    if (!_retired && !_disposed) {
      _retired = true;
      _timer?.cancel();
      _freshness.stop();
      notifyListeners();
    }
  }

  void _changed() {
    try {
      repository.requireOperation(
        companyId,
        tradeCompanyId,
        acceptance,
        documentOnly: documentOnly,
      );
    } catch (_) {
      _retire();
    }
  }

  @override
  void requireCurrent() {
    if (_retired || _disposed || !_freshness.isRunning || _expired) {
      _retire();
      throw StateError('注文・請書の確認期限が切れました。開き直してください。');
    }
    repository.requireOperation(
      companyId,
      tradeCompanyId,
      acceptance,
      documentOnly: documentOnly,
    );
  }

  @override
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  Future<void> _refresh() async {
    if (_retired || _disposed || _expired) {
      _retire();
      throw StateError('注文・請書を開き直してください。');
    }
    try {
      await repository.refreshOperation(
        companyId,
        tradeCompanyId,
        acceptance,
        documentOnly: documentOnly,
      );
      if (_retired || _disposed || _expired) {
        throw StateError('注文・請書を開き直してください。');
      }
      _freshness
        ..reset()
        ..start();
      _timer ??= Timer.periodic(const Duration(seconds: 5), (_) {
        unawaited(
          refresh().catchError((Object _) {
            _retire();
          }),
        );
      });
      requireCurrent();
    } catch (_) {
      _retire();
      rethrow;
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _retired = true;
    _timer?.cancel();
    _freshness.stop();
    repository.removeListener(_changed);
    super.dispose();
  }
}

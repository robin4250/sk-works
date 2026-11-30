import 'document_creation_new_company115.dart';
import '../document_warehouse/document_warehouse_page87.dart';
import '../document_warehouse/document_warehouse_transport87.dart';
import 'document_creation_party_page86.dart';

import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import 'trade_document_card_repository.dart';
import 'trade_document_form_renderer.dart';
import 'trade_document_output_page.dart';
import 'trade_document_attachment_editor_page.dart';
import 'standalone_trade_document_page.dart';

class TradeDocumentCardPage extends StatefulWidget {
  const TradeDocumentCardPage({
    super.key,
    required this.companyId,
    this.repositoryOverride,
  });
  final String companyId;
  final TradeDocumentCardRepository? repositoryOverride;
  @override
  State<TradeDocumentCardPage> createState() => _CardState();
}

class _CardState extends State<TradeDocumentCardPage> {
  TradeDocumentCardRepository? _repo;
  bool _busy = true;
  String? _error;
  String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void initState() {
    super.initState();
    _repo =
        widget.repositoryOverride ??
        (SupabaseBackend.isInitialized
            ? TradeDocumentCardRepository(
                SupabaseBackend.client,
                widget.companyId,
              )
            : null);
    _repo?.addListener(_changed);
    _load();
  }

  void _changed() {
    if (!mounted) return;
    try {
      _repo?.requireCurrent();
    } catch (_) {
      _error = t(
        '書類の権限が変更されました。開き直してください。',
        'Document access changed. Reopen this page.',
      );
    }
    setState(() {});
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_repo == null) throw StateError('Session unavailable');
      await _repo!.load();
    } catch (_) {
      if (mounted) {
        _error = t(
          '書類の権限を確認できません。開き直してください。',
          'Document access could not be verified. Reopen this page.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(Map<String, dynamic> row) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final repo = _repo!,
          value = await repo.copy(row),
          payload = Map<String, dynamic>.from(value['payload'] as Map);
      final bytes = await TradeDocumentFormRenderer.canonical(payload);
      await repo.verifyCopy(row, value);
      repo.requireCurrent();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => TradeDocumentOutputPage(
            payload: payload,
            canonicalBytes: bytes,
            requireScope: repo.requireCurrent,
            scopeChanges: repo,
            refreshScope: () => repo.verifyCopy(row, value),
            archived: value['archived'] == true,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        _error = t(
          '原本を確認できません。開き直してください。',
          'The saved original could not be verified. Reopen this page.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(Map<String, dynamic> row) async {
    try {
      final repo = _repo!;
      await repo.refresh();
      repo.requireCurrent();
      if (!repo.canEdit || !mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => TradeDocumentAttachmentEditorPage(
            companyId: repo.companyId,
            subjectKind: row['subject_kind'] as String,
            subjectId: row['subject_id'] as String,
            sourceRevision: row['source_revision'] as String,
          ),
        ),
      );
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            '編集権限を確認できません。開き直してください。',
            'Editing permission could not be verified. Reopen this page.',
          ),
        );
      }
    }
  }

  Future<void> _generate(bool acceptance) async {
    if (_busy) return;
    setState(() => _busy = true);
    final repo = _repo!;
    TradeDocumentCardGenerationLease? lease;
    try {
      await repo.load();
      if (!mounted || !repo.canGenerate) return;
      final rows = repo.parties.where(
        (p) =>
            (acceptance
                    ? const {'customer', 'both'}
                    : const {'subcontractor', 'both'})
                .contains(p['trade_role']),
      );
      final party = await Navigator.of(context).push<Map<String, dynamic>>(
        MaterialPageRoute(
          builder: (_) => DocumentCreationPartyPage86<Map<String, dynamic>>(
            documentTitle: acceptance
                ? t('請書を作成', 'Create an acceptance')
                : t('注文書を作成', 'Create an order'),
            choices: [
              for (final p in rows)
                DocumentCreationPartyChoice86(
                  id: p['id'] as String,
                  name: p['name'] as String,
                  value: p,
                ),
            ],
            onCreateNewCompany: () async {
              final details = await enterDocumentCompany115(
                context,
                requireScope: repo.requireCurrent,
              );
              if (details == null) return null;
              return <String, dynamic>{
                'id': '',
                'name': details['name'],
                'document_only_party': details,
              };
            },
            scopeChanges: repo,
            requireScope: repo.requireCurrent,
          ),
        ),
      );
      if (party == null || !mounted) return;
      final active = TradeDocumentCardGenerationLease(
        repo,
        party['id'] as String,
        acceptance,
        documentOnly: party['document_only_party'] != null,
      );
      lease = active;
      await active.refresh();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => StandaloneTradeDocumentPage(
            tradeCompanyId: party['id'] as String,
            acceptance: acceptance,
            documentOnlyParty:
                party['document_only_party'] as Map<String, String>?,
            operationGate: active,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            '生成権限・機能設定を確認してください。',
            'Check document creation permission and feature settings.',
          ),
        );
      }
    } finally {
      lease?.dispose();
      if (mounted) await _load();
    }
  }

  Future<void> _warehouse87() async {
    if (_busy || _repo == null) return;
    _repo!.requireCurrent();
    final transport = DocumentWarehouseTransport87(
      SupabaseBackend.client,
      companyId: widget.companyId,
      currentCompany: () => widget.companyId,
    );
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DocumentWarehousePage87(
            repository: transport,
            companyId: widget.companyId,
          ),
        ),
      );
    } finally {
      transport.dispose();
    }
  }

  @override
  void dispose() {
    _repo?.removeListener(_changed);
    _repo?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('書類制作', 'Document creation')),
        actions: [
          IconButton(
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_error != null) Text(_error!),
            OutlinedButton.icon(
              onPressed: _busy || _error != null ? null : _warehouse87,
              icon: const Icon(Icons.folder_copy_outlined),
              label: Text(t('書類倉庫（ひな型）', 'Template warehouse')),
            ),
            const SizedBox(height: 16),
            Text(t('既存の注文書・請書', 'Existing orders and acknowledgements')),
            const DocumentCreationFlowIntro86(),
            if (repo?.canEdit == true && repo?.canGenerate == true) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : () => _generate(false),
                icon: const Icon(Icons.description_outlined),
                label: Text(t('注文書を作成', 'Create an order')),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _busy ? null : () => _generate(true),
                icon: const Icon(Icons.task_alt),
                label: Text(t('請書を作成', 'Create an acceptance')),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              t('保存済みの原本', 'Saved originals'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (!_busy && (repo?.saved.isEmpty ?? true))
              Text(t('保存済みの書類はありません。', 'No saved documents.')),
            for (final row in repo?.saved ?? <Map<String, dynamic>>[])
              ListTile(
                title: Text('${row['counterparty_name']} · ${row['month']}'),
                subtitle: Text(
                  '${row['subject_kind'] == 'invoice' ? t('請書', 'Acceptance') : t('注文書', 'Order')} · v${row['version']}${row['archived'] == true ? t(' · 旧版', ' · Archived') : ''}',
                ),
                trailing: const Icon(Icons.picture_as_pdf),
                onTap: _busy ? null : () => _open(row),
              ),
            if (repo?.canEdit == true) ...[
              const Divider(),
              Text(
                t('月次書類の作成・編集', 'Create or edit monthly documents'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final row in repo!.sources)
                ListTile(
                  title: Text('${row['counterparty_name']} · ${row['month']}'),
                  subtitle: Text(
                    row['subject_kind'] == 'invoice'
                        ? t('請書', 'Acceptance')
                        : t('注文書', 'Order'),
                  ),
                  enabled:
                      !_busy && row['locked'] != true && row['blocked'] != true,
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _edit(row),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

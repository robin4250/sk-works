import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../international/language_controller.dart';
import '../shared/pdf_pinch_pages.dart';
import 'site_order_outgoing_compose_page.dart';
import 'site_order_outgoing_entry_page.dart';
import 'site_order_outgoing_journal.dart';
import 'site_order_saved_context64.dart';
import 'site_order_workflow_repository.dart';

String _t(String value) => SkoLanguageController.tr(value);

class SiteOrderSavedOrdersPage64 extends StatefulWidget {
  const SiteOrderSavedOrdersPage64({
    super.key,
    required this.api,
    required this.siteId,
    this.previewBuilder,
  });
  final SiteOrderWorkflowApi api;
  final String siteId;
  final Widget Function(Uint8List)? previewBuilder;
  @override
  State<SiteOrderSavedOrdersPage64> createState() => _SavedOrdersState64();
}

class _SavedOrdersState64 extends State<SiteOrderSavedOrdersPage64> {
  final _rows = <Map<String, dynamic>>[];
  bool _busy = true, _more = false, _retired = false;
  String? _error;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    widget.api.addListener(_changed);
    _load();
  }

  void _changed() {
    if (!mounted) return;
    if (widget.api.invalidated) {
      _retired = true;
      _rows.clear();
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant SiteOrderSavedOrdersPage64 old) {
    super.didUpdateWidget(old);
    if (old.api != widget.api || old.siteId != widget.siteId) {
      _retired = true;
      _generation++;
      _rows.clear();
    }
  }

  Future<void> _load({bool more = false}) async {
    if (_retired) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.verify();
      if (!await widget.api.canManageSavedOrders64()) {
        throw StateError('保存した注文書の変更権限を確認してください。');
      }
      final last = more && _rows.isNotEmpty ? _rows.last : null;
      final rows = await widget.api.savedOrders64(
        widget.siteId,
        before: last?['created_at'] as String?,
        beforeId: last?['order_id'] as String?,
      );
      widget.api.requireCurrent();
      if (!mounted || generation != _generation || _retired) return;
      if (more &&
          rows.any((r) => _rows.any((old) => old['order_id'] == r['order_id']))) {
        throw StateError('一覧を更新してください。');
      }
      setState(() {
        if (!more) _rows.clear();
        _rows.addAll(rows);
        _more = rows.length == 50;
      });
    } catch (_) {
      if (mounted && !_retired) {
        setState(() {
          _rows.clear();
          _more = false;
          _error = '保存した注文書を確認できません。更新して確認してください。';
        });
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _open(Map<String, dynamic> row) async {
    if (_busy || _retired || widget.api.invalidated) return;
    setState(() => _busy = true);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SiteOrderSavedOrderPage64(
          api: widget.api,
          orderId: row['order_id'] as String,
          previewBuilder: widget.previewBuilder,
        ),
      ),
    );
    if (mounted && !_retired) await _load();
  }

  @override
  void dispose() {
    _generation++;
    widget.api.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('保存した注文書')),
        actions: [
          IconButton(
            tooltip: _t('更新'),
            onPressed: _busy || _retired ? null : () => _load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _retired || widget.api.invalidated
          ? Center(child: Text(_t('ログイン・会社の状態が変わりました。開き直してください。')))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_busy) const LinearProgressIndicator(),
                Text(_t('未送信の原本も、ここから確認・編集・削除できます。')),
                const SizedBox(height: 12),
                if (_error != null) Text(_t(_error!)),
                if (!_busy && _rows.isEmpty && _error == null)
                  Text(_t('保存した注文書はありません。')),
                for (final row in _rows)
                  Card(
                    child: ListTile(
                      title: Text(row['work_name'] as String),
                      subtitle: Text(
                        '${_t(row['sharing_state'] == 'recipient_stored' ? '送信済み' : '未送信')} · ${_t('版')} ${row['expected_revision']}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _busy ? null : () => _open(row),
                    ),
                  ),
                if (_more)
                  TextButton(
                    onPressed: _busy ? null : () => _load(more: true),
                    child: Text(_t('さらに読み込む')),
                  ),
              ],
            ),
    );
  }
}

class SiteOrderSavedOrderPage64 extends StatefulWidget {
  const SiteOrderSavedOrderPage64({
    super.key,
    required this.api,
    required this.orderId,
    this.previewBuilder,
    this.inputBuilder,
  });
  final SiteOrderWorkflowApi api;
  final String orderId;
  final Widget Function(Uint8List)? previewBuilder;
  @visibleForTesting
  final Widget Function(SiteOrderSavedContext64)? inputBuilder;
  @override
  State<SiteOrderSavedOrderPage64> createState() => _SavedOrderState64();
}

class _SavedOrderState64 extends State<SiteOrderSavedOrderPage64>
    with WidgetsBindingObserver {
  SiteOrderSavedContext64? _saved;
  SiteOrderReviewedInput? _edited;
  Map<String, dynamic>? _pending;
  bool _busy = true, _retired = false, _prompting = false;
  String? _message;
  final _scope = ValueNotifier<int>(0);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.api.addListener(_changed);
    _load();
  }

  void _changed() {
    if (widget.api.invalidated) _retire();
  }

  void _retire() {
    if (_retired) return;
    _retired = true;
    _saved = null;
    _edited = null;
    _scope.value++;
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _retire();
  }

  @override
  void didUpdateWidget(covariant SiteOrderSavedOrderPage64 old) {
    super.didUpdateWidget(old);
    if (old.api != widget.api || old.orderId != widget.orderId) _retire();
  }

  void _require() {
    if (_retired) throw StateError('画面を開き直してください。');
    widget.api.requireCurrent();
  }

  Future<void> _load() async {
    if (_retired) return;
    setState(() => _busy = true);
    try {
      final pending = await widget.api.pendingSavedOrderChange64(
        widget.orderId,
      );
      final saved = await widget.api.savedOrderContext64(widget.orderId);
      _require();
      if (!mounted) return;
      setState(() {
        _saved = saved;
        _pending = pending;
      });
    } catch (_) {
      if (mounted && !_retired) {
        setState(() {
          _saved = null;
          _edited = null;
          _message = '保存状態を確認できません。開き直してください。';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit() async {
    final saved = _saved;
    if (saved == null || _busy || _pending != null || !saved.canEdit) return;
    setState(() => _busy = true);
    try {
      final input = await Navigator.push<SiteOrderReviewedInput>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              widget.inputBuilder?.call(saved) ??
              SiteOrderOutgoingEntryPage(
                api: widget.api,
                siteId: saved.siteId,
                issueDate: DateTime.now().toIso8601String().substring(0, 10),
                savedBodySeed: saved.body,
                initialTradeId: saved.tradeId,
                lockTradeSelection: true,
                previewBuilder: widget.previewBuilder,
              ),
        ),
      );
      _require();
      if (!mounted || input == null) return;
      setState(() {
        _edited = input;
        _message = '変更内容を保存すると、新しい版を確認できます。まだ送信されません。';
      });
    } catch (_) {
      if (mounted && !_retired) {
        setState(() => _message = '変更内容を確認できません。保存状態を確認してください。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _previewPrepared(SiteOrderReviewedInput input) async {
    _require();
    if (!mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SiteOrderOutgoingComposePage(
          api: widget.api,
          siteId: input.pending.siteId,
          issueDate: input.body['issue_date'] as String,
          initialPrepared: input,
          previewBuilder: widget.previewBuilder,
        ),
      ),
    );
    if (mounted && !_retired) {
      _edited = null;
      await _load();
    }
  }

  Future<void> _save() async {
    final saved = _saved, input = _edited;
    if (saved == null || input == null || _busy || _pending != null) return;
    setState(() => _busy = true);
    try {
      await widget.api.reviseSavedOrder64(saved, input, siteOrderRequestId());
      _require();
      await _previewPrepared(input);
    } catch (_) {
      if (mounted && !_retired) {
        setState(() => _message = '変更結果が不明です。再送せず、保存状態を確認してください。');
        await _load();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String explanation, String action) async {
    setState(() => _prompting = true);
    try {
      return await showDialog<bool>(
            context: context,
            useRootNavigator: false,
            builder: (c) => AlertDialog(
              title: Text(_t(title)),
              content: Text(_t(explanation)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(_t('戻る')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(_t(action)),
                ),
              ],
            ),
          ) ==
          true;
    } finally {
      if (mounted) setState(() => _prompting = false);
    }
  }

  Future<void> _delete() async {
    final saved = _saved;
    if (saved == null || _busy || _pending != null || !saved.canDelete) return;
    setState(() => _busy = true);
    try {
      final confirmed = await _confirm(
        '注文書を削除しますか？',
        saved.shared
            ? '自社の一覧から非表示にします。相手が受領した原本と履歴は残ります。'
            : '一覧から削除し、この入力からの送信を停止します。保存済みの原本と履歴は残ります。',
        '削除',
      );
      _require();
      if (!confirmed || !mounted) return;
      await widget.api.deleteSavedOrder64(saved, siteOrderRequestId());
      _require();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted && !_retired) {
        setState(() => _message = '削除結果が不明です。再送せず、保存状態を確認してください。');
        await _load();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check({bool cancel = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final pending = await widget.api.pendingSavedOrderChange64(
        widget.orderId,
      );
      if (pending == null) {
        await _load();
        return;
      }
      if (cancel) {
        final confirmed = await _confirm(
          '前の変更を停止しますか？',
          '保存結果を確認し、未実行の変更を停止します。すでに保存された変更は取り消しません。',
          '停止して確認',
        );
        _require();
        if (!confirmed) return;
      }
      final receipt = cancel
          ? await widget.api.cancelSavedOrderChange64(widget.orderId)
          : await widget.api.reconcileSavedOrder64(widget.orderId);
      _require();
      if (!mounted) return;
      if (receipt?['operation_state'] == 'issuer_listing_hidden') {
        Navigator.pop(context);
        return;
      }
      if (receipt?['operation_state'] == 'revision_prepared') {
        final entry = SiteOrderPendingPrepare.fromJson(pending['prepare']);
        final preview = await widget.api.previewUnsignedOutgoing(entry);
        _require();
        await _previewPrepared(
          SiteOrderReviewedInput(
            entry,
            preview.pureBody,
            pending['connection_fingerprint'] as String,
          ),
        );
        return;
      }
      setState(
        () => _message = receipt?['operation_state'] == 'change_cancelled'
            ? '前の変更を停止しました。内容を確認してやり直せます。'
            : '保存結果を確認できません。',
      );
      await _load();
    } catch (_) {
      if (mounted && !_retired) {
        setState(() => _message = '結果はまだ確定できません。再送せず、保存状態を確認してください。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pdf() async {
    if (_busy || _saved == null) return;
    _require();
    setState(() => _busy = true);
    try {
      final future = widget.api.savedOrderPdf64(widget.orderId);
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => AnimatedBuilder(
            animation: Listenable.merge([widget.api, _scope]),
            builder: (context, _) => Scaffold(
              appBar: AppBar(title: Text(_t('保存した原本'))),
              body: _retired || widget.api.invalidated
                  ? Center(child: Text(_t('画面を開き直してください。')))
                  : FutureBuilder<Uint8List>(
                      future: future,
                      builder: (context, s) {
                        if (s.hasError) {
                          return Center(child: Text(_t('保存した原本を確認できません。')));
                        }
                        final bytes = s.data;
                        if (bytes == null) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        return widget.previewBuilder?.call(bytes) ??
                            PdfPreview.builder(
                              build: (_) async => bytes,
                              allowPrinting: false,
                              allowSharing: false,
                              canChangeOrientation: false,
                              canChangePageFormat: false,
                              canDebug: false,
                              pagesBuilder: (context, pages) =>
                                  PdfPinchPages(pages: pages),
                            );
                      },
                    ),
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.api.removeListener(_changed);
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final saved = _saved;
    return Scaffold(
      appBar: AppBar(title: Text(_t('注文書の編集と削除'))),
      body: _retired || widget.api.invalidated
          ? Center(child: Text(_t('画面を開き直してください。')))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_busy && !_prompting) const LinearProgressIndicator(),
                if (saved != null) ...[
                  Text(
                    saved.body['work_name'] as String,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(_t(saved.shared ? '送信済み' : '未送信')),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(_t('保存した原本を見る')),
                  ),
                  if (saved.canEdit)
                    FilledButton.icon(
                      onPressed: _busy || _pending != null ? null : _edit,
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(_t(saved.shared ? '訂正版を作る' : '編集')),
                    ),
                  if (_edited != null)
                    FilledButton(
                      onPressed: _busy || _pending != null ? null : _save,
                      child: Text(_t('変更内容を保存して確認へ')),
                    ),
                  if (saved.canDelete)
                    OutlinedButton.icon(
                      onPressed: _busy || _pending != null ? null : _delete,
                      icon: const Icon(Icons.delete_outline),
                      label: Text(_t('削除')),
                    ),
                ],
                if (_pending != null) ...[
                  const SizedBox(height: 12),
                  Text(_t('前の変更結果を確認してから、次の操作へ進んでください。')),
                  if (!_pending!.containsKey('old_reference')) ...[
                    Text(_t('変更前の注文書を特定できません。再送せず、保存結果を確認して画面を開き直してください。')),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => Navigator.maybePop(context),
                      child: Text(_t('閉じて保存一覧へ戻る')),
                    ),
                  ],
                  FilledButton(
                    onPressed: _busy ? null : () => _check(),
                    child: Text(_t('保存状態を確認')),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : () => _check(cancel: true),
                    child: Text(_t('前の変更を停止してやり直す')),
                  ),
                ],
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_t(_message!)),
                  ),
              ],
            ),
    );
  }
}

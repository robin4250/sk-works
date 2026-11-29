import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import 'worker_document_change_repository.dart';
import 'worker_document_change_route_host.dart';
import 'worker_document_photos.dart';

class WorkerDocumentChangeReviewPage extends StatefulWidget {
  const WorkerDocumentChangeReviewPage({
    super.key,
    required this.repository,
    required this.companyId,
    required this.isCurrent,
    this.workerNames = const {},
    this.requirementNames = const {},
  });
  final WorkerDocumentChangeRepository repository;
  final String companyId;
  final Map<String, String> workerNames, requirementNames;
  final bool Function() isCurrent;
  @override
  State<WorkerDocumentChangeReviewPage> createState() =>
      _WorkerDocumentChangeReviewPageState();
}

class _WorkerDocumentChangeReviewPageState
    extends State<WorkerDocumentChangeReviewPage>
    with WidgetsBindingObserver {
  List<WorkerDocumentChangeEntry> _entries = [];
  bool _loading = true, _busy = false, _closed = false;
  String? _error;
  int _generation = 0;
  StreamSubscription<void>? _subscription;
  bool get _current =>
      mounted &&
      !_closed &&
      widget.repository.isCurrentActor &&
      widget.isCurrent();
  @override
  void initState() {
    super.initState();
    _closed = !widget.repository.isCurrentActor;
    WidgetsBinding.instance.addObserver(this);
    _subscription = widget.repository.invalidations.listen((_) => _close());
    _load();
  }

  @override
  void didUpdateWidget(covariant WorkerDocumentChangeReviewPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.companyId != widget.companyId) {
      _close();
    }
  }

  void _close() {
    if (mounted && !_closed) {
      setState(() {
        _closed = true;
        _entries = [];
        _generation++;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _close();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    if (!_current) return;
    setState(() {
      _loading = true;
      _entries = [];
      _error = null;
    });
    try {
      if (!(await widget.repository.capability()).available) {
        throw StateError('書類変更申請は準備中です。');
      }
      final rows = await widget.repository.list(widget.companyId);
      if (!_current || generation != _generation) return;
      setState(() {
        _entries = rows;
        _loading = false;
      });
    } catch (e) {
      if (_current && generation == _generation) {
        setState(() {
          _error = '変更申請を読み込めません。接続と利用状況を確認してください。';
          _loading = false;
        });
      }
    }
  }

  Future<void> _review(
    BuildContext localContext,
    WorkerDocumentChangeEntry entry,
  ) async {
    if (!_current ||
        _busy ||
        !entry.receipt.canReview ||
        entry.receipt.status != 'pending' ||
        !_entries.contains(entry)) {
      return;
    }
    if (!_hasLabels(entry)) return;
    final generation = _generation;
    setState(() => _busy = true);
    final reason = TextEditingController();
    TaskPageRoute<bool>? dialogRoute;
    try {
      final current = await widget.repository.detail(entry.command);
      if (!_current ||
          generation != _generation ||
          !current.canReview ||
          current.status != 'pending') {
        return;
      }
      if (!localContext.mounted) return;
      final old = entry.previous;
      final command = entry.command;
      dialogRoute = TaskPageRoute<bool>(
        context: localContext,
        builder: (dialogContext) => TaskPage(
          title: Text(
            SkoLanguageController.trParams("{value0} / {value1}の変更確認", {
              "value0":
                  widget.workerNames[command.workerId] ??
                  SkoLanguageController.tr("対象者"),
              "value1":
                  widget.requirementNames[command.requirementId] ??
                  SkoLanguageController.tr("書類"),
            }),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  SkoLanguageController.trParams("有効期限：{value0} → {value1}", {
                    "value0":
                        old['expires_at'] ?? SkoLanguageController.tr("未設定"),
                    "value1":
                        command.expiresAt ?? SkoLanguageController.tr("未設定"),
                  }),
                ),
                Text(
                  SkoLanguageController.trParams("備考（変更前）：{value0}", {
                    "value0": old['notes'] ?? SkoLanguageController.tr("なし"),
                  }),
                ),
                Text(
                  SkoLanguageController.trParams("備考（変更後）：{value0}", {
                    "value0": command.notes ?? SkoLanguageController.tr("なし"),
                  }),
                ),
                Text(
                  SkoLanguageController.trParams("写真：{value0}枚 → {value1}枚", {
                    "value0": workerDocumentPaths(old).length,
                    "value1": command.paths.length,
                  }),
                ),
                for (var i = 0; i < command.paths.length; i++)
                  Text(
                    SkoLanguageController.trParams(
                      "変更後 {value0}枚目：変更前の{value1}枚目",
                      {
                        "value0": i + 1,
                        "value1":
                            workerDocumentPaths(old).indexOf(command.paths[i]) +
                            1,
                      },
                    ),
                  ),
                Text(SkoLanguageController.tr("承認時に正式な書類へ反映されます。")),
                TextField(
                  controller: reason,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("却下理由（却下時必須）"),
                  ),
                  maxLength: 1000,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(SkoLanguageController.tr("戻る")),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(SkoLanguageController.tr("却下")),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(SkoLanguageController.tr("承認")),
            ),
          ],
        ),
      );
      final decision = await Navigator.of(localContext).push(dialogRoute);
      if (!_current ||
          generation != _generation ||
          !_entries.contains(entry) ||
          decision == null) {
        return;
      }
      if (!decision && reason.text.trim().isEmpty) {
        setState(() => _error = '却下理由を入力してください。');
        return;
      }
      final currentBeforeWrite = await widget.repository.detail(command);
      if (!_current ||
          generation != _generation ||
          !currentBeforeWrite.canReview ||
          currentBeforeWrite.status != 'pending') {
        return;
      }
      await widget.repository.review(
        command,
        approve: decision,
        reason: reason.text,
      );
      if (!_current || generation != _generation) return;
      await _load();
    } catch (e) {
      if (_current && generation == _generation) {
        setState(() => _error = '結果を確認できません。再読み込みして申請状態を確認してください。');
      }
    } finally {
      final route = dialogRoute;
      if (route == null) {
        reason.dispose();
      } else {
        unawaited(route.completed.then((_) => reason.dispose()));
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    super.dispose();
  }

  bool _hasLabels(WorkerDocumentChangeEntry entry) =>
      entry.command.companyId == widget.companyId &&
      (widget.workerNames[entry.command.workerId]?.trim().isNotEmpty ??
          false) &&
      (widget.requirementNames[entry.command.requirementId]
              ?.trim()
              .isNotEmpty ??
          false);

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    if (_closed) {
      return Scaffold(
        appBar: AppBar(title: Text(SkoLanguageController.tr("書類の変更申請一覧"))),
        body: Center(child: Text(SkoLanguageController.tr("画面を開き直してください。"))),
      );
    }
    return WorkerDocumentChangeRouteHost(
      onClose: () => Navigator.of(context).pop(),
      builder: _content,
    );
  }

  Widget _content(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(SkoLanguageController.tr("書類の変更申請一覧")),
      actions: [
        IconButton(
          onPressed: _loading || _busy || _closed ? null : _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: _closed
        ? Center(child: Text(SkoLanguageController.tr("画面を開き直してください。")))
        : _loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null) Text(SkoLanguageController.trError(_error!)),
              if (_entries.isEmpty && _error == null)
                Text(SkoLanguageController.tr("表示できる変更申請はありません。")),
              for (final entry in _entries)
                Card(
                  child: ListTile(
                    title: Text(
                      '${widget.workerNames[entry.command.workerId] ?? SkoLanguageController.tr("対象者")} / ${widget.requirementNames[entry.command.requirementId] ?? SkoLanguageController.tr("書類")}',
                    ),
                    subtitle: Text(
                      SkoLanguageController.trParams(
                        "{value0}状態：{value1}\n期限：{value2}\n備考：{value3}",
                        {
                          "value0": _hasLabels(entry)
                              ? ''
                              : SkoLanguageController.tr(
                                  "対象情報を確認できません。再読み込みしてください。\n",
                                ),
                          "value1": switch (entry.receipt.status) {
                            'pending' => SkoLanguageController.tr('承認待ち'),
                            'approved' => SkoLanguageController.tr('承認済み'),
                            'rejected' => SkoLanguageController.tr('却下'),
                            'cancelled' => SkoLanguageController.tr('取消済み'),
                            _ => SkoLanguageController.tr('下書き'),
                          },
                          "value2":
                              entry.command.expiresAt ??
                              SkoLanguageController.tr("未設定"),
                          "value3":
                              entry.command.notes ??
                              SkoLanguageController.tr("なし"),
                        },
                      ),
                    ),
                    trailing:
                        _hasLabels(entry) &&
                            entry.receipt.canReview &&
                            entry.receipt.status == 'pending'
                        ? TextButton(
                            onPressed: _busy
                                ? null
                                : () => _review(context, entry),
                            child: Text(SkoLanguageController.tr("差分を確認")),
                          )
                        : null,
                  ),
                ),
            ],
          ),
  );
}

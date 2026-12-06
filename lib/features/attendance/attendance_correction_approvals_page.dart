import '../../widgets/task_page.dart';
import 'package:flutter/material.dart';

import '../notifications/notification_bell.dart';
import '../notifications/notification_request_selection.dart';
import '../../international/language_controller.dart';
import 'attendance_correction_approval_repository.dart';
import 'attendance_correction_allowance_notice.dart';

class AttendanceCorrectionApprovalsPage extends StatefulWidget {
  const AttendanceCorrectionApprovalsPage({
    super.key,
    this.initialRequestId,
    this.loadRequests,
    this.loadRequestItems,
  });

  final String? initialRequestId;
  @visibleForTesting
  final Future<List<AttendanceCorrectionApprovalRequest>> Function()?
  loadRequests;
  @visibleForTesting
  final Future<List<AttendanceCorrectionApprovalItem>> Function(String)?
  loadRequestItems;

  @override
  State<AttendanceCorrectionApprovalsPage> createState() =>
      _AttendanceCorrectionApprovalsPageState();
}

class _AttendanceCorrectionApprovalsPageState
    extends State<AttendanceCorrectionApprovalsPage> {
  final _repository = AttendanceCorrectionApprovalRepository.maybeCreate();

  List<AttendanceCorrectionApprovalRequest> _items = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;
  bool _openedInitialRequest = false;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AttendanceCorrectionApprovalsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRequestId != widget.initialRequestId ||
        oldWidget.loadRequests != widget.loadRequests) {
      _openedInitialRequest = false;
      _load();
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    final repository = _repository;
    if (repository == null && widget.loadRequests == null) {
      setState(() {
        _loading = false;
        _error = '過去勤怠の修正承認を利用できません。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _items = const [];
      _error = null;
    });

    try {
      final items =
          await (widget.loadRequests?.call() ?? repository!.loadPending());
      if (!mounted || generation != _loadGeneration) return;
      final visible = selectNotificationRequestRows(
        items,
        requestId: widget.initialRequestId,
        id: (item) => item.id,
      );
      setState(() {
        _items = visible;
        _loading = false;
      });
      final initialRequestId = widget.initialRequestId;
      if (!_openedInitialRequest &&
          initialRequestId != null &&
          initialRequestId.isNotEmpty) {
        for (final item in visible) {
          if (item.id == initialRequestId) {
            _openedInitialRequest = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && generation == _loadGeneration) _openRequest(item);
            });
            break;
          }
        }
      }
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          SkoLanguageController.tr("過去勤怠の修正承認"),
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: const [SkoNotificationBell()],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorState(message: _error!, onRetry: _load)
            : _items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.task_alt_outlined, size: 56),
                      const SizedBox(height: 12),
                      Text(
                        widget.initialRequestId == null
                            ? SkoLanguageController.tr("承認待ちの過去勤怠修正はありません")
                            : SkoLanguageController.tr(
                                '対象の申請は完了済み、または閲覧できません。',
                              ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.edit_calendar_outlined),
                        ),
                        title: Text(
                          item.requestedByName,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        subtitle: Text(
                          [
                            SkoLanguageController.trParams("{value0}件", {
                              "value0": item.itemCount,
                            }),
                            if (item.signerName.isNotEmpty)
                              SkoLanguageController.trParams("サイン: {value0}", {
                                "value0": item.signerName,
                              }),
                            if (item.submittedAt != null)
                              _dateTime(item.submittedAt!),
                          ].join(' / '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _busy ? null : () => _openRequest(item),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Future<void> _openRequest(AttendanceCorrectionApprovalRequest request) async {
    final repository = _repository;
    final generation = _loadGeneration;
    final loadItems = widget.loadRequestItems ?? repository?.loadItems;
    if (loadItems == null || !_items.contains(request)) return;

    List<AttendanceCorrectionApprovalItem> details;
    try {
      details = await loadItems(request.id);
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      _show('修正内容を読み込めませんでした: $error');
      return;
    }
    if (!mounted || generation != _loadGeneration) return;

    final note = TextEditingController();
    final decision = await showTaskPage<bool?>(
      context: context,
      builder: (dialogContext) => TaskPage(
        title: Text(
          SkoLanguageController.trParams("{value0} / {value1}件", {
            "value0": request.requestedByName,
            "value1": request.itemCount,
          }),
        ),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (request.signerName.isNotEmpty)
                  Text(
                    SkoLanguageController.trParams("おまとめサイン: {value0}", {
                      "value0": request.signerName,
                    }),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                const SizedBox(height: 10),
                for (final item in details) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _itemTitle(item),
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.changeSummary.trim().isEmpty
                                ? SkoLanguageController.tr("変更内容を確認してください")
                                : item.changeSummary,
                          ),
                          const SizedBox(height: 8),
                          _SnapshotDiff(
                            original: item.originalSnapshot,
                            proposed: item.proposedSnapshot,
                          ),
                          if (removedAttendanceAllowanceNames(
                            item.originalSnapshot,
                            item.proposedSnapshot,
                          ).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              SkoLanguageController.trParams(
                                "削除対象の手当：{value0}。署名済みの会社共通手当の場合、この申請では削除できません。日報の修正・再署名が必要です。",
                                {
                                  "value0": removedAttendanceAllowanceNames(
                                    item.originalSnapshot,
                                    item.proposedSnapshot,
                                  ).join('・'),
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: note,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("承認・却下メモ（任意）"),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(SkoLanguageController.tr('戻る')),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(SkoLanguageController.tr("却下")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(SkoLanguageController.tr("承認して反映")),
          ),
        ],
      ),
    );

    final noteText = note.text;
    note.dispose();

    if (decision == null ||
        !mounted ||
        generation != _loadGeneration ||
        repository == null ||
        !_items.contains(request)) {
      return;
    }

    setState(() => _busy = true);
    try {
      final status = await repository.decide(
        requestId: request.id,
        approve: decision,
        note: noteText,
      );
      if (!mounted || generation != _loadGeneration) return;
      _show(
        status == 'approved' ? '過去勤怠の修正を承認し、勤怠へ反映しました' : '過去勤怠の修正申請を却下しました',
      );
      await _load();
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      if (error is AttendanceApprovalConflict) {
        _show(error.message(english: SkoLanguageController.isEnglish));
        if (error.kind == AttendanceApprovalConflictKind.alreadyDecided) {
          await _load();
        }
        return;
      }
      final protectedMessage = protectedAttendanceAllowanceMessage(error);
      if (protectedMessage == null) {
        _show(
          SkoLanguageController.isEnglish
              ? 'Unable to confirm approval. Reload the page to check the request status.'
              : '承認結果を確認できません。画面を再読み込みして申請の状態を確認してください。',
        );
      } else {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(SkoLanguageController.tr("手当の変更手順を確認してください")),
            content: SingleChildScrollView(
              child: Text(SkoLanguageController.tr(protectedMessage)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(SkoLanguageController.tr("閉じる")),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _itemTitle(AttendanceCorrectionApprovalItem item) {
    final date = item.originalSnapshot['date']?.toString() ?? '';
    final worker = item.originalSnapshot['workerName']?.toString() ?? '';
    return [date, worker].where((value) => value.isNotEmpty).join('  ');
  }

  void _show(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(SkoLanguageController.tr(message))));
  }

  static String _dateTime(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}/${two(local.month)}/${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}

class _SnapshotDiff extends StatelessWidget {
  const _SnapshotDiff({required this.original, required this.proposed});

  final Map<String, dynamic> original;
  final Map<String, dynamic> proposed;

  static const _labels = <String, String>{
    'siteName': '現場',
    'workCategory': '勤務区分',
    'manDays': '人工',
    'overtimeHours': '残業',
    'earlyHours': '早出',
    'nightHours': '夜勤',
    'allowanceYen': '手当',
    'notes': '備考',
  };

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final rows = <Widget>[];
    for (final entry in _labels.entries) {
      final before = original[entry.key]?.toString() ?? '';
      final after = proposed[entry.key]?.toString() ?? '';
      if (before == after) continue;

      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 56,
                child: Text(
                  entry.value,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Expanded(child: Text('$before → $after')),
            ],
          ),
        ),
      );
    }

    if (rows.isEmpty) {
      return Text(SkoLanguageController.tr("変更差分なし"));
    }
    return Column(children: rows);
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

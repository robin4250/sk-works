import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'line_release_access.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'chat_cloud_repository.dart';
import 'line_received_messages_list.dart';

/// Stage one is a read-only view of saved LINE posts. It does not create attendance.
class LineTalkPage extends StatelessWidget {
  const LineTalkPage({super.key, this.initialGroupId});
  final String? initialGroupId;

  @override
  Widget build(BuildContext context) => LineReleaseBoundary(
    builder: (_) => _LineTalkPageContent(initialGroupId: initialGroupId),
  );
}

class _LineTalkPageContent extends StatefulWidget {
  const _LineTalkPageContent({this.initialGroupId});
  final String? initialGroupId;

  @override
  State<_LineTalkPageContent> createState() => _LineTalkPageState();
}

class _LineTalkPageState extends State<_LineTalkPageContent> {
  final _repository = ChatCloudRepository.maybeCreate();
  StreamSubscription<List<Map<String, dynamic>>>? _subscription;
  List<Map<String, dynamic>> _groups = const [];
  List<Map<String, dynamic>> _linkable = const [];
  List<Map<String, dynamic>> _messages = const [];
  Map<String, dynamic>? _selected;
  bool _loading = true;
  bool _busy = false;
  bool _canManage = false;
  bool _initialOpened = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = 'SKOへのログインが必要です。';
      });
      return;
    }
    try {
      final data = await repository.loadLineTalkGroups();
      if (!mounted) return;
      setState(() {
        _groups = data.groups;
        _linkable = data.linkable;
        _canManage = data.canManage;
        _loading = false;
        _error = null;
      });
      final initial = widget.initialGroupId;
      if (initial != null && !_initialOpened && _selected == null) {
        final matching = data.groups.where(
          (group) => group['id']?.toString() == initial,
        );
        if (matching.length == 1) {
          _initialOpened = true;
          await _open(matching.single);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'LINEトークを読み込めませんでした。再読み込みしてください。';
        });
      }
    }
  }

  Future<void> _open(Map<String, dynamic> group) async {
    await _subscription?.cancel();
    if (!mounted) return;
    final id = group['id'].toString();
    setState(() {
      _selected = group;
      _messages = const [];
      _loading = true;
      _error = null;
    });
    _subscription = _repository!
        .watchLineTalkMessages(id)
        .listen(
          (rows) {
            if (!mounted || _selected?['id']?.toString() != id) return;
            setState(() {
              _messages = rows
                  .where((row) => row['origin'] == 'line')
                  .toList(growable: false);
              _loading = false;
              _error = null;
            });
          },
          onError: (Object _) {
            if (mounted && _selected?['id']?.toString() == id) {
              setState(() {
                _loading = false;
                _error = '受信トークを読み込めませんでした。再読み込みしてください。';
              });
            }
          },
        );
  }

  Future<void> _back() async {
    await _subscription?.cancel();
    _subscription = null;
    if (!mounted) return;
    setState(() {
      _selected = null;
      _messages = const [];
      _loading = true;
    });
    await _load();
  }

  void _help() {
    showTaskPage<void>(
      context: context,
      builder: (context) => TaskPage(
        title: Text(SkoLanguageController.tr("LINEトークの使い方")),
        content: SingleChildScrollView(
          child: Text(
            SkoLanguageController.tr(
              "連携後にLINEグループへ投稿されたテキストを、グループごとに閲覧します。受信した文章・投稿者・日時を表示します。\n\n管理者は「LINEグループを連携」からSKOのトークを選び、連携文をコピーしてください。SKOの公式アカウントが参加したLINEグループに、期限内に連携文を送信します。送信後は再読み込みし、続けて投稿したテキストが表示されるか確認してください。\n\n停止中や連携前の過去投稿は自動では取得されません。画像・動画・スタンプとLINEへの返信はこの画面では扱いません。出勤表・請求書への取込はまだ行いません。",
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
  }

  Future<void> _link() async {
    final group = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(SkoLanguageController.tr("連携するSKOトーク")),
        children: [
          if (_linkable.isEmpty)
            Padding(
              padding: EdgeInsets.all(20),
              child: Text(SkoLanguageController.tr("先にチャットでグループを作成してください。")),
            ),
          for (final group in _linkable)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, group),
              child: Text(
                group['display_name']?.toString() ??
                    group['name']?.toString() ??
                    SkoLanguageController.tr("トーク"),
              ),
            ),
        ],
      ),
    );
    if (group == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final claim = await _repository!.beginLineBindingClaim(
        group['id'].toString(),
      );
      final code = claim['claim_code']?.toString() ?? '';
      if (code.isEmpty) throw StateError('連携コードなし');
      final expires = DateTime.tryParse(
        claim['expires_at']?.toString() ?? '',
      )?.toLocal();
      if (!mounted) return;
      await showTaskPage<void>(
        context: context,
        builder: (context) => TaskPage(
          title: Text(SkoLanguageController.tr("LINEグループで送信")),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                group['display_name']?.toString() ??
                    group['name']?.toString() ??
                    SkoLanguageController.tr("トーク"),
              ),
              const SizedBox(height: 12),
              SelectableText(
                SkoLanguageController.trParams("SKO連携 {value0}", {
                  "value0": code,
                }),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                expires == null
                    ? SkoLanguageController.tr("有効期限は発行から15分です。")
                    : SkoLanguageController.trParams("有効期限：{value0}", {
                        "value0": _date(expires),
                      }),
              ),
              Text(
                SkoLanguageController.tr("SKOの公式アカウントが参加したLINEグループに送信してください。"),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: 'SKO連携 $code'));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(SkoLanguageController.tr("連携文をコピーしました。")),
                    ),
                  );
                }
              },
              child: Text(SkoLanguageController.tr("連携文をコピー")),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(SkoLanguageController.tr('戻る')),
            ),
          ],
        ),
      );
      await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("連携コードを発行できませんでした。再読み込みしてお試しください。"),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disable() async {
    final group = _selected;
    final id = group?['line_binding_id']?.toString();
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(SkoLanguageController.tr("LINE連携を停止しますか？")),
        content: Text(SkoLanguageController.tr("これからの受信を停止します。保存済みのトークは残ります。")),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(SkoLanguageController.tr("停止する")),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repository!.disableLineBinding(id);
      await _back();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(SkoLanguageController.tr("LINE連携を停止できませんでした。")),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _date(DateTime date) =>
      '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final selected = _selected;
    return PopScope(
      canPop: selected == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && selected != null) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: selected == null
              ? null
              : IconButton(
                  onPressed: _busy ? null : _back,
                  icon: const Icon(Icons.arrow_back),
                  tooltip: SkoLanguageController.tr("LINEトーク一覧に戻る"),
                ),
          title: Text(
            selected == null
                ? SkoLanguageController.tr("LINEトーク")
                : selected['display_name']?.toString() ??
                      selected['name']?.toString() ??
                      SkoLanguageController.tr("LINEトーク"),
          ),
          actions: [
            IconButton(
              onPressed: _help,
              icon: const Icon(Icons.help_outline),
              tooltip: SkoLanguageController.tr("使い方"),
            ),
            IconButton(
              onPressed: _busy
                  ? null
                  : () => selected == null ? _load() : _open(selected),
              icon: const Icon(Icons.refresh),
              tooltip: SkoLanguageController.tr("再読み込み"),
            ),
            if (_canManage && selected?['line_binding_enabled'] == true)
              IconButton(
                onPressed: _busy ? null : _disable,
                icon: const Icon(Icons.link_off),
                tooltip: SkoLanguageController.tr("LINE連携を停止"),
              ),
          ],
        ),
        body: Column(
          children: [
            if (selected == null && _canManage)
              Padding(
                padding: const EdgeInsets.all(12),
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _link,
                  icon: const Icon(Icons.link),
                  label: Text(SkoLanguageController.tr("LINEグループを連携")),
                ),
              ),
            if (_busy) const LinearProgressIndicator(),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(SkoLanguageController.trError(_error!)),
                      ),
                    )
                  : selected == null
                  ? _groupList()
                  : _messageList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupList() {
    if (_groups.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            SkoLanguageController.tr(
              "受信したLINEトークはまだありません。\n連携後、LINEグループでテキストを投稿してください。",
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.separated(
      itemCount: _groups.length,
      separatorBuilder: (_, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final group = _groups[index];
        return ListTile(
          leading: const Icon(Icons.chat_bubble_outline),
          title: Text(
            group['display_name']?.toString() ??
                group['name']?.toString() ??
                SkoLanguageController.tr("LINEトーク"),
          ),
          subtitle: Text(
            group['line_binding_enabled'] == true
                ? SkoLanguageController.tr("受信中")
                : SkoLanguageController.tr("保存済みトーク"),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(group),
        );
      },
    );
  }

  Widget _messageList() {
    if (_messages.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            SkoLanguageController.tr(
              "このグループの受信テキストはまだありません。\nLINEで投稿後、再読み込みしてください。",
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return LineReceivedMessagesList(rows: _messages);
  }
}

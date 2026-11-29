import '../../widgets/task_page.dart';
import 'dart:async';
import 'line_release_access.dart';
import '../settings/master_owner_access.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/language_controller.dart';
import 'line_joined_groups_page.dart';
import 'line_source_upload_page.dart';
import 'line_billing_directory_page.dart';
import 'line_reading_rules_page.dart';

/// Four billing entries plus the existing chat; this screen grants no permissions.
class LineMasterWorkspacePage extends StatelessWidget {
  const LineMasterWorkspacePage({
    super.key,
    this.masterCheck,
    this.client,
    this.talkBuilder,
    this.invoiceBuilder,
    this.ratesBuilder,
    this.monthlyBuilder,
    this.uploadBuilder,
  });

  final SupabaseClient? client;
  @visibleForTesting
  final Future<bool> Function()? masterCheck;
  @visibleForTesting
  final WidgetBuilder? talkBuilder,
      invoiceBuilder,
      ratesBuilder,
      monthlyBuilder,
      uploadBuilder;

  @override
  Widget build(BuildContext context) => LineReleaseBoundary(
    builder: (_) => _LineMasterWorkspacePageContent(
      client: client,
      masterCheck: masterCheck,
      talkBuilder: talkBuilder,
      invoiceBuilder: invoiceBuilder,
      ratesBuilder: ratesBuilder,
      monthlyBuilder: monthlyBuilder,
      uploadBuilder: uploadBuilder,
    ),
  );
}

class _LineMasterWorkspacePageContent extends StatefulWidget {
  final SupabaseClient? client;
  const _LineMasterWorkspacePageContent({
    this.client,
    this.masterCheck,
    this.talkBuilder,
    this.invoiceBuilder,
    this.ratesBuilder,
    this.monthlyBuilder,
    this.uploadBuilder,
  });

  @visibleForTesting
  final Future<bool> Function()? masterCheck;
  @visibleForTesting
  final WidgetBuilder? talkBuilder,
      invoiceBuilder,
      ratesBuilder,
      monthlyBuilder,
      uploadBuilder;

  @override
  State<_LineMasterWorkspacePageContent> createState() =>
      _LineMasterWorkspacePageState();
}

class _LineMasterWorkspacePageState
    extends State<_LineMasterWorkspacePageContent> {
  late final SupabaseClient? _client =
      widget.client ?? MasterOwnerAccess.defaultClient;
  bool _loading = true, _master = false;
  StreamSubscription<dynamic>? _ownerChanges;
  int _masterGeneration = 0;
  String? _error;

  String _tr(String text) => SkoLanguageController.tr(text);

  @override
  void initState() {
    super.initState();
    if (_client != null) {
      _ownerChanges = _client.auth.onAuthStateChange.listen(
        (_) {
          if (!mounted) {
            return;
          }
          setState(() => _master = false);
          _load();
        },
        onError: (Object _) {
          _masterGeneration++;
          if (mounted) {
            setState(() {
              _master = false;
              _loading = false;
              _error = 'ログイン状態を確認できません。画面を開き直してください。';
            });
          }
        },
      );
    }
    _load();
  }

  @override
  void dispose() {
    _masterGeneration++;
    _ownerChanges?.cancel();
    super.dispose();
  }

  Future<bool> _check() async {
    final client = _client;
    final captured = client?.auth.currentSession;
    if (client == null || !await MasterOwnerAccess.check(client)) {
      return false;
    }
    if (widget.masterCheck != null && !await widget.masterCheck!()) {
      return false;
    }
    return identical(captured, client.auth.currentSession) &&
        MasterOwnerAccess.currentFor(client);
  }

  Future<void> _load() async {
    final generation = ++_masterGeneration;
    setState(() {
      _loading = true;
      _master = false;
      _error = null;
    });
    try {
      final master = await _check();
      if (!mounted || generation != _masterGeneration) {
        return;
      }
      setState(() {
        _master = master;
        _error = master ? null : 'マスター権限でログインしてください。';
      });
    } catch (_) {
      if (mounted && generation == _masterGeneration) {
        setState(() => _error = 'マスター権限と接続を確認してください。');
      }
    } finally {
      if (mounted && generation == _masterGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _open(WidgetBuilder builder) async {
    setState(() => _loading = true);
    try {
      if (!await _check()) {
        if (mounted) {
          setState(() {
            _master = false;
            _error = 'マスター権限でログインしてください。';
          });
        }
        return;
      }
      if (!mounted) return;
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: builder));
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'マスター権限と接続を確認してください。');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _help() => showTaskPage<void>(
    context: context,
    builder: (context) => TaskPage(
      title: Text(_tr('LINEマスター権限')),
      content: SingleChildScrollView(
        child: Text(
          _tr(
            '「単価設定」→「初期設定・読み取りルール」で履歴を選ぶと、語句が出現回数順に表示されます。予測した区分を押して、振り分け先と正式名称・読み取り値を編集し、「読み取りルールを保存」を押します。保存した設定は次回の新規候補へ使い、保存済みの行や原文を上書きしません。残業・早出の時間が不明な場合は仮1時間です。月別表の「（仮）」数値を押すとその欄だけ修正・採用でき、ほかの仮状態は残ります。すべての仮値・各行・ノート照合を確認して保存し、単価と正式下書きプレビューを確認してから正式請求へ進みます。最初に「元データ取込」で新規TXT・ZIPファイルを選びます。「月別の表」は取り込んだ月の一覧から選択します。「単価設定」は現場名を選び、正式現場名・1日単価・残業・手当単価を確認します。「請求書」は月の一覧から選択します。専用の過去履歴分析先はLINEへの返信先ではありません。'
            'チャットは参加済み一覧からグループを選び、未連携の場合は通常SKOグループへ連携して受信データを開きます。未連携のグループを作成済みとして表示しません。請求書は対象月の確認済み候補と保存履歴を確認します。単価設定は過去月の人工・残業・早出・手当の単価を入力し、履歴小計として保存します。実人数と延べ人工は別です。保存は通常請求書の発行と別で、正式下書きは取引先と税・福利費を確認して作成します。現在の現場単価や給与は変更しません。月別の表は左右にスワイプして月を切り替え、行を押して手入力で修正します。元データ取込でTXT・ZIPをアップロードすると月別表へ候補を自動保存します。読み取れない投稿は月別表の要確認・未振り分け欄で元本文を見ながら手入力します。手直し済み内容は再取込でも保持し、正式請求書は確認後に作成します。',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(_tr('戻る')),
        ),
      ],
    ),
  );

  Widget _entry(
    String key,
    IconData icon,
    String title,
    String subtitle,
    WidgetBuilder builder,
  ) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      key: ValueKey(key),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Icon(icon),
      title: Text(_tr(title)),
      subtitle: Text(_tr(subtitle)),
      trailing: const Icon(Icons.chevron_right),
      onTap: _loading ? null : () => _open(builder),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_tr('LINEマスター権限')),
      actions: [
        IconButton(
          onPressed: _help,
          icon: const Icon(Icons.help_outline),
          tooltip: _tr('使い方'),
        ),
        IconButton(
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh),
          tooltip: _tr('再読み込み'),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Text(_tr(_error!)),
        if (_master) ...[
          _entry(
            'line-master-chat',
            Icons.chat_bubble_outline,
            'チャット',
            'LINEグループの連携・投稿者・日時・本文',
            widget.talkBuilder ?? (_) => const LineJoinedGroupsPage(),
          ),
          _entry(
            'line-master-invoices',
            Icons.receipt_long_outlined,
            '請求書',
            '月別の確認済み候補・保存履歴・正式下書き',
            widget.invoiceBuilder ??
                (_) => const LineBillingDirectoryPage(
                  kind: LineBillingDirectoryKind.invoices,
                ),
          ),
          _entry(
            'line-master-rates',
            Icons.price_change_outlined,
            '単価設定',
            '対象月の人工・残業・早出・手当の履歴単価',
            widget.ratesBuilder ??
                (_) => LineBillingDirectoryPage(
                  kind: LineBillingDirectoryKind.rates,
                  readingRulesBuilder: (context, groupId, sources) =>
                      LineReadingRulesPage(groupId: groupId, sources: sources),
                ),
          ),
          _entry(
            'line-master-upload',
            Icons.upload_file_outlined,
            '元データ取込',
            'TXT・ZIPを読み取り、月別表へ自動入力',
            widget.uploadBuilder ?? (_) => const LineSourceUploadPage(),
          ),
          _entry(
            'line-master-monthly',
            Icons.table_view_outlined,
            '月別の表',
            '月をスライド・手入力修正・チャットとTXT・ZIPの再取込',
            widget.monthlyBuilder ??
                (_) => const LineBillingDirectoryPage(
                  kind: LineBillingDirectoryKind.monthly,
                ),
          ),
        ],
      ],
    ),
  );
}

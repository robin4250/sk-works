import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import 'trade_company_repository.dart';

/// Both company directories share this approval-first entry point.
class CompanyLinkPage extends StatefulWidget {
  const CompanyLinkPage({
    super.key,
    required this.repository,
    required this.mode,
    this.initialRequestId,
    this.initialTargetCompanyId,
    this.initialTargetCompanyName,
  });
  final TradeCompanyRepository repository;
  final TradeCompanyPageMode mode;
  final String? initialRequestId;
  final String? initialTargetCompanyId, initialTargetCompanyName;

  @override
  State<CompanyLinkPage> createState() => _CompanyLinkPageState();
}

class _CompanyLinkPageState extends State<CompanyLinkPage> {
  final _query = TextEditingController();
  Map<String, dynamic>? _workspace;
  List<Map<String, dynamic>> _results = const [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _query.text = widget.initialTargetCompanyName ?? '';
    _run(() async {
      await _reload();
      if (widget.initialTargetCompanyId != null &&
          _workspace?['enabled'] == true) {
        final rows = await widget.repository.searchLinkCompanies(_query.text);
        if (mounted) {
          setState(
            () => _results = rows
                .where((x) => x['company_id'] == widget.initialTargetCompanyId)
                .toList(),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final value = await widget.repository.linkWorkspace();
    if (mounted) setState(() => _workspace = value);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _request(Map<String, dynamic> company) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      helpText: '連携開始月を選択（日は1日に揃えます）',
      initialDate: DateTime(now.year, now.month),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 10, 12, 31),
    );
    if (selected == null || !mounted) return;
    final role = widget.mode == TradeCompanyPageMode.customer
        ? '相手を取引会社、自社を相手の協力会社として申請'
        : '相手を協力会社、自社を相手の取引会社として申請';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("連携申請を送信しますか？")),
        content: CompanyLogoText113(
          SkoLanguageController.trParams(
            "{value0}\n{value1}\n{value2}年{value3}月から\n\n相手の承認後に双方の一覧へ追加します。給与・個人情報は自動共有しません。",
            {
              "value0": company['company_name'],
              "value1": role,
              "value2": selected.year,
              "value3": selected.month,
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: CompanyLogoText113(SkoLanguageController.tr("申請")),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _run(() async {
      await widget.repository.requestLink(
        companyId: company['company_id'].toString(),
        mode: widget.mode,
        startMonth: DateTime(selected.year, selected.month),
      );
      await _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("連携申請を送信しました"))),
        );
      }
    });
  }

  Future<void> _respond(Map<String, dynamic> request, String action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: CompanyLogoText113(
          action == 'accept'
              ? SkoLanguageController.tr("連携を承認しますか？")
              : action == 'cancel'
              ? SkoLanguageController.tr("申請を取り消しますか？")
              : SkoLanguageController.tr("申請を却下しますか？"),
        ),
        content: CompanyLogoText113(
          SkoLanguageController.trParams(
            "{value0}\n開始月：{value1}\n自社側：{value2}",
            {
              "value0": request['company_name'],
              "value1": request['start_month'],
              "value2": request['local_role'] == 'customer'
                  ? SkoLanguageController.tr("取引会社")
                  : SkoLanguageController.tr("協力会社"),
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: CompanyLogoText113(SkoLanguageController.tr("確認")),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() async {
      await widget.repository.respondLink(request['id'].toString(), action);
      await _reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final enabled = _workspace?['enabled'] == true;
    final allRequests = (_workspace?['requests'] as List?) ?? const [];
    final requests = widget.initialRequestId == null
        ? allRequests
        : allRequests
              .where(
                (row) => row is Map && row['id'] == widget.initialRequestId,
              )
              .toList();
    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(SkoLanguageController.tr("会社を検索・連携")),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("使い方"),
            icon: const Icon(Icons.help_outline),
            onPressed: () => showTaskPage<void>(
              context: context,
              builder: (context) => TaskPage(
                title: CompanyLogoText113(SkoLanguageController.tr("会社検索・連携の使い方")),
                content: CompanyLogoText113(
                  SkoLanguageController.tr(
                    "会社管理者は「設定」→「会社検索・連携設定」から利用を切り替えます。初期状態はOFFです。検索・申請・承認には自社と相手の両方をONにしてください。OFFでも履歴は削除しません。\n\n会社名・法人番号で検索し、開始月を選んで申請します。取引会社から申請すると自社は相手の協力会社、協力会社から申請すると自社は相手の取引会社になります。相手の管理者が承認した時だけ双方の一覧へ追加します。\n\n送信済み申請は承認前なら取り消せます。受信した申請は開始月・会社情報を確認して承認または却下してください。社員情報・給与・契約単価は自動共有しません。",
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CompanyLogoText113(SkoLanguageController.tr("会社名・法人番号で検索 → 申請 → 相手が承認 → 双方の一覧へ反映")),
          CompanyLogoText113(SkoLanguageController.tr("連携は会社間の関係登録です。社員情報や給与の公開にはなりません。")),
          if (_workspace != null)
            SwitchListTile(
              title: CompanyLogoText113(SkoLanguageController.tr("会社検索・連携申請を利用する")),
              value: enabled,
              onChanged: _busy
                  ? null
                  : (value) => _run(() async {
                      await widget.repository.setLinkEnabled(value);
                      await _reload();
                    }),
            ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            CompanyLogoText113(
              SkoLanguageController.trError(_error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (widget.initialRequestId != null &&
              _workspace != null &&
              requests.isEmpty)
            CompanyLogoText113(
              SkoLanguageController.tr(
                "対象の連携申請が見つかりません。所属会社や閲覧権限が変更された可能性があります。",
              ),
            ),
          TextField(
            controller: _query,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("会社名・法人番号（2文字以上）"),
            ),
            onSubmitted: enabled && !_busy ? (_) => _search() : null,
          ),
          FilledButton.icon(
            onPressed: enabled && !_busy ? _search : null,
            icon: const Icon(Icons.search),
            label: CompanyLogoText113(SkoLanguageController.tr("検索")),
          ),
          for (final company in _results)
            Card(
              child: ListTile(
                title: CompanyLogoText113(company['company_name'].toString()),
                subtitle: CompanyLogoText113(
                  SkoLanguageController.trParams("{value0}\n法人番号：{value1}", {
                    "value0": company['address'] ?? '',
                    "value1": company['corporate_number'] ?? '',
                  }),
                ),
                trailing: OutlinedButton(
                  onPressed: _busy || !enabled ? null : () => _request(company),
                  child: CompanyLogoText113(SkoLanguageController.tr("連携申請")),
                ),
              ),
            ),
          const Divider(),
          CompanyLogoText113(
            SkoLanguageController.tr("受信・送信履歴"),
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          for (final raw in requests)
            if (raw is Map)
              Builder(
                builder: (context) {
                  final request = Map<String, dynamic>.from(raw);
                  final incoming = request['incoming'] == true;
                  final pending = request['status'] == 'pending';
                  final status = switch (request['status']) {
                    'accepted' => SkoLanguageController.tr('承認済み'),
                    'rejected' => SkoLanguageController.tr('却下'),
                    'cancelled' => SkoLanguageController.tr('取消'),
                    _ => SkoLanguageController.tr('承認待ち'),
                  };
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CompanyLogoText113(
                            '${incoming ? SkoLanguageController.tr("受信") : SkoLanguageController.tr("送信")}：${request['company_name']} / $status',
                          ),
                          CompanyLogoText113(
                            SkoLanguageController.trParams(
                              "開始月：{value0}\n自社側：{value1}\n{value2}",
                              {
                                "value0": request['start_month'],
                                "value1": request['local_role'] == 'customer'
                                    ? SkoLanguageController.tr("取引会社")
                                    : SkoLanguageController.tr("協力会社"),
                                "value2": request['created_at'],
                              },
                            ),
                          ),
                          if (pending && incoming && enabled)
                            Wrap(
                              spacing: 8,
                              children: [
                                FilledButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _respond(request, 'accept'),
                                  child: CompanyLogoText113(SkoLanguageController.tr("承認")),
                                ),
                                OutlinedButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _respond(request, 'reject'),
                                  child: CompanyLogoText113(SkoLanguageController.tr("却下")),
                                ),
                              ],
                            ),
                          if (pending && !incoming)
                            OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () => _respond(request, 'cancel'),
                              child: CompanyLogoText113(SkoLanguageController.tr("申請取消")),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }

  Future<void> _search() => _run(() async {
    final results = await widget.repository.searchLinkCompanies(_query.text);
    if (mounted) {
      setState(
        () => _results = widget.initialTargetCompanyId == null
            ? results
            : results
                  .where(
                    (x) => x['company_id'] == widget.initialTargetCompanyId,
                  )
                  .toList(),
      );
      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("該当する会社はありません"))),
        );
      }
    }
  });
}

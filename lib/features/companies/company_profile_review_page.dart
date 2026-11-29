import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';

class CompanyProfileReviewPage extends StatefulWidget {
  const CompanyProfileReviewPage({super.key, this.initialReviewId});
  final String? initialReviewId;
  @override
  State<CompanyProfileReviewPage> createState() =>
      _CompanyProfileReviewPageState();
}

class _CompanyProfileReviewPageState extends State<CompanyProfileReviewPage> {
  Map<String, dynamic>? _data;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _run(_reload);
  }

  Future<void> _reload() async {
    final raw = await SupabaseBackend.client.rpc(
      'company_profile_review_workspace',
    );
    if (mounted) setState(() => _data = Map<String, dynamic>.from(raw as Map));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _respond(Map row, bool accept) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: CompanyLogoText113(
          accept
              ? SkoLanguageController.tr("会社情報を更新しますか？")
              : SkoLanguageController.tr("今回は更新しませんか？"),
        ),
        content: CompanyLogoText113(
          SkoLanguageController.tr(
            "情報が更新されたみたいなので、更新しますか？旧登録情報はそのまま記録に残ります。契約単価や過去の帳票は変更しません。",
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
      await SupabaseBackend.client.rpc(
        'respond_company_profile_review',
        params: {'p_review_id': row['id'], 'p_accept': accept},
      );
      await _reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final enabled = _data?['enabled'] == true;
    final rows = ((_data?['reviews'] as List?) ?? const [])
        .where(
          (r) =>
              r is Map &&
              (widget.initialReviewId == null ||
                  r['id'] == widget.initialReviewId),
        )
        .toList();
    const labels = {
      'name': '会社名',
      'address': '住所',
      'phone': '電話番号',
      'email': 'メール',
      'corporate_number': '法人番号',
    };
    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(SkoLanguageController.tr("連携会社情報の更新確認")),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("使い方"),
            icon: const Icon(Icons.help_outline),
            onPressed: () => showTaskPage<void>(
              context: context,
              builder: (context) => TaskPage(
                title: CompanyLogoText113(SkoLanguageController.tr("会社情報更新の使い方")),
                content: CompanyLogoText113(
                  SkoLanguageController.tr(
                    "会社管理者は「設定」→「連携会社情報の更新確認」から変更通知を切り替えます。初期状態はOFFです。新しい変更通知を受け取るには変更元・受信側の両方をONにしてください。OFFでは更新承認を停止し、保存済み履歴は削除しません。\n\n旧登録情報と、会社本人が変更した更新候補を比較してください。「更新する」を確認した場合だけ自社の登録内容へ反映します。旧情報と更新日時は履歴に残ります。「今回は更新しない」では登録内容を維持します。\n\n契約単価・従業員の手当・過去帳票は変更されません。通知は右上のベルから繰り返し確認できます。",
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
          CompanyLogoText113(SkoLanguageController.tr("このページは右上のベルマークから何度も見れます！")),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) CompanyLogoText113(SkoLanguageController.trError(_error!)),
          if (_data != null)
            SwitchListTile(
              title: CompanyLogoText113(SkoLanguageController.tr("会社情報の変更通知・更新確認")),
              value: enabled,
              onChanged: _busy
                  ? null
                  : (v) => _run(() async {
                      await SupabaseBackend.client.rpc(
                        'set_company_profile_review_enabled',
                        params: {'p_enabled': v},
                      );
                      await _reload();
                    }),
            ),
          if (widget.initialReviewId != null && _data != null && rows.isEmpty)
            CompanyLogoText113(SkoLanguageController.tr("対象の更新情報が見つかりません。権限・所属会社を確認してください。")),
          for (final r in rows)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CompanyLogoText113(
                      '${(r['proposed'] as Map)['name']} / ${r['status'] == 'pending'
                          ? SkoLanguageController.tr("確認待ち")
                          : r['status'] == 'accepted'
                          ? SkoLanguageController.tr("更新済み")
                          : SkoLanguageController.tr("見送り")}',
                    ),
                    CompanyLogoText113(
                      SkoLanguageController.trParams("更新日時：{value0}", {
                        "value0": r['created_at'],
                      }),
                    ),
                    for (final key in labels.keys)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: CompanyLogoText113(
                          SkoLanguageController.trParams(
                            "{value0}\n旧：{value1}\n更新候補：{value2}",
                            {
                              "value0": labels[key],
                              "value1": (r['old'] as Map)[key] ?? '',
                              "value2": (r['proposed'] as Map)[key] ?? '',
                            },
                          ),
                        ),
                      ),
                    if (enabled && r['status'] == 'pending')
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(
                            onPressed: _busy ? null : () => _respond(r, true),
                            child: CompanyLogoText113(SkoLanguageController.tr("更新する")),
                          ),
                          OutlinedButton(
                            onPressed: _busy ? null : () => _respond(r, false),
                            child: CompanyLogoText113(SkoLanguageController.tr("今回は更新しない")),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

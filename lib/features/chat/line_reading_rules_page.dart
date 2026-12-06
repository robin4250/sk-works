import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import 'line_reading_rules.dart';
import 'line_reading_rules_repository.dart';
import 'line_import_repository.dart';

class LineReadingRulesPage extends StatefulWidget {
  const LineReadingRulesPage({
    super.key,
    required this.groupId,
    required this.sources,
    this.repository,
  });
  final String groupId;
  final List<Map<String, dynamic>> sources;
  final LineReadingRulesRepository? repository;
  @override
  State<LineReadingRulesPage> createState() => _LineReadingRulesPageState();
}

class _LineReadingRulesPageState extends State<LineReadingRulesPage> {
  late final repo =
      widget.repository ?? LineReadingRulesRepository.maybeCreate();
  List<LineReadingRule> rules = [];
  List<Map<String, dynamic>> sites = [], workers = [];
  int revision = 0;
  bool loading = true, editable = false, busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await repo?.load(widget.groupId);
      final refs = await LineImportRepository.maybeCreate()?.references(
        widget.groupId,
      );
      if (data == null) throw StateError('ログインを確認してください。');
      if (!mounted) return;
      setState(() {
        rules = (data['rules'] as List)
            .map((v) => LineReadingRule.fromJson(v as Map))
            .toList();
        revision = data['revision'] as int;
        editable = data['can_edit'] == true;
        sites = refs?.sites ?? [];
        workers = refs?.workers ?? [];
        loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '設定を取得できませんでした。再読込してください。';
          loading = false;
        });
      }
    }
  }

  Future<void> _edit(String phrase) async {
    final initial = lineAutomaticReadingRule(
      phrase,
      saved: rules,
      sites: sites,
      workers: workers,
    );
    var kind = initial?.kind ?? LineReadingKind.site;
    final controller = TextEditingController(text: initial?.value ?? phrase);
    final result = await showTaskPage<LineReadingRule>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => TaskPage(
          title: Text(
            SkoLanguageController.trParams("「{value0}」の振り分け", {
              "value0": phrase,
            }),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<LineReadingKind>(
                value: kind,
                isExpanded: true,
                items: [
                  for (final k in LineReadingKind.values)
                    DropdownMenuItem(
                      value: k,
                      child: Text(SkoLanguageController.tr(k.label)),
                    ),
                ],
                onChanged: (k) {
                  if (k != null) update(() => kind = k);
                },
              ),
              TextField(
                controller: controller,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr("正式名称・読み取り値"),
                ),
              ),
              if (kind == LineReadingKind.site ||
                  kind == LineReadingKind.worker)
                DropdownButton<String>(
                  hint: Text(SkoLanguageController.tr("登録済みの対象を選ぶ")),
                  isExpanded: true,
                  items: [
                    for (final name
                        in (kind == LineReadingKind.site ? sites : workers)
                            .map((v) => v['name']?.toString() ?? '')
                            .where((v) => v.isNotEmpty)
                            .toSet())
                      DropdownMenuItem(value: name, child: Text(name)),
                  ],
                  onChanged: (value) {
                    if (value != null) controller.text = value;
                  },
                ),
              Text(SkoLanguageController.tr("元の投稿は変更しません。曖昧な読み取りは月別表で確認します。")),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(SkoLanguageController.tr('戻る')),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  Navigator.pop(
                    context,
                    LineReadingRule(
                      phrase: phrase,
                      kind: kind,
                      value: controller.text.trim(),
                    ),
                  );
                }
              },
              child: Text(SkoLanguageController.tr("設定")),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result != null && mounted) {
      setState(() {
        rules.removeWhere((r) => r.phrase == result.phrase);
        rules.add(result);
      });
    }
  }

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      final predicted = <String, LineReadingRule>{
        for (final rule in rules) rule.phrase: rule,
      };
      for (final phrase in lineReadingPhrases(widget.sources)) {
        final candidate = lineAutomaticReadingRule(
          phrase.phrase,
          saved: rules,
          sites: sites,
          workers: workers,
        );
        if (candidate != null) {
          predicted.putIfAbsent(phrase.phrase, () => candidate);
        }
      }
      final saved = predicted.values.toList();
      final result = await repo!.save(widget.groupId, revision, saved);
      if (!mounted) return;
      setState(() {
        revision = result['revision'] as int;
        rules = saved;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.tr(
              "保存しました。登録した語句は次回の新規読取へ反映します。保存済みの行は保持します。",
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("保存できませんでした。他の更新がある場合は再読込してください。"),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final phrases = lineReadingPhrases(widget.sources);
    return Scaffold(
      appBar: AppBar(title: Text(SkoLanguageController.tr("初期設定・読み取りルール"))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error!),
                  TextButton(
                    onPressed: _load,
                    child: Text(SkoLanguageController.tr("再読込")),
                  ),
                ],
              ),
            )
          : ListView(
              children: [
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    SkoLanguageController.tr(
                      "繰り返し使う語句を選んで、現場・氏名・手当などに振り分けます。原文と出典は保持します。既存の手修正・確定データを自動で上書きしません。現場・氏名の登録名は次回の新規読取へ反映します。手当・勤務区分・残業・早出・対象外も語句単位で読み取ります。時間がない残業・早出は仮1時間とし、月別表でその数値だけ直せます。",
                    ),
                  ),
                ),
                for (final r in rules)
                  ListTile(
                    title: Text('${r.phrase} → ${r.value}'),
                    subtitle: Text(
                      SkoLanguageController.trParams("保存する設定・{value0}", {
                        "value0": SkoLanguageController.tr(r.kind.label),
                      }),
                    ),
                    trailing: IconButton(
                      tooltip: SkoLanguageController.tr("ルールを削除"),
                      onPressed: editable && !busy
                          ? () => setState(() => rules.remove(r))
                          : null,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
                const Divider(),
                if (phrases.isEmpty)
                  ListTile(
                    title: Text(
                      SkoLanguageController.tr("元データを取り込むと語句が表示されます"),
                    ),
                  ),
                for (final p in phrases)
                  ListTile(
                    title: Text(
                      SkoLanguageController.trParams("{value0}　{value1}回", {
                        "value0": p.phrase,
                        "value1": p.count,
                      }),
                    ),
                    subtitle: Text(
                      rules.any((r) => r.phrase == p.phrase)
                          ? SkoLanguageController.tr("手動設定済み")
                          : lineAutomaticReadingRule(
                                  p.phrase,
                                  sites: sites,
                                  workers: workers,
                                ) !=
                                null
                          ? SkoLanguageController.tr("自動候補・確認してください")
                          : SkoLanguageController.tr("要確認・未設定"),
                    ),
                    trailing: OutlinedButton(
                      onPressed: editable && !busy
                          ? () => _edit(p.phrase)
                          : null,
                      child: Text(
                        SkoLanguageController.tr(
                          lineAutomaticReadingRule(
                                p.phrase,
                                saved: rules,
                                sites: sites,
                                workers: workers,
                              )?.kind.label ??
                              "振り分け先",
                        ),
                      ),
                    ),
                    onTap: editable && !busy ? () => _edit(p.phrase) : null,
                  ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: editable && !busy ? _save : null,
            child: Text(
              busy
                  ? SkoLanguageController.tr("保存中…")
                  : SkoLanguageController.tr("読み取りルールを保存"),
            ),
          ),
        ),
      ),
    );
  }
}

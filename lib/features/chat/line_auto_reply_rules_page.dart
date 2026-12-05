import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import 'line_auto_reply_rule.dart';
import 'line_auto_reply_rules_repository.dart';
import 'line_attendance_automation_panel.dart';

class LineAutoReplyRulesPage extends StatefulWidget {
  const LineAutoReplyRulesPage({super.key, this.store});
  final LineAutoReplyRulesStore? store;

  @override
  State<LineAutoReplyRulesPage> createState() => _LineAutoReplyRulesPageState();
}

class _LineAutoReplyRulesPageState extends State<LineAutoReplyRulesPage> {
  late final _store =
      widget.store ?? LineAutoReplyRulesRepository.maybeCreate();
  final _name = TextEditingController();
  final _instructions = TextEditingController();
  final _format = TextEditingController();
  LineAutoReplyWorkspace? _workspace;
  LineAutoReplyRule? _selected;
  String _source = '', _target = '', _date = '2026-12-01';
  bool _busy = true, _dirty = false;
  String? _error, _notice;
  int _generation = 0;

  String tr(String text) => SkoLanguageController.tr(text);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _name.dispose();
    _instructions.dispose();
    _format.dispose();
    super.dispose();
  }

  void _select(LineAutoReplyRule rule) {
    _selected = rule;
    _name.text = rule.name;
    _instructions.text = rule.instructions;
    _format.text = rule.messageFormat;
    _source = rule.sourceGroupId;
    _target = rule.targetGroupId;
    _date = rule.startDate;
    _dirty = false;
    _notice = null;
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final store = _store;
      if (store == null) throw StateError('ログインしてください。');
      final workspace = await store.load();
      if (!mounted || generation != _generation) return;
      setState(() {
        _workspace = workspace;
        _select(
          workspace.rules.isEmpty
              ? workspace.initialRule()
              : workspace.rules.first,
        );
        _busy = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _workspace = null;
          _busy = false;
          _error = '設定を読み込めませんでした。権限と接続を確認して再読み込みしてください。';
        });
      }
    }
  }

  void _changed() => setState(() {
    _dirty = true;
    _notice = null;
    _error = null;
  });

  Future<void> _save() async {
    final original = _selected;
    if (_busy || original == null) return;
    final rule = LineAutoReplyRule(
      id: original.id,
      revision: original.revision,
      kind: original.kind,
      name: _name.text,
      sourceGroupId: _source,
      targetGroupId: _target,
      startDate: _date,
      instructions: _instructions.text,
      messageFormat: _format.text,
    );
    final error = rule.validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final workspace = await _store!.save(rule);
      if (!mounted || generation != _generation) return;
      final matches = workspace.rules
          .where(
            (r) => rule.id != null
                ? r.id == rule.id
                : r.name == rule.name.trim() &&
                      r.sourceGroupId == rule.sourceGroupId &&
                      r.targetGroupId == rule.targetGroupId &&
                      r.instructions == rule.instructions.trim() &&
                      r.messageFormat == rule.messageFormat.trim() &&
                      r.startDate == rule.startDate,
          )
          .toList();
      if (matches.length != 1) throw StateError('保存結果を特定できません。');
      setState(() {
        _workspace = workspace;
        _select(matches.single);
        _busy = false;
        _notice = '下書きを保存しました。稼働中のルールにはまだ反映していません。';
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _error = '保存結果を確認できませんでした。入力内容は残しています。再読み込みして保存済みの内容を確認してください。';
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final current = DateTime.parse(_date);
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (!mounted || date == null) return;
    setState(() => _date = date.toIso8601String().substring(0, 10));
    _changed();
  }

  Widget _groups({required bool source}) {
    final sourceRows = _workspace!.groups
        .where((g) => g['id'] == _source)
        .toList();
    final company = sourceRows.length == 1
        ? sourceRows.single['company_id']
        : null;
    final groups = _workspace!.groups
        .where(
          (g) => source
              ? g['is_line_source'] == true
              : g['can_post'] == true &&
                    g['id'] != _source &&
                    (company == null || g['company_id'] == company),
        )
        .toList();
    final value = source ? _source : _target;
    final available = groups.any((g) => g['id'] == value);
    return DropdownButtonFormField<String>(
      key: ValueKey('${source ? 'source' : 'target'}:$value'),
      initialValue: available ? value : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: tr(source ? '拾うLINEトーク' : '投稿先のトーク'),
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final group in groups)
          DropdownMenuItem(
            value: group['id'] as String,
            child: Text(
              group['name'] as String,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: _busy
          ? null
          : (value) {
              setState(() {
                if (source) {
                  _source = value ?? '';
                  final sources = _workspace!.groups
                      .where((g) => g['id'] == _source)
                      .toList();
                  final targets = _workspace!.groups
                      .where((g) => g['id'] == _target)
                      .toList();
                  if (_source == _target ||
                      (sources.length == 1 &&
                          targets.length == 1 &&
                          sources.single['company_id'] !=
                              targets.single['company_id'])) {
                    _target = '';
                  }
                } else {
                  _target = value ?? '';
                }
              });
              _changed();
            },
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(title: Text(tr('自動投稿ルール'))),
      body: _workspace == null
          ? Center(
              child: _busy
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(tr(_error ?? '設定を読み込めません。')),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _load,
                            child: Text(tr('再読み込み')),
                          ),
                        ],
                      ),
                    ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.store == null) const LineAttendanceAutomationPanel(),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('この下書きの自動投稿：OFF'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr('変更内容は下書きとして保存します。下書きの保存だけでは、稼働中のルールには反映されません。'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SegmentedButton<LineAutoReplyKind>(
                  segments: [
                    ButtonSegment(
                      value: LineAutoReplyKind.dailyAttendance,
                      label: Text(tr('その1・日ごと')),
                    ),
                    ButtonSegment(
                      value: LineAutoReplyKind.monthlyNote,
                      label: Text(tr('その2・月ごと')),
                    ),
                  ],
                  selected: {
                    _selected?.kind ?? LineAutoReplyKind.dailyAttendance,
                  },
                  onSelectionChanged: _busy || _dirty
                      ? null
                      : (selection) {
                          final kind = selection.single;
                          final saved = _workspace!.rules
                              .where((r) => r.kind == kind)
                              .toList();
                          setState(
                            () => _select(
                              saved.isEmpty
                                  ? _workspace!.initialRule(kind: kind)
                                  : saved.first,
                            ),
                          );
                        },
                ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    _selected?.kind == LineAutoReplyKind.monthlyNote
                        ? '月末を過ぎ、全日分の〆がそろったらチャットのノートに掲載。手当は回数、金額は載せません。'
                        : 'その日の出勤者全員の〆報告がそろったら、トークに投稿。',
                  ),
                ),
                const SizedBox(height: 16),
                if (_workspace!.rules.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    key: ValueKey('rule:${_selected?.id}'),
                    initialValue:
                        _workspace!.rules.any((r) => r.id == _selected?.id)
                        ? _selected?.id
                        : null,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: tr('保存済みのルール')),
                    items: [
                      for (final rule in _workspace!.rules)
                        DropdownMenuItem(
                          value: rule.id,
                          child: Text(rule.name),
                        ),
                    ],
                    onChanged: _busy || _dirty
                        ? null
                        : (id) => setState(
                            () => _select(
                              _workspace!.rules.singleWhere((r) => r.id == id),
                            ),
                          ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _busy || _dirty
                          ? null
                          : () => setState(
                              () => _select(
                                _workspace!.initialRule(kind: _selected!.kind),
                              ),
                            ),
                      icon: const Icon(Icons.add),
                      label: Text(tr('ルールを追加')),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  key: const ValueKey('rule-name'),
                  controller: _name,
                  enabled: !_busy,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: tr('ルール名'),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => _changed(),
                ),
                const SizedBox(height: 12),
                _groups(source: true),
                const SizedBox(height: 16),
                _groups(source: false),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('対象の開始日')),
                  subtitle: Text(_date),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: _busy ? null : _pickDate,
                ),
                Text(tr('開始日より前の報告は対象にしません。')),
                const SizedBox(height: 20),
                TextField(
                  key: const ValueKey('rule-conditions'),
                  controller: _instructions,
                  enabled: !_busy,
                  maxLength: 4000,
                  minLines: 7,
                  maxLines: 18,
                  decoration: InputDecoration(
                    labelText: tr('まとめ方・投稿する条件'),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => _changed(),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('rule-format'),
                  controller: _format,
                  enabled: !_busy,
                  maxLength: 2000,
                  minLines: 3,
                  maxLines: 8,
                  decoration: InputDecoration(
                    labelText: tr('文章の形式'),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => _changed(),
                ),
                const SizedBox(height: 12),
                Text(
                  tr('例（氏名・現場名は仮名です）'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _selected?.kind == LineAutoReplyKind.monthlyNote
                          ? LineAutoReplyRule.monthlyFormat
                          : '12/1（火）6名\n第1現場：山田・佐藤　定時／鉄骨\n第2現場：鈴木　定時\n第3現場：田中・高橋・伊藤　定時\n合計：6名／残業0h',
                    ),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      tr(_error!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (_notice != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(tr(_notice!)),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : _save,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(tr('下書きを保存')),
                ),
                TextButton(
                  onPressed: _busy ? null : _load,
                  child: Text(tr('保存済みの内容を再読み込み')),
                ),
              ],
            ),
    ),
  );
}

import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'company_allowance_identity_repository.dart';
import 'company_allowance_identity_helper.dart';

/// Independent staged page; the company-data entry is added by its owner later.
class CompanyAllowanceIdentityPage extends StatefulWidget {
  const CompanyAllowanceIdentityPage({
    super.key,
    required this.companyId,
    this.repository,
    this.pendingStore,
  });
  final String companyId;
  final CompanyAllowanceIdentityRepository? repository;
  final CompanyAllowanceIdentityPendingStore? pendingStore;
  @override
  State<CompanyAllowanceIdentityPage> createState() =>
      _CompanyAllowanceIdentityPageState();
}

class _CompanyAllowanceIdentityPageState
    extends State<CompanyAllowanceIdentityPage> {
  late final CompanyAllowanceIdentityRepository _repository;
  late final CompanyAllowanceIdentityPendingStore _store;
  CompanyAllowanceIdentityData? _data;
  CompanyAllowanceIdentityPending? _pending;
  int _generation = 0;
  bool _scopeInvalid = false;
  bool _current(int generation) =>
      mounted && !_scopeInvalid && generation == _generation;
  bool _busy = true;
  bool _unavailable = false;
  String? _error;
  List<Map<String, dynamic>> _history = [];
  int? _historyCursor;
  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? SupabaseCompanyAllowanceIdentityRepository();
    _store = widget.pendingStore ?? FileCompanyAllowanceIdentityPendingStore();
    _load();
  }

  @override
  void didUpdateWidget(covariant CompanyAllowanceIdentityPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId ||
        !identical(oldWidget.repository, widget.repository) ||
        !identical(oldWidget.pendingStore, widget.pendingStore)) {
      _generation++;
      _scopeInvalid = true;
      _busy = false;
      _data = null;
      _error = '会社が変わりました。この画面を開き直してください。';
    }
  }

  Future<void> _load() async {
    if (_scopeInvalid) {
      return;
    }
    final generation = ++_generation;
    if (_current(generation)) {
      setState(() {
        _busy = true;
        _data = null;
        _error = null;
        _unavailable = false;
      });
    }
    try {
      final companyId = widget.companyId;
      final pending = await _store.read(companyId);
      if (!_current(generation)) {
        return;
      }
      var data = await _repository.read(companyId);
      _store.actorId();
      if (!_current(generation) || widget.companyId != companyId) {
        return;
      }
      if (pending != null) {
        Map<String, dynamic>? committed;
        for (final entry in data.history) {
          if (pending.matches(entry)) {
            committed = entry;
          }
        }
        if (committed == null) {
          final page = await _repository.history(
            companyId,
            beforeVersion: pending.expectedVersion + 2,
            limit: 1,
          );
          _store.actorId();
          if (!_current(generation)) {
            return;
          }
          for (final entry in page.entries) {
            if (pending.matches(entry)) {
              committed = entry;
            }
          }
        }
        if (committed != null) {
          data = await _repository.read(companyId);
          _store.actorId();
          if (!_current(generation)) {
            return;
          }
          if (!data.adopted || data.version < pending.expectedVersion + 1) {
            throw const FormatException('最新の保存状態を確認できません');
          }
          await _store.clear(pending);
        }
        if (!_current(generation) || widget.companyId != companyId) {
          return;
        }
        setState(() {
          _pending = committed == null ? pending : null;
        });
      } else {
        _pending = null;
      }
      if (!_current(generation)) {
        return;
      }
      setState(() {
        _data = data;
        _unavailable = false;
        _history = data.history.reversed.toList();
        _historyCursor = data.historyBeforeVersion;
        _error = _pending == null ? null : '先の保存結果が確認できません。再送せず保存状態を再確認してください。';
      });
    } on CompanyAllowanceIdentityUnavailable {
      if (_current(generation)) {
        setState(() {
          _unavailable = true;
          _data = null;
        });
      }
    } catch (_) {
      if (_current(generation)) {
        setState(() {
          _data = null;
          _error = '会社手当を読み込めません。権限・接続を確認して再読み込みしてください。';
        });
      }
    } finally {
      if (_current(generation)) {
        setState(() => _busy = false);
      }
    }
  }

  List<CompanyAllowanceSlot> _target(CompanyAllowanceSlot change) => [
    for (final slot in _data!.slots) slot.slot == change.slot ? change : slot,
  ];
  String _summary(List<CompanyAllowanceSlot> slots) => slots
      .map(
        (slot) =>
            '${slot.slot}：${slot.active ? slot.name : SkoLanguageController.tr('未登録')}／${slot.unit}／¥${slot.amountYen}',
      )
      .join('\n');

  Future<void> _write(
    List<CompanyAllowanceSlot> target, {
    CompanyAllowanceSlot? change,
  }) async {
    final generation = _generation;
    final data = _data;
    if (_scopeInvalid ||
        _busy ||
        _pending != null ||
        data == null ||
        data.companyId != widget.companyId) {
      return;
    }
    final adopted = change == null;
    final accepted =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              adopted
                  ? SkoLanguageController.tr("会社手当を確認して登録")
                  : (change.active
                        ? SkoLanguageController.tr("会社手当を保存")
                        : SkoLanguageController.tr("会社手当を廃止")),
            ),
            content: SingleChildScrollView(
              child: Text(
                '${_summary(target)}\n\n${adopted ? SkoLanguageController.tr("現在の3枠をそのまま採用します。既存金額・過去給与は変更しません。") : SkoLanguageController.tr("この内容で会社の手当設定を保存します。別手当への置換は廃止後に再登録してください。")}',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(SkoLanguageController.tr("キャンセル")),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(SkoLanguageController.tr("確認して保存")),
              ),
            ],
          ),
        ) ??
        false;
    if (!accepted ||
        !_current(generation) ||
        _busy ||
        _pending != null ||
        !identical(data, _data) ||
        data.companyId != widget.companyId) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    bool sent = false;
    CompanyAllowanceIdentityPending? journal;
    try {
      final stableIds = <String, String>{};
      for (final item in data.items) {
        if (target.firstWhere((s) => s.slot == item['slot']).active) {
          stableIds[item['slot'].toString()] = item['id'] as String;
        }
      }
      final pending = CompanyAllowanceIdentityPending(
        companyId: data.companyId,
        actorId: _store.actorId(),
        expectedVersion: data.version,
        adoption: adopted,
        slots: target,
        stableIds: stableIds,
      );
      journal = pending;
      await _store.write(pending);
      _store.actorId();
      if (!_current(generation) || widget.companyId != data.companyId) {
        return;
      }
      setState(() => _pending = pending);
      sent = true;
      final result = change == null
          ? await _repository.adopt(data.companyId, data.slots)
          : await _repository.save(data.companyId, data.version, change);
      _store.actorId();
      if (!_current(generation)) {
        return;
      }
      if (!result.adopted ||
          result.version != pending.expectedVersion + 1 ||
          !result.history.any(pending.matches) ||
          !allowanceIdentityEqual(
            result.slots.map((slot) => slot.toJson()).toList(),
            target.map((slot) => slot.toJson()).toList(),
          )) {
        throw const FormatException('保存応答を確認できません');
      }
      await _store.clear(pending);
      if (!_current(generation) || widget.companyId != data.companyId) {
        return;
      }
      setState(() {
        _pending = null;
        _data = result;
        _history = result.history.reversed.toList();
        _historyCursor = result.historyBeforeVersion;
      });
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("会社手当を保存しました"))),
      );
    } catch (error) {
      bool rejected = false;
      if (_current(generation) &&
          sent &&
          journal != null &&
          error is PostgrestException &&
          ['40001', 'PT409', '22023', '42501'].contains(error.code)) {
        try {
          _store.actorId();
          await _store.clear(journal);
          if (!_current(generation)) {
            return;
          }
          _pending = null;
          rejected = true;
        } catch (_) {
          // Keep the persisted journal if its exact record/actor cannot be cleared.
        }
      }
      if (_current(generation)) {
        setState(() {
          _data = null;
          _error = rejected
              ? '保存は受け付けられませんでした。最新の設定を再確認してください。'
              : '保存結果を確認できません。再送せず保存状態を再確認してください。';
        });
      }
    } finally {
      if (_current(generation)) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _edit(CompanyAllowanceSlot slot) async {
    final generation = _generation;
    final data = _data;
    if (_scopeInvalid || _busy || _pending != null || _data == null) {
      return;
    }
    final change = await showTaskPage<CompanyAllowanceSlot>(
      context: context,
      builder: (_) => _CompanyAllowanceSlotEditor(slot: slot),
    );
    if (change != null &&
        _current(generation) &&
        identical(data, _data) &&
        data?.companyId == widget.companyId) {
      await _write(_target(change), change: change);
    }
  }

  Future<void> _moreHistory() async {
    final generation = _generation;
    if (_scopeInvalid || _busy || _historyCursor == null) {
      return;
    }
    setState(() => _busy = true);
    try {
      final companyId = widget.companyId;
      final page = await _repository.history(
        companyId,
        beforeVersion: _historyCursor,
      );
      _store.actorId();
      if (_current(generation) && widget.companyId == companyId) {
        setState(() {
          _history.addAll(page.entries);
          _historyCursor = page.beforeVersion;
        });
      }
    } catch (_) {
      if (_current(generation)) {
        setState(() => _error = '履歴を読み込めません。再読み込みしてください。');
      }
    } finally {
      if (_current(generation)) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final data = _data;
    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr("会社共通手当")),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("会社共通手当の使い方"),
            icon: const Icon(Icons.help_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(SkoLanguageController.tr("会社共通手当の使い方")),
                content: Text(
                  SkoLanguageController.tr(
                    "会社に登録した3枠を一元管理します。改名は同じ手当、廃止後の登録は新しい手当として履歴を残します。保存結果が不明な時は再送せず再確認してください。日報の回数と給与への自動反映はまだ準備中です。",
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(SkoLanguageController.tr("閉じる")),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_unavailable)
                  Text(
                    SkoLanguageController.tr("会社共通手当は準備中です。既存の会社設定をご利用ください。"),
                  ),
                if (_error != null) Text(SkoLanguageController.tr(_error!)),
                OutlinedButton(
                  onPressed: _scopeInvalid ? null : _load,
                  child: Text(SkoLanguageController.tr("保存状態を再確認")),
                ),
                if (data != null && _pending == null && _error == null) ...[
                  if (!data.adopted) ...[
                    Text(SkoLanguageController.tr("登録済みの3枠を確認してから利用を開始します。")),
                    Text(_summary(data.slots)),
                    FilledButton(
                      onPressed: () => _write(data.slots),
                      child: Text(SkoLanguageController.tr("登録済み手当を確認")),
                    ),
                  ] else ...[
                    for (final slot in data.slots)
                      Card(
                        child: ListTile(
                          title: Text(
                            slot.active
                                ? slot.name!
                                : SkoLanguageController.tr("未登録"),
                          ),
                          subtitle: Text(
                            SkoLanguageController.trParams(
                              "単価 ¥{value0}／{value1}",
                              {"value0": slot.amountYen, "value1": slot.unit},
                            ),
                          ),
                          trailing: Wrap(
                            children: [
                              TextButton(
                                onPressed: () => _edit(slot),
                                child: Text(
                                  slot.active
                                      ? SkoLanguageController.tr("編集")
                                      : SkoLanguageController.tr("登録"),
                                ),
                              ),
                              if (slot.active)
                                TextButton(
                                  onPressed: () {
                                    final retired = CompanyAllowanceSlot(
                                      slot: slot.slot,
                                      name: '',
                                      unit: slot.unit,
                                      amountYen: slot.amountYen,
                                    );
                                    _write(_target(retired), change: retired);
                                  },
                                  child: Text(SkoLanguageController.tr("廃止")),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  if (data.adopted)
                    ExpansionTile(
                      title: Text(SkoLanguageController.tr("変更履歴")),
                      children: [
                        for (final entry in _history)
                          ListTile(
                            title: Text(
                              SkoLanguageController.trParams(
                                "版 {value0}：{value1}",
                                {
                                  "value0": entry['version'],
                                  "value1": entry['event'] == 'adopt'
                                      ? SkoLanguageController.tr("初回登録")
                                      : SkoLanguageController.tr("設定変更"),
                                },
                              ),
                            ),
                            subtitle: Text('${entry['changed_at']}'),
                          ),
                        if (_historyCursor != null)
                          TextButton(
                            onPressed: _moreHistory,
                            child: Text(SkoLanguageController.tr("前の履歴を表示")),
                          ),
                      ],
                    ),
                ],
              ],
            ),
    );
  }
}

class _CompanyAllowanceSlotEditor extends StatefulWidget {
  const _CompanyAllowanceSlotEditor({required this.slot});
  final CompanyAllowanceSlot slot;
  @override
  State<_CompanyAllowanceSlotEditor> createState() =>
      _CompanyAllowanceSlotEditorState();
}

class _CompanyAllowanceSlotEditorState
    extends State<_CompanyAllowanceSlotEditor> {
  late final TextEditingController _name;
  late final TextEditingController _unit;
  late final TextEditingController _amount;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.slot.name ?? '');
    _unit = TextEditingController(text: widget.slot.unit);
    _amount = TextEditingController(text: '${widget.slot.amountYen}');
  }

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    _amount.dispose();
    super.dispose();
  }

  String? get _validation {
    final amount = int.tryParse(_amount.text.trim());
    if (_name.text.trim().isEmpty ||
        _name.text.trim().length > 80 ||
        _unit.text.trim().isEmpty ||
        _unit.text.trim().length > 12 ||
        !RegExp(r'^\d{1,10}$').hasMatch(_amount.text.trim()) ||
        amount == null ||
        amount > 2147483647) {
      return '名称・単位・0以上の金額を入力してください';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => TaskPage(
    title: Text(
      widget.slot.active
          ? SkoLanguageController.tr("手当を編集")
          : SkoLanguageController.tr("手当を登録"),
    ),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("手当名"),
            ),
            onChanged: (_) => setState(() {}),
          ),
          TextField(
            controller: _unit,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("単位"),
            ),
            onChanged: (_) => setState(() {}),
          ),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("単価（円）"),
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (_validation != null) Text(SkoLanguageController.tr(_validation!)),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(SkoLanguageController.tr("キャンセル")),
      ),
      FilledButton(
        onPressed: _validation != null
            ? null
            : () => Navigator.pop(
                context,
                CompanyAllowanceSlot(
                  slot: widget.slot.slot,
                  name: _name.text.trim(),
                  unit: _unit.text.trim(),
                  amountYen: int.parse(_amount.text.trim()),
                ),
              ),
        child: Text(SkoLanguageController.tr("内容を確認")),
      ),
    ],
  );
}

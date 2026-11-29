import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import 'resident_tax_repository.dart';

class ResidentTaxSection extends StatefulWidget {
  const ResidentTaxSection({
    super.key,
    required this.workerId,
    required this.canEdit,
    required this.legacyAmount,
    this.companyId,
    this.repository,
    this.month,
    this.onEditingChanged,
  });
  final String workerId;
  final String? companyId;
  final bool canEdit;
  final num legacyAmount;
  final String? month;
  final ValueChanged<bool>? onEditingChanged;
  final ResidentTaxRepository? repository;
  @override
  State<ResidentTaxSection> createState() => _ResidentTaxSectionState();
}

class _ResidentTaxSectionState extends State<ResidentTaxSection> {
  late ResidentTaxRepository _repository;
  final _amount = TextEditingController();
  final _start = TextEditingController();
  ResidentTaxData? _data;
  ResidentTaxState? _pendingSave;
  bool _dirty = false;
  bool _busy = false;
  bool _loading = false;
  int _generation = 0;
  String? _error;
  String? _result;
  late String _month;
  @override
  void initState() {
    super.initState();
    final now = DateTime.now().toUtc().add(const Duration(hours: 9));
    _month =
        widget.month ??
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-01';
    _repository = widget.repository ?? SupabaseResidentTaxRepository();
    _load();
  }

  @override
  void didUpdateWidget(covariant ResidentTaxSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workerId != widget.workerId ||
        oldWidget.companyId != widget.companyId ||
        oldWidget.repository != widget.repository ||
        oldWidget.month != widget.month) {
      _repository = widget.repository ?? SupabaseResidentTaxRepository();
      if (widget.month != null) {
        _month = widget.month!;
      }
      _data = null;
      _result = null;
      _pendingSave = null;
      _load();
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _start.dispose();
    super.dispose();
  }

  void _notifyEditing() {
    if (widget.onEditingChanged == null) return;
    // Loading can begin while the parent is building a new month.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onEditingChanged?.call(_dirty || _busy || _pendingSave != null);
      }
    });
  }

  void _markEdited(String _) {
    _dirty = true;
    _notifyEditing();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _loading = true;
      _error = null;
    });
    _notifyEditing();
    try {
      final data = await _repository.read(
        widget.workerId,
        _month,
        companyId: widget.companyId,
      );
      if (!mounted || generation != _generation) {
        return;
      }
      _amount.text = data.amount.toString();
      _start.text = _month.substring(0, 7);
      setState(() {
        _data = data;
        _dirty = false;
        if (_pendingSave != null &&
            residentTaxStateMatches(data.state, _pendingSave!)) {
          _pendingSave = null;
          _result = '住民税の保存を確認しました';
        }
      });
    } catch (_) {
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _data = null;
        _error = '住民税設定を取得できません。再読み込みしてください。';
      });
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _loading = false;
        });
        _notifyEditing();
      }
    }
  }

  Future<void> _save({bool restoreLegacy = false}) async {
    final data = _data;
    if (_busy || _pendingSave != null || !widget.canEdit || data == null) {
      return;
    }
    final generation = _generation;
    final amount = int.tryParse(_amount.text.trim());
    if (!restoreLegacy &&
        (amount == null || amount < 0 || amount > 2147483647)) {
      setState(() => _error = '月額は0以上の整数で入力してください');
      return;
    }
    String month;
    try {
      month = restoreLegacy
          ? _month
          : validateResidentTaxMonth('${_start.text.trim()}-01');
    } on FormatException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    List<ResidentTaxEntry> entries;
    try {
      entries = restoreLegacy
          ? <ResidentTaxEntry>[]
          : residentTaxEntriesWithMonth(
              data.state?.entries ?? [],
              ResidentTaxEntry(month: month, amount: amount!),
            );
    } on FormatException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    final cutover = restoreLegacy ? null : entries.first.month;
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    _notifyEditing();
    try {
      final confirmed =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(
                restoreLegacy
                    ? SkoLanguageController.tr("従来の固定額に戻す")
                    : SkoLanguageController.tr("住民税を保存"),
              ),
              content: Text(
                restoreLegacy
                    ? SkoLanguageController.trParams(
                        "開始年月の設定を解除し、従来の月額{value0}円を使用します。確認対象年月は{value1}です。未確定給与は従来の固定額で再計算されます。過去の確定給与は変更しません。",
                        {
                          "value0": widget.legacyAmount.toStringAsFixed(0),
                          "value1": _month.substring(0, 7),
                        },
                      )
                    : SkoLanguageController.trParams(
                        "{value0}から月額{value1}円を設定します。\n月額設定の開始は{value2}です。それより前は従来の固定額を使用します。\n\n住民税はこの操作で個別に保存されます。過去の確定給与は変更しません。",
                        {
                          "value0": month.substring(0, 7),
                          "value1": amount,
                          "value2": cutover!.substring(0, 7),
                        },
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
      if (!mounted ||
          generation != _generation ||
          !confirmed ||
          !widget.canEdit) {
        return;
      }
      setState(() {
        _loading = true;
        _pendingSave = ResidentTaxState(
          version: (data.state?.version ?? 0) + 1,
          mode: restoreLegacy ? 'legacy' : 'timeline',
          cutover: cutover,
          entries: entries,
          updatedBy: '',
          updatedAt: '',
        );
      });
      await _repository.save(
        companyId: data.companyId,
        workerId: widget.workerId,
        expectedVersion: data.state?.version ?? 0,
        mode: restoreLegacy ? 'legacy' : 'timeline',
        cutover: cutover,
        entries: entries,
      );
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _pendingSave = null;
        _result = '住民税を保存しました';
      });
      await _load();
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '保存結果を確認できません。再読み込みして確認してください。');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _loading = false;
        });
        _notifyEditing();
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) Text(SkoLanguageController.tr(_error!)),
      if (_result != null) Text(SkoLanguageController.tr(_result!)),
      if (_pendingSave != null)
        Text(SkoLanguageController.tr("保存結果の確認が必要です。住民税を再読み込みしてください。")),
      if (_data != null) ...[
        Text(
          SkoLanguageController.trParams("{value0}の住民税：{value1}円", {
            "value0": _month.substring(0, 7),
            "value1": _data!.amount,
          }),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          _data!.mode == 'legacy'
              ? SkoLanguageController.tr("従来の固定額を適用中")
              : SkoLanguageController.trParams("{value0}からの月額を適用中", {
                  "value0": _data!.effectiveMonth!.substring(0, 7),
                }),
        ),
        const SizedBox(height: 8),
        Container(
          key: const ValueKey('resident-tax-notice-input'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.primary.withValues(alpha: 0.05),
            border: Border.all(
              color: Theme.of(context).colorScheme.primary,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.edit_note,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      SkoLanguageController.tr("住民税の通知額を入力"),
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                SkoLanguageController.tr(
                  "原則、毎年6月の給与から切り替えます。通知書の各月額を確認してください。",
                ),
              ),
              const SizedBox(height: 4),
              Text(
                SkoLanguageController.tr("6月と7月以降で金額が違う場合は、開始月を分けて登録してください。"),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final amountField = TextField(
                    key: const ValueKey('resident-amount'),
                    controller: _amount,
                    onChanged: _markEdited,
                    enabled: widget.canEdit && !_busy && _pendingSave == null,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("月額（円）"),
                      filled: true,
                      border: OutlineInputBorder(),
                    ),
                  );
                  final startField = TextField(
                    key: const ValueKey('resident-start'),
                    controller: _start,
                    onChanged: _markEdited,
                    enabled: widget.canEdit && !_busy && _pendingSave == null,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("開始年月（YYYY-MM）"),
                      filled: true,
                      border: OutlineInputBorder(),
                    ),
                  );
                  if (constraints.maxWidth < 400) {
                    return Column(
                      children: [
                        amountField,
                        const SizedBox(height: 12),
                        startField,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: amountField),
                      const SizedBox(width: 12),
                      Expanded(child: startField),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: widget.canEdit && !_busy && _pendingSave == null
                    ? () => _save()
                    : null,
                child: Text(SkoLanguageController.tr("住民税だけ保存")),
              ),
              Text(SkoLanguageController.tr("登録した月額は、次の変更開始月まで継続します。")),
            ],
          ),
        ),
        ExpansionTile(
          title: Text(SkoLanguageController.tr("予約・履歴・従来設定")),
          children: [
            if (_data!.state == null)
              Text(SkoLanguageController.tr("開始年月の設定はまだ登録されていません")),
            for (final entry in _data!.state?.entries ?? <ResidentTaxEntry>[])
              ListTile(
                title: Text(
                  SkoLanguageController.trParams("{value0}から {value1}円", {
                    "value0": entry.month.substring(0, 7),
                    "value1": entry.amount,
                  }),
                ),
              ),
            ListTile(
              title: Text(
                SkoLanguageController.trParams("従来の固定月額 {value0}円", {
                  "value0": widget.legacyAmount.toStringAsFixed(0),
                }),
              ),
            ),
            TextButton(
              onPressed:
                  widget.canEdit &&
                      !_busy &&
                      _pendingSave == null &&
                      _data!.state?.mode == 'timeline'
                  ? () => _save(restoreLegacy: true)
                  : null,
              child: Text(SkoLanguageController.tr("従来の固定額に戻す")),
            ),
            for (final row in _data!.history)
              ListTile(
                title: Text(
                  SkoLanguageController.trParams("変更者 {value0}", {
                    "value0": row['actor_id'],
                  }),
                ),
                subtitle: Text(
                  SkoLanguageController.trParams("変更日時 {value0}", {
                    "value0": row['changed_at'],
                  }),
                ),
              ),
          ],
        ),
      ],
      TextButton(
        onPressed: _busy ? null : _load,
        child: Text(SkoLanguageController.tr("住民税を再読み込み")),
      ),
    ],
  );
}

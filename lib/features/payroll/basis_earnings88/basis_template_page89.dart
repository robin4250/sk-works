import '../../../branding/company_logo_text113.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../international/language_controller.dart';
import 'basis_template_contract89.dart';
import 'basis_template_gateway89.dart';
import 'basis_month_picker89.dart';

String templateReason89(String code) {
  final en = SkoLanguageController.isEnglish;
  final messages = <String, List<String>>{
    'viewer': ['閲覧者は対象外です。', 'Viewers are not eligible.'],
    'worker_not_employee': [
      '従業員として登録された方が対象です。',
      'Only registered employees are eligible.',
    ],
    'worker_inactive': ['現在有効な従業員ではありません。', 'This employee is not active.'],
    'retired': ['退職済みのため対象外です。', 'Retired employees are not eligible.'],
    'company_excluded': [
      '会社の設定で対象から外しています。',
      'Excluded by the company setting.',
    ],
    'special_salary': [
      '特別手当の対象者は、この共通セットの対象外です。',
      'Special-allowance recipients are outside this common set.',
    ],
    'policy_disabled': [
      '会社の共通項目セットを有効にして保存してください。',
      'Enable and save the company item set first.',
    ],
    'template_catalog_inactive': [
      '停止中の会社項目があります。項目の設定を確認してください。',
      'A company item is inactive. Review the item settings.',
    ],
    'template_ambiguous_existing_origin': [
      '同じ名前・単位の登録済み項目があります。重複を避けるため個人設定を確認してください。',
      'An existing item has the same name and unit. Review personal settings to avoid duplicates.',
    ],
    'template_unit_limit': [
      '登録できる項目数の上限です。個人の項目を確認してください。',
      'The item limit has been reached. Review the personal items.',
    ],
    'protected_payroll': [
      '確定済みの明細を保護しています。対象勤務月を確認してください。',
      'A finalized statement is protected. Review the work months.',
    ],
    'template_source_conflict': [
      '設定が更新されました。再読み込みして、もう一度確認してください。',
      'Settings changed. Reload and review again.',
    ],
    'template_target_busy_retry': [
      'ほかの更新処理中です。少し待って再読み込みしてください。',
      'Another update is in progress. Wait briefly, then reload.',
    ],
  };
  return messages[code]?[en ? 1 : 0] ??
      (en
          ? 'Review the company settings, employee and work month.'
          : '会社の設定・対象者・勤務月を確認してください。');
}

class BasisTemplatePage89 extends StatefulWidget {
  const BasisTemplatePage89({
    super.key,
    required this.gateway,
    required this.month,
  });
  final BasisTemplateGateway89 gateway;
  final String month;
  @override
  State<BasisTemplatePage89> createState() => _BasisTemplatePage89State();
}

class _BasisTemplatePage89State extends State<BasisTemplatePage89> {
  TemplateWorkspace89? _value;
  bool _loading = true, _busy = false, _uncertain = false, _enabled = false;
  final _catalog = <String>{}, _excluded = <String>{};
  String? _message;
  int _generation = 0;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  bool _selectableWorker89(TemplateWorker89 worker) =>
      worker.eligible ||
      (worker.excludedByPolicy && worker.exclusionReason == 'company_excluded');
  bool get _editable =>
      !_loading &&
      !_busy &&
      !_uncertain &&
      _value?.canEdit == true &&
      widget.gateway.currentForTemplate(_value!);
  bool get _changed =>
      _value != null &&
      (_enabled != _value!.policy.enabled ||
          !setEquals(_catalog, _value!.policy.catalogIds.toSet()) ||
          !setEquals(_excluded, _value!.policy.excludedWorkerIds.toSet()));
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _value = null;
      _message = null;
    });
    try {
      final value = await widget.gateway.loadTemplate(widget.month);
      if (!mounted ||
          generation != _generation ||
          !widget.gateway.currentForTemplate(value)) {
        return;
      }
      setState(() {
        _value = value;
        _loading = false;
        _uncertain = false;
        _enabled = value.policy.enabled;
        _catalog
          ..clear()
          ..addAll(value.policy.catalogIds);
        _excluded
          ..clear()
          ..addAll(value.policy.excludedWorkerIds);
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _message = tr(
            '項目セットを確認できません。本人確認・会社・勤務月を確認して再読み込みしてください。',
            'Unable to verify the item set. Check authorization, company and work month, then reload.',
          );
        });
      }
    }
  }

  Future<void> _save() async {
    final value = _value;
    if (value == null || !_editable) {
      _stale();
      return;
    }
    final enabled = _enabled,
        catalog = _catalog.toList()..sort(),
        excluded = _excluded.toList()..sort();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: CompanyLogoText113(tr('会社の項目セットを保存しますか？', 'Save the company item set?')),
        content: CompanyLogoText113(
          '${value.companyName}\n${value.month.substring(0, 7)}\n${tr('既存の従業員の項目・金額はまだ変更しません。', 'Existing employees’ items and amounts will not be changed yet.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: CompanyLogoText113(tr('キャンセル', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: CompanyLogoText113(tr('設定を保存', 'Save settings')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (!_editable || !identical(value, _value)) {
      _stale();
      return;
    }
    final generation = ++_generation;
    setState(() => _busy = true);
    try {
      final receipt = await widget.gateway.saveTemplate(
        value,
        enabled: enabled,
        catalogIds: catalog,
        excludedWorkerIds: excluded,
      );
      if (!mounted ||
          generation != _generation ||
          !widget.gateway.currentForTemplate(receipt.workspace)) {
        return;
      }
      final next = receipt.workspace;
      setState(() {
        _value = next;
        _enabled = next.policy.enabled;
        _catalog
          ..clear()
          ..addAll(next.policy.catalogIds);
        _excluded
          ..clear()
          ..addAll(next.policy.excludedWorkerIds);
        _busy = false;
        _message = tr(
          '新規従業員の設定を保存しました。既存の従業員は下の確認から追加できます。',
          'New-employee settings saved. Use the review below to add items for existing employees.',
        );
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: CompanyLogoText113(_message!)));
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _uncertain = true;
          _message = tr(
            '保存結果を確認できません。繰り返し保存せず、再読み込みで保存状態を確認してください。',
            'The save result is unknown. Do not repeat the save; reload to check the saved state.',
          );
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: CompanyLogoText113(_message!)));
      }
    }
  }

  void _stale() {
    if (!mounted) return;
    setState(() {
      _value = null;
      _message = tr(
        '状態が変わりました。再読み込みしてください。',
        'Your authorization changed. Reload this page.',
      );
    });
  }

  Future<void> _openApply() async {
    final value = _value;
    if (value == null || !_editable) {
      _stale();
      return;
    }
    if (_changed) {
      setState(
        () => _message = tr(
          '先に会社の項目セットの設定を保存してください。',
          'Save the company item-set settings first.',
        ),
      );
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            BasisTemplateApplyPage89(gateway: widget.gateway, workspace: value),
      ),
    );
    if (mounted && saved == true) {
      await _load();
      if (mounted) {
        setState(
          () => _message = tr(
            '足りない項目を0円で追加しました。既存の金額は変更していません。',
            'Missing items were added at zero yen. Existing amounts were not changed.',
          ),
        );
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: CompanyLogoText113(_message!)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final value = _value;
    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(tr('日手当の共通項目セット', 'Common allowance item set')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CompanyLogoText113(widget.month.substring(0, 7)),
            CompanyLogoText113(
              tr(
                '会社の項目を従業員に0円でそろえます。現在の項目・金額は保持します。',
                'Give employees the same company items at zero yen while retaining existing items and amounts.',
              ),
            ),
            if (_loading || _busy) const LinearProgressIndicator(),
            if (_message != null) CompanyLogoText113(_message!),
            TextButton.icon(
              onPressed: _loading || _busy ? null : _load,
              icon: const Icon(Icons.refresh),
              label: CompanyLogoText113(tr('再読み込み', 'Reload')),
            ),
            if (value != null) ...[
              CompanyLogoText113(
                value.companyName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        key: const ValueKey('template-enabled89'),
                        contentPadding: EdgeInsets.zero,
                        title: CompanyLogoText113(
                          tr(
                            '新しい従業員へ自動でそろえる',
                            'Automatically add the set for new employees',
                          ),
                        ),
                        subtitle: CompanyLogoText113(
                          tr(
                            '登録承認後の従業員が対象です。閲覧者や特別手当の対象者は含めません。',
                            'Applies after employee registration approval. Viewers and special-allowance recipients are excluded.',
                          ),
                        ),
                        value: _enabled,
                        onChanged: _editable
                            ? (v) => setState(() => _enabled = v)
                            : null,
                      ),
                      CompanyLogoText113(
                        tr('そろえる会社項目', 'Company items to include'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      TextButton(
                        onPressed: _editable
                            ? () => setState(
                                () => _catalog.addAll(
                                  value.catalog
                                      .where((i) => i.active)
                                      .map((i) => i.id),
                                ),
                              )
                            : null,
                        child: CompanyLogoText113(
                          tr('有効な項目をすべて選択', 'Select all active items'),
                        ),
                      ),
                      for (final item in value.catalog)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: CompanyLogoText113(
                            item.active
                                ? item.name
                                : '${item.name}${tr('（停止中）', ' (inactive)')}',
                          ),
                          subtitle: CompanyLogoText113(switch (item.unit) {
                            'hour' => tr('時間', 'Hour'),
                            'day' => tr('日', 'Day'),
                            'month' => tr('月', 'Month'),
                            _ => tr('単位を確認してください', 'Review the unit'),
                          }),
                          value: _catalog.contains(item.id),
                          onChanged:
                              _editable &&
                                  (item.active || _catalog.contains(item.id))
                              ? (v) => setState(
                                  () => v == true
                                      ? _catalog.add(item.id)
                                      : _catalog.remove(item.id),
                                )
                              : null,
                        ),
                      if (value.catalog.isEmpty)
                        CompanyLogoText113(
                          tr(
                            '先に会社の項目名を登録してください。',
                            'Register company item names first.',
                          ),
                        ),
                      ExpansionTile(
                        title: CompanyLogoText113(
                          tr('対象・除外する従業員', 'Included and excluded employees'),
                        ),
                        children: [
                          for (final worker in value.workers)
                            CheckboxListTile(
                              title: CompanyLogoText113(worker.name),
                              subtitle: CompanyLogoText113(
                                _selectableWorker89(worker)
                                    ? tr(
                                        '対象にする場合はチェックを入れます。',
                                        'Check to include this employee.',
                                      )
                                    : templateReason89(
                                        worker.exclusionReason ?? '',
                                      ),
                              ),
                              value:
                                  _selectableWorker89(worker) &&
                                  !_excluded.contains(worker.id),
                              onChanged:
                                  _editable && _selectableWorker89(worker)
                                  ? (v) => setState(
                                      () => v == true
                                          ? _excluded.remove(worker.id)
                                          : _excluded.add(worker.id),
                                    )
                                  : null,
                            ),
                        ],
                      ),
                      FilledButton(
                        key: const ValueKey('template-policy-save89'),
                        onPressed: _editable ? _save : null,
                        child: CompanyLogoText113(
                          tr('新規従業員の設定を保存', 'Save new-employee settings'),
                        ),
                      ),
                      CompanyLogoText113(
                        tr(
                          'この保存だけで既存の従業員の項目・金額は変更しません。',
                          'Saving here does not change existing employees’ items or amounts.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CompanyLogoText113(
                        tr(
                          '登録済みの従業員にもそろえる',
                          'Add the set for existing employees',
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      CompanyLogoText113(
                        tr(
                          '対象勤務月と従業員を確認して、足りない項目だけ0円で追加します。給与明細は新規作成しません。',
                          'Review work months and employees, then add only missing items at zero yen. No payroll statements are created.',
                        ),
                      ),
                      if (_changed)
                        CompanyLogoText113(
                          tr(
                            '先に上の設定を保存してください。',
                            'Save the settings above first.',
                          ),
                        ),
                      FilledButton.icon(
                        key: const ValueKey('template-existing-review89'),
                        onPressed:
                            _editable &&
                                !_changed &&
                                value.policy.configured &&
                                value.policy.catalogIds.isNotEmpty
                            ? _openApply
                            : null,
                        icon: const Icon(Icons.preview),
                        label: CompanyLogoText113(
                          tr(
                            '対象月・従業員を選んで確認',
                            'Choose work months and employees',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class BasisTemplateApplyPage89 extends StatefulWidget {
  const BasisTemplateApplyPage89({
    super.key,
    required this.gateway,
    required this.workspace,
  });
  final BasisTemplateGateway89 gateway;
  final TemplateWorkspace89 workspace;
  @override
  State<BasisTemplateApplyPage89> createState() =>
      _BasisTemplateApplyPage89State();
}

class _BasisTemplateApplyPage89State extends State<BasisTemplateApplyPage89> {
  late final _months = <String>{widget.workspace.month};
  late final _workers = <String>{
    for (final worker in widget.workspace.workers)
      if (worker.eligible && !worker.excludedByPolicy) worker.id,
  };
  TemplatePreview89? _preview;
  bool _busy = false, _uncertain = false;
  String? _message;
  int _generation = 0;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  bool get _current => widget.gateway.currentForTemplate(widget.workspace);
  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  void _change(VoidCallback edit) => setState(() {
    edit();
    _preview = null;
    _message = null;
  });
  Future<void> _addMonth() async {
    final initial = DateTime.parse(widget.workspace.month);
    final value = await showDialog<DateTime>(
      context: context,
      builder: (_) => BasisMonthPicker89(
        initial: initial,
        lastYear: initial.year + 10,
        selected: Set.of(_months),
      ),
    );
    if (!mounted || value == null || _busy || _uncertain) return;
    _change(
      () => _months.add(
        '${value.year}-${value.month.toString().padLeft(2, '0')}-01',
      ),
    );
  }

  String get _previous {
    final first =
        (_months.toList()..sort()).firstOrNull ?? widget.workspace.month;
    final d = DateTime.parse(first);
    final p = DateTime(d.year, d.month - 1);
    return '${p.year}-${p.month.toString().padLeft(2, '0')}-01';
  }

  Future<void> _calculate() async {
    if (_busy || _uncertain || _months.isEmpty || _workers.isEmpty) return;
    if (!_current) {
      setState(
        () => _message = tr(
          '状態が変わりました。元の画面で再読み込みしてください。',
          'Your authorization changed. Go back and reload.',
        ),
      );
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _preview = null;
      _message = null;
    });
    try {
      final months = _months.toList()..sort(),
          workers = _workers.toList()..sort();
      final value = await widget.gateway.previewTemplate(months, workers);
      if (!mounted ||
          generation != _generation ||
          !widget.gateway.currentForTemplatePreview(value)) {
        return;
      }
      setState(() {
        _preview = value;
        _busy = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _message = tr(
            '追加内容を確認できません。会社の設定・対象者・勤務月を確認し、元の画面で再読み込みしてください。',
            'Unable to verify additions. Check company settings, employees and work months, then go back and reload.',
          );
        });
      }
    }
  }

  Future<void> _apply() async {
    final value = _preview;
    if (_busy ||
        _uncertain ||
        value == null ||
        !value.canApply ||
        !widget.gateway.currentForTemplatePreview(value)) {
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: CompanyLogoText113(
          tr('不足項目だけ0円で追加しますか？', 'Add only missing items at zero yen?'),
        ),
        content: CompanyLogoText113(
          '${value.companyName}\n${value.months.map((m) => m.substring(0, 7)).join(' / ')}\n${tr('既存の項目・金額は変更せず、明細は新規作成しません。既に保存済みの後続設定にも不足分を0円で引き継ぎます。新しい未来の設定版は作りません。', 'Existing items and amounts stay unchanged. No statements will be created. Missing zero-yen items also carry into already-saved later settings; no new future versions are created.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: CompanyLogoText113(tr('キャンセル', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: CompanyLogoText113(tr('0円で追加', 'Add at zero yen')),
          ),
        ],
      ),
    );
    if (ok != true ||
        !mounted ||
        !identical(value, _preview) ||
        !widget.gateway.currentForTemplatePreview(value)) {
      return;
    }
    final generation = ++_generation;
    setState(() => _busy = true);
    try {
      await widget.gateway.applyTemplate(value);
      if (mounted && generation == _generation) Navigator.pop(context, true);
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _uncertain = true;
          _message = tr(
            '追加結果を確認できません。繰り返し実行せず、元の画面で再読み込みしてください。',
            'The result is unknown. Do not repeat this operation; go back and reload.',
          );
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: CompanyLogoText113(_message!)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final preview = _preview;
    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(tr('不足項目の追加を確認', 'Review missing-item additions')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CompanyLogoText113(
              widget.workspace.companyName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            CompanyLogoText113(
              tr('適用する勤務月', 'Work months to apply'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final month in _months.toList()..sort())
                  InputChip(
                    label: CompanyLogoText113(month.substring(0, 7)),
                    onDeleted: _busy || _uncertain
                        ? null
                        : () => _change(() => _months.remove(month)),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _busy || _uncertain ? null : _addMonth,
                  child: CompanyLogoText113(tr('年・月を選んで追加', 'Choose year and month')),
                ),
                OutlinedButton(
                  onPressed:
                      _busy ||
                          _uncertain ||
                          DateTime.parse(_previous).year < 2000
                      ? null
                      : () => _change(() => _months.add(_previous)),
                  child: CompanyLogoText113(
                    tr(
                      '${_previous.substring(0, 7)}を追加',
                      'Add ${_previous.substring(0, 7)}',
                    ),
                  ),
                ),
              ],
            ),
            CompanyLogoText113(
              tr('対象の従業員', 'Employees to include'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final worker in widget.workspace.workers)
              CheckboxListTile(
                title: CompanyLogoText113(worker.name),
                subtitle: worker.eligible && !worker.excludedByPolicy
                    ? null
                    : CompanyLogoText113(
                        templateReason89(
                          worker.exclusionReason ?? 'company_excluded',
                        ),
                      ),
                value: _workers.contains(worker.id),
                onChanged:
                    !_busy &&
                        !_uncertain &&
                        worker.eligible &&
                        !worker.excludedByPolicy
                    ? (v) => _change(
                        () => v == true
                            ? _workers.add(worker.id)
                            : _workers.remove(worker.id),
                      )
                    : null,
              ),
            FilledButton(
              key: const ValueKey('template-preview89'),
              onPressed:
                  _busy || _uncertain || _months.isEmpty || _workers.isEmpty
                  ? null
                  : _calculate,
              child: CompanyLogoText113(tr('不足する項目を確認', 'Review missing items')),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_message != null) CompanyLogoText113(_message!),
            if (preview != null) ...[
              CompanyLogoText113(
                tr('確認結果', 'Review result'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              CompanyLogoText113(
                tr(
                  '選択した勤務月での不足：${preview.summary['missing_origin_months']}件。保存済みの後続設定にも不足分を0円で引き継ぎます。既存金額の変更・明細新規作成なし。',
                  'Missing in selected work months: ${preview.summary['missing_origin_months']} item-months. Missing zero-yen items also carry into already-saved later settings. No existing amount changes or new statements.',
                ),
              ),
              for (final row in preview.rows)
                Card(
                  child: ListTile(
                    title: CompanyLogoText113(
                      '${row.workerName} / ${row.month.substring(0, 7)}',
                    ),
                    subtitle: CompanyLogoText113(
                      [
                        tr(
                          '追加する項目：${row.missingCount}',
                          'Missing items: ${row.missingCount}',
                        ),
                        ...row.missingItems.map((i) => i.name),
                        ...row.blockedReasons.map(templateReason89),
                        if (row.exclusionReason != null)
                          templateReason89(row.exclusionReason!),
                      ].join('\n'),
                    ),
                  ),
                ),
              for (final code in preview.blockingReasons)
                CompanyLogoText113(templateReason89(code)),
              FilledButton(
                key: const ValueKey('template-apply89'),
                onPressed:
                    _busy ||
                        _uncertain ||
                        !preview.canApply ||
                        !widget.gateway.currentForTemplatePreview(preview)
                    ? null
                    : _apply,
                child: CompanyLogoText113(
                  tr('不足項目だけ0円で追加', 'Add only missing items at zero yen'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

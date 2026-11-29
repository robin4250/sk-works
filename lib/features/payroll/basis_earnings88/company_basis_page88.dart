import '../../../branding/company_logo_text113.dart';
import 'package:flutter/material.dart';

import '../../../data/supabase_backend.dart';
import '../../../international/language_controller.dart';
import '../../auth/secondary_protected_page.dart';
import '../common_allowance_entry_access.dart';
import 'basis_earnings_model88.dart';
import 'company_basis_contract88.dart';
import 'company_basis_gateway88.dart';
import 'basis_people_page88.dart';
import 'basis_template_gateway89.dart';
import 'basis_template_page89.dart';

class CompanyBasisEntryPage88 extends StatefulWidget {
  const CompanyBasisEntryPage88({
    super.key,
    required this.companyId,
    this.initialMonth,
  });
  final String companyId;
  final DateTime? initialMonth;
  @override
  State<CompanyBasisEntryPage88> createState() =>
      _CompanyBasisEntryPage88State();
}

class _CompanyBasisEntryPage88State extends State<CompanyBasisEntryPage88> {
  late final CommonAllowanceEntryAccess _entry = CommonAllowanceEntryAccess(
    SupabaseBackend.client,
    widget.companyId,
  );
  late final BasisCompanyGateway88 _gateway = SupabaseBasisCompanyGateway88(
    SupabaseBackend.client,
    _entry,
  );
  @override
  Widget build(BuildContext context) => SecondaryProtectedPage(
    title: '基本給に含める支給',
    entryAccess: () => _entry,
    child: CompanyBasisPage88(
      gateway: _gateway,
      initialMonth: widget.initialMonth,
    ),
  );
}

class CompanyBasisPage88 extends StatefulWidget {
  const CompanyBasisPage88({
    super.key,
    required this.gateway,
    this.initialMonth,
    this.settingsOnly = false,
  });
  final BasisCompanyGateway88 gateway;
  final DateTime? initialMonth;
  final bool settingsOnly;
  @override
  State<CompanyBasisPage88> createState() => _CompanyBasisPage88State();
}

class _CompanyBasisPage88State extends State<CompanyBasisPage88> {
  late DateTime _month;
  BasisCompanyWorkspace88? _value;
  bool _loading = true, _saving = false, _uncertain = false;
  String? _error, _message;
  int _generation = 0;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  String get month =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}-01';
  bool get _editable =>
      !_loading &&
      !_saving &&
      !_uncertain &&
      _value?.canEdit == true &&
      widget.gateway.currentFor(_value!);
  @override
  void initState() {
    super.initState();
    final d = widget.initialMonth ?? DateTime.now();
    _month = DateTime(d.year, d.month);
    _load();
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  Future<void> _load() async {
    final g = ++_generation;
    setState(() {
      _loading = true;
      _value = null;
      _error = null;
    });
    try {
      final v = await widget.gateway.load(month);
      if (!mounted || g != _generation || !widget.gateway.currentFor(v)) return;
      setState(() {
        _value = v;
        _loading = false;
        _uncertain = false;
      });
    } catch (_) {
      if (!mounted || g != _generation) return;
      setState(() {
        _loading = false;
        _error = tr(
          '会社設定を確認できません。本人確認と対象月を確認して再読み込みしてください。',
          'Unable to verify company settings. Check your authorization and month, then reload.',
        );
      });
    }
  }

  Future<void> _changeMonth(int offset) async {
    if (_saving) return;
    setState(() => _month = DateTime(_month.year, _month.month + offset));
    await _load();
  }

  Future<bool> _save(Map<String, dynamic> operation) async {
    final v = _value;
    if (v == null || !_editable) {
      if (v != null && !widget.gateway.currentFor(v) && mounted) {
        setState(() {
          _value = null;
          _error = tr(
            '状態が変わりました。本人確認後に再読み込みしてください。',
            'Your authorization changed. Verify your identity and reload.',
          );
        });
      }
      return false;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: CompanyLogoText113(tr('会社の設定を登録しますか？', 'Save company settings?')),
        content: CompanyLogoText113(
          '${v.companyName}\n${v.month.substring(0, 7)}\n${tr('確定済みの明細は変更しません。', 'Finalized statements will remain unchanged.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: CompanyLogoText113(tr('キャンセル', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: CompanyLogoText113(tr('登録', 'Save')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || !_editable || !identical(v, _value)) {
      return false;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final g = ++_generation;
    try {
      final r = await widget.gateway.save(v, operation);
      if (!mounted ||
          g != _generation ||
          !widget.gateway.currentFor(r.workspace)) {
        return false;
      }
      setState(() {
        _value = r.workspace;
        _saving = false;
        _message = tr(
          '登録しました。再計算 ${r.counts['recalculated']}件・保護済み ${r.counts['protected']}件・確認が必要 ${r.counts['blocked']}件。',
          'Saved. Recalculated: ${r.counts['recalculated']}; protected: ${r.counts['protected']}; needs review: ${r.counts['blocked']}.',
        );
      });
      return true;
    } catch (_) {
      if (mounted && g == _generation) {
        setState(() {
          _saving = false;
          _uncertain = true;
          _error = tr(
            '登録結果を確認できません。重複登録を避けるため、再読み込みで保存状態を確認してください。',
            'The save result could not be verified. Reload to check the saved state before trying again.',
          );
        });
      }
      return false;
    }
  }

  Future<void> _editItem(
    BasisEarningUnit88 unit, [
    BasisCompanyItem88? item,
  ]) async {
    if (!_editable) {
      final v = _value;
      if (v != null && !widget.gateway.currentFor(v)) {
        setState(() {
          _value = null;
          _error = tr(
            '状態が変わりました。本人確認後に再読み込みしてください。',
            'Your authorization changed. Verify your identity and reload.',
          );
        });
      }
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _CompanyBasisItemEditor88(
          unit: unit,
          item: item,
          canSave: () => _editable,
          save: (name, active) => _save({
            'operation': 'catalog_upsert',
            'item': {
              'id': item?.id,
              'name': name,
              'unit': unit.name,
              'active': active,
            },
          }),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _editConversion() async {
    final v = _value;
    if (v == null || !_editable) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _BasisConversionPage88(
          initial: v.conversion,
          canSave: () => _editable,
          save: (values) =>
              _save({'operation': 'conversion_save', 'value': values}),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openPeople88({bool migration = false}) async {
    final v = _value, g = widget.gateway;
    if (v == null || g is! BasisPeopleGateway88 || !g.currentFor(v)) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BasisPeoplePage88(
          gateway: g as BasisPeopleGateway88,
          month: v.month,
          migration: migration,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openTemplate89() async {
    final value = _value, gateway = widget.gateway;
    if (value == null ||
        gateway is! BasisTemplateGateway89 ||
        _loading ||
        _saving ||
        _uncertain ||
        !gateway.currentFor(value)) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BasisTemplatePage89(
          gateway: gateway as BasisTemplateGateway89,
          month: value.month,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openCompanySettings89() async {
    final v = _value;
    if (v == null ||
        _loading ||
        _saving ||
        _uncertain ||
        !widget.gateway.currentFor(v)) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CompanyBasisPage88(
          gateway: widget.gateway,
          initialMonth: DateTime.parse(v.month),
          settingsOnly: true,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Widget _actionCard89({
    required String title,
    required String description,
    required String button,
    required String keyName,
    required IconData icon,
    required VoidCallback? action,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CompanyLogoText113(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          CompanyLogoText113(description),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: ValueKey(keyName),
            onPressed: action,
            icon: Icon(icon),
            label: CompanyLogoText113(button),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final v = _value;
    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(
          widget.settingsOnly
              ? tr('会社の項目名・換算条件', 'Company items and conversion rules')
              : tr('基本給に含める支給', 'Earnings included in basic pay'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: _loading || _saving
                      ? null
                      : () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: CompanyLogoText113(
                    month.substring(0, 7),
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  onPressed: _loading || _saving ? null : () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) CompanyLogoText113(_error!),
            if (_message != null) CompanyLogoText113(_message!),
            TextButton.icon(
              onPressed: _loading || _saving ? null : _load,
              icon: const Icon(Icons.refresh),
              label: CompanyLogoText113(tr('再読み込み', 'Reload')),
            ),
            if (v != null) ...[
              CompanyLogoText113(
                v.companyName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (!widget.settingsOnly) ...[
                _actionCard89(
                  title: tr(
                    '会社の項目名・換算条件',
                    'Company items and conversion rules',
                  ),
                  description: tr(
                    '項目名・時間/日/月の単位・換算条件を会社で設定します。',
                    'Set company item names, hourly/daily/monthly units and conversion rules.',
                  ),
                  button: tr('会社の項目を設定', 'Set company items'),
                  keyName: 'basis-company-settings-entry89',
                  icon: Icons.business,
                  action: _loading || _saving || _uncertain
                      ? null
                      : _openCompanySettings89,
                ),
                if (widget.gateway is BasisPeopleGateway88) ...[
                  _actionCard89(
                    title: tr('個人ごとの金額', 'Amounts per person'),
                    description: tr(
                      '社員を選び、基本給に含める支給と別手当の金額を設定します。',
                      'Choose an employee to set amounts for basic-pay earnings and separate allowances.',
                    ),
                    button: tr(
                      '社員を選んで金額を設定',
                      'Choose an employee and set amounts',
                    ),
                    keyName: 'basis-personal-amounts-entry88',
                    icon: Icons.person,
                    action: _loading || _saving || _uncertain
                        ? null
                        : () => _openPeople88(),
                  ),
                  _actionCard89(
                    title: tr(
                      '日手当の移行・分類変更',
                      'Move and reclassify daily allowances',
                    ),
                    description: tr(
                      '登録済みの支給を基本給に含める区分へ変更します。同じ手当を二重に支給しません。',
                      'Reclassify saved earnings into basic pay without paying the same allowance twice.',
                    ),
                    button: tr(
                      '社員を選んで移行・分類変更',
                      'Choose an employee to reclassify',
                    ),
                    keyName: 'basis-migration-entry89',
                    icon: Icons.compare_arrows,
                    action: _loading || _saving || _uncertain
                        ? null
                        : () => _openPeople88(migration: true),
                  ),
                ],
              ] else ...[
                if (widget.gateway is BasisTemplateGateway89)
                  _actionCard89(
                    title: tr('日手当の共通項目セット', 'Common allowance item set'),
                    description: tr(
                      '新しい従業員と登録済みの従業員へ、足りない項目だけ0円でそろえます。既存の金額は保持します。',
                      'Add only missing zero-yen items for new and existing employees, retaining current amounts.',
                    ),
                    button: tr(
                      '共通項目セットを設定・確認',
                      'Set up and review the common item set',
                    ),
                    keyName: 'basis-template-settings-entry89',
                    icon: Icons.playlist_add_check,
                    action: _loading || _saving || _uncertain
                        ? null
                        : _openTemplate89,
                  ),
                CompanyLogoText113(
                  tr('会社の項目名・換算条件', 'Company item names and conversion rules'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                CompanyLogoText113(
                  tr(
                    '会社で項目名・単位を登録し、金額は個人ごとに設定します。別手当も給与として支給されます。同じ支給をコピーしません。',
                    'Define company item names and units; amounts are set per person. Separate allowances are still earnings. Existing payable items are not copied.',
                  ),
                ),
                for (final unit in BasisEarningUnit88.values)
                  ExpansionTile(
                    initiallyExpanded: unit == BasisEarningUnit88.day,
                    title: CompanyLogoText113(switch (unit) {
                      BasisEarningUnit88.hour => tr('時間', 'Hour'),
                      BasisEarningUnit88.day => tr('日', 'Day'),
                      BasisEarningUnit88.month => tr('月', 'Month'),
                    }),
                    children: [
                      for (final item in v.catalog.where((i) => i.unit == unit))
                        ListTile(
                          title: CompanyLogoText113(item.name),
                          subtitle: CompanyLogoText113(
                            item.active
                                ? tr(
                                    '登録済み・金額は個人ごと',
                                    'Registered; amount per person',
                                  )
                                : tr('停止中', 'Inactive'),
                          ),
                          onTap: _editable ? () => _editItem(unit, item) : null,
                        ),
                      if (!v.catalog.any((i) => i.unit == unit))
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: CompanyLogoText113(
                            tr('登録された項目はありません。', 'No registered items.'),
                          ),
                        ),
                      if (v.canEdit)
                        TextButton.icon(
                          onPressed: _editable ? () => _editItem(unit) : null,
                          icon: const Icon(Icons.add),
                          label: CompanyLogoText113(tr('項目名を追加', 'Add item name')),
                        ),
                    ],
                  ),
                ListTile(
                  title: CompanyLogoText113(
                    tr('時間・月の換算条件', 'Hourly / monthly conversion conditions'),
                  ),
                  subtitle: CompanyLogoText113(
                    v.conversion.configured
                        ? tr('登録済みの条件を確認', 'Review saved conditions')
                        : tr(
                            '未設定。適用に必要な条件は個人の設定時に確認します。',
                            'Unset. Required conditions are checked when applying items to a person.',
                          ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _editable ? _editConversion : null,
                ),
                if (v.missing.isNotEmpty)
                  CompanyLogoText113(
                    tr(
                      '適用前に確認が必要な条件があります。未設定を0円として計算しません。',
                      'Some conditions need review before application. Missing settings are not calculated as zero.',
                    ),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _CompanyBasisItemEditor88 extends StatefulWidget {
  const _CompanyBasisItemEditor88({
    required this.unit,
    this.item,
    required this.save,
    required this.canSave,
  });
  final BasisEarningUnit88 unit;
  final BasisCompanyItem88? item;
  final Future<bool> Function(String, bool) save;
  final bool Function() canSave;
  @override
  State<_CompanyBasisItemEditor88> createState() =>
      _CompanyBasisItemEditor88State();
}

class _CompanyBasisItemEditor88State extends State<_CompanyBasisItemEditor88> {
  late final TextEditingController _name = TextEditingController(
    text: widget.item?.name ?? '',
  );
  late bool _active = widget.item?.active ?? true;
  bool _busy = false;
  String? _failure;
  final _form = GlobalKey<FormState>();
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: CompanyLogoText113(tr('会社の項目名', 'Company item name'))),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            maxLength: 100,
            enabled: !_busy,
            decoration: InputDecoration(labelText: tr('項目名', 'Item name')),
            validator: (s) => s == null || s.trim().isEmpty
                ? tr('項目名を入力してください。', 'Enter an item name.')
                : null,
          ),
          CompanyLogoText113(
            tr(
              '単位：${widget.unit.name == 'day'
                  ? '日'
                  : widget.unit.name == 'hour'
                  ? '時間'
                  : '月'}',
              'Unit: ${widget.unit.name}',
            ),
          ),
          if (widget.item != null)
            SwitchListTile(
              title: CompanyLogoText113(tr('この項目を使用する', 'Use this item')),
              value: _active,
              onChanged: _busy ? null : (v) => setState(() => _active = v),
            ),
          CompanyLogoText113(
            tr(
              '個人の支給額はここでは変更しません。',
              'Personal payment amounts are not edited here.',
            ),
          ),
          if (_failure != null) CompanyLogoText113(_failure!),
          FilledButton(
            onPressed: _busy || !widget.canSave()
                ? null
                : () async {
                    if (!_form.currentState!.validate()) return;
                    setState(() => _busy = true);
                    final ok = await widget.save(_name.text.trim(), _active);
                    if (!mounted) return;
                    if (ok) {
                      Navigator.pop(this.context);
                    } else {
                      setState(() {
                        _busy = false;
                        _failure = widget.canSave()
                            ? null
                            : tr(
                                '登録結果を確認できません。戻って保存状態を再読み込みしてください。',
                                'The save result could not be verified. Go back and reload the saved state.',
                              );
                      });
                    }
                  },
            child: CompanyLogoText113(tr('登録', 'Save')),
          ),
        ],
      ),
    ),
  );
}

class _BasisConversionPage88 extends StatefulWidget {
  const _BasisConversionPage88({
    required this.initial,
    required this.canSave,
    required this.save,
  });
  final BasisConversion88 initial;
  final bool Function() canSave;
  final Future<bool> Function(Map<String, dynamic>) save;
  @override
  State<_BasisConversionPage88> createState() => _BasisConversionPage88State();
}

class _BasisConversionPage88State extends State<_BasisConversionPage88> {
  final _form = GlobalKey<FormState>();
  final _texts = <String, TextEditingController>{};
  late final Map<String, dynamic> _values = Map.of(widget.initial.values);
  bool _busy = false;
  String? _failure;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void initState() {
    super.initState();
    for (final k in [
      'calendar_year',
      'day_hours',
      'month_average_hours',
      'night_shift_hours',
      'source_reference',
    ]) {
      _texts[k] = TextEditingController(text: _values[k]?.toString() ?? '');
    }
  }

  @override
  void dispose() {
    for (final c in _texts.values) {
      c.dispose();
    }
    super.dispose();
  }

  String label(String k) => switch (k) {
    'calendar_year' => tr('所定時間の対象年', 'Scheduled-hours year'),
    'day_hours' => tr('1日の所定労働時間', 'Scheduled daily hours'),
    'month_average_hours' => tr(
      '年平均の月所定労働時間',
      'Annual-average scheduled monthly hours',
    ),
    'night_shift_hours' => tr('夜勤の所定時間', 'Scheduled night-shift hours'),
    'source_reference' => tr('根拠・勤務条件', 'Source / work conditions'),
    'day_hours_source' => tr('日額換算に使う時間', 'Hours used for daily conversion'),
    'hour_quantity_source' => tr('時間支給の数量元', 'Hourly payment quantity source'),
    'hour_quantity_scope' => tr('時間支給の対象勤務', 'Hourly payment work scope'),
    _ => tr('月額支給に含まれる夜勤', 'Night work covered by monthly pay'),
  };
  String option(String v) => switch (v) {
    'existing_formula' => tr('保存済みの計算設定を使用', 'Use saved formula'),
    'explicit' => tr('所定時間を明示入力', 'Enter scheduled hours'),
    'manual_hours' => tr('明示入力した通常勤務時間', 'Explicit ordinary hours'),
    'regular_hours' => tr('保存済みの通常勤務時間', 'Saved ordinary hours'),
    'day_only' => tr(
      '日勤の実勤務（有給・夜勤を除く）',
      'Day work (excluding paid leave and night work)',
    ),
    'all_regular' => tr(
      '日勤・夜勤の実勤務（有給を除く）',
      'Day and night work (excluding paid leave)',
    ),
    'all_paid' => tr(
      '有給・日勤・夜勤を含む支給時間（手入力）',
      'Paid leave, day and night hours (manual)',
    ),
    'regular_inclusive' => tr('通常勤務分として支給済み', 'Ordinary work already paid'),
    _ => tr('重複しない追加勤務として別途支給', 'Separate additional work without overlap'),
  };
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: CompanyLogoText113(tr('換算条件', 'Conversion conditions'))),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CompanyLogoText113(
            tr(
              '勤務条件の根拠を確認して入力してください。未設定は未設定のまま保持します。実出勤日数や保険料の平均額から推測しません。',
              'Enter conditions supported by the work agreement. Unset fields remain unset. Do not infer them from attendance counts or insurance averages.',
            ),
          ),
          for (final k in BasisConversion88.editableKeys)
            if (BasisConversion88.enums.containsKey(k))
              DropdownButtonFormField<String>(
                initialValue: _values[k] as String?,
                isExpanded: true,
                decoration: InputDecoration(labelText: label(k)),
                items: [
                  DropdownMenuItem<String>(
                    value: null,
                    child: CompanyLogoText113(tr('未設定', 'Unset')),
                  ),
                  for (final v in BasisConversion88.enums[k]!)
                    DropdownMenuItem(value: v, child: CompanyLogoText113(option(v))),
                ],
                onChanged: _busy ? null : (v) => setState(() => _values[k] = v),
              )
            else
              TextFormField(
                controller: _texts[k],
                enabled: !_busy,
                decoration: InputDecoration(labelText: label(k)),
                keyboardType: k == 'source_reference'
                    ? TextInputType.text
                    : const TextInputType.numberWithOptions(decimal: true),
                validator: (raw) {
                  final s = raw?.trim() ?? '';
                  if (s.isEmpty) return null;
                  if (k == 'source_reference') {
                    return s.length > 500
                        ? tr(
                            '500文字以内で入力してください。',
                            'Use 500 characters or fewer.',
                          )
                        : null;
                  }
                  final n = num.tryParse(s);
                  if (n == null ||
                      !n.isFinite ||
                      n <= 0 ||
                      (k == 'calendar_year' &&
                          (int.tryParse(s) == null || n > 9999)) ||
                      (k != 'calendar_year' && n > 10000)) {
                    return tr(
                      '0より大きい正しい数値を入力してください。',
                      'Enter a valid positive number.',
                    );
                  }
                  return null;
                },
              ),
          if (_failure != null) CompanyLogoText113(_failure!),
          FilledButton(
            onPressed: _busy || !widget.canSave()
                ? null
                : () async {
                    if (!_form.currentState!.validate()) return;
                    for (final e in _texts.entries) {
                      final s = e.value.text.trim();
                      _values[e.key] = s.isEmpty
                          ? null
                          : e.key == 'source_reference'
                          ? s
                          : e.key == 'calendar_year'
                          ? int.parse(s)
                          : num.parse(s);
                    }
                    setState(() => _busy = true);
                    final ok = await widget.save(_values);
                    if (!mounted) return;
                    if (ok) {
                      Navigator.pop(this.context);
                    } else {
                      setState(() {
                        _busy = false;
                        _failure = widget.canSave()
                            ? null
                            : tr(
                                '登録結果を確認できません。戻って保存状態を再読み込みしてください。',
                                'The save result could not be verified. Go back and reload the saved state.',
                              );
                      });
                    }
                  },
            child: CompanyLogoText113(tr('対象月に登録', 'Save for this month')),
          ),
        ],
      ),
    ),
  );
}

import 'package:flutter/material.dart';

import '../../../international/language_controller.dart';
import '../payroll_unit_item_editor.dart';
import '../individual_allowance_rows.dart';
import 'company_basis_gateway88.dart';
import 'company_basis_contract88.dart';
import 'worker_basis_contract88.dart';
import 'basis_adoption_page88.dart';
import 'basis_missing_messages88.dart';

class WorkerBasisPage88 extends StatefulWidget {
  const WorkerBasisPage88({
    super.key,
    required this.gateway,
    required this.workerId,
    required this.month,
    this.onOpenCompany,
  });
  final BasisWorkerGateway88 gateway;
  final String workerId, month;
  final Future<void> Function()? onOpenCompany;
  @override
  State<WorkerBasisPage88> createState() => _WorkerBasisPage88State();
}

class _WorkerBasisPage88State extends State<WorkerBasisPage88> {
  BasisWorkerWorkspace88? _value;
  bool _loading = true, _saving = false, _uncertain = false;
  String? _message;
  String _group = 'basic_pay';
  final _expandedZeroGroups89 = <String>{};
  String get _zeroGroup89 => '$_group/${_unit.name}';
  Set<String> _savedZeroIds89(BasisWorkerWorkspace88 value) => {
    for (final item in value.items)
      if (item.group == _group &&
          item.unit == _unit &&
          item.rate == 0 &&
          item.amount == 0 &&
          item.quantity != null &&
          item.projection['known'] == true)
        item.id,
  };
  PayrollItemUnit _unit = PayrollItemUnit.day;
  final _draftGroups = <String, List<PayrollUnitItemDraft>>{};
  int _generation = 0;
  final _editor = PayrollUnitEditorController();
  void _rememberVisibleDrafts() {
    final rows = _editor.captureDrafts();
    if (rows != null) _draftGroups[_group] = rows;
  }

  final _newCatalog = <String, BasisCompanyItem88>{};
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  bool get _editable =>
      !_loading &&
      !_saving &&
      !_uncertain &&
      _value?.canEdit == true &&
      widget.gateway.currentForWorker(_value!);
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _editor.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final g = ++_generation;
    setState(() {
      _loading = true;
      _value = null;
      _message = null;
      _expandedZeroGroups89.clear();
      _newCatalog.clear();
      _draftGroups.clear();
    });
    try {
      final v = await widget.gateway.loadWorker(widget.workerId, widget.month);
      if (!mounted || g != _generation || !widget.gateway.currentForWorker(v)) {
        return;
      }
      setState(() {
        _loading = false;
        _value = v;
        _uncertain = false;
      });
    } catch (_) {
      if (mounted && g == _generation) {
        setState(() {
          _loading = false;
          _message = tr(
            'この社員・対象月の設定を確認できません。本人確認と対象を確認し、再読み込みしてください。',
            'Unable to verify this employee and month. Check authorization and scope, then reload.',
          );
        });
      }
    }
  }

  Future<void> _save(List<PayrollUnitItemDraft> drafts) async {
    final v = _value;
    if (v == null || !_editable) {
      if (v != null && !widget.gateway.currentForWorker(v) && mounted) {
        setState(() {
          _value = null;
          _message = tr(
            '状態が変わりました。本人確認後に再読み込みしてください。',
            'Your authorization changed. Verify your identity and reload.',
          );
        });
      }
      throw StateError(
        tr(
          '状態が変わりました。再読み込みしてください。',
          'The authorization state changed. Reload this page.',
        ),
      );
    }
    _draftGroups[_group] = List.of(drafts);
    final allDrafts = _draftGroups.values.expand((rows) => rows).toList();
    final visible = v.items
        .where((i) => _draftGroups.containsKey(i.group))
        .toList();
    final changed = {for (final d in allDrafts) d.id: d};
    if (changed.length != allDrafts.length ||
        !visible.every((i) => changed.containsKey(i.id))) {
      throw FormatException(
        tr(
          '登録済み項目の削除は、この画面ではできません。',
          'Existing items cannot be deleted from this page.',
        ),
      );
    }
    final payload = <Map<String, dynamic>>[
      for (final item in v.items) item.saveValue(changed[item.id]),
    ];
    final known = v.items.map((i) => i.id).toSet();
    for (final d in allDrafts.where((d) => !known.contains(d.id))) {
      final catalog = _newCatalog[d.id];
      final r = int.tryParse(d.rate);
      if (r == null || r < 0) throw const FormatException('Invalid rate');
      final source = d.unit == PayrollItemUnit.day
          ? 'attendance_days'
          : d.unit == PayrollItemUnit.month
          ? 'monthly_fixed'
          : d.source;
      final quantity = source == 'manual_hours'
          ? num.tryParse(d.quantity)
          : null;
      if (source == 'manual_hours' &&
          (quantity == null || !quantity.isFinite || quantity < 0)) {
        throw FormatException(
          tr(
            '対象月の通常支給時間を入力してください。',
            'Enter ordinary paid hours for this month.',
          ),
        );
      }
      payload.add({
        'origin': {
          'company_id': v.companyId,
          'worker_id': v.workerId,
          'source': 'individual_unit',
          'item_id': null,
        },
        'name': catalog?.name ?? d.name,
        'section': d.section.name,
        'unit': d.unit.name,
        'rate_yen': r,
        'quantity_source': source,
        'manual_quantity': quantity,
        'group': catalog == null ? 'separate_allowance' : 'basic_pay',
        'catalog_id': catalog?.id,
        'calculation_contract': catalog == null ? null : 'explicit_basic_pay',
      });
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('対象月の支給を登録しますか？', 'Save earnings for this month?')),
        content: Text(
          '${v.workerName}\n${v.month.substring(0, 7)}\n${tr('この画面で入力した両方の分類を登録し、他の項目も保持します。確定済み明細は変更しません。', 'All changes entered in both categories are saved; other items are retained. Finalized statements remain unchanged.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(tr('キャンセル', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(tr('登録', 'Save')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || !_editable || !identical(v, _value)) return;
    final g = ++_generation;
    setState(() => _saving = true);
    try {
      final result = await widget.gateway.saveWorker(v, payload);
      if (!mounted ||
          g != _generation ||
          !widget.gateway.currentForWorker(result.workspace)) {
        return;
      }
      setState(() {
        _value = result.workspace;
        _saving = false;
        _newCatalog.clear();
        _draftGroups.clear();
        _message = tr('登録しました。', 'Saved.');
      });
    } catch (error) {
      if (mounted && g == _generation) {
        setState(() {
          _saving = false;
          _uncertain = true;
          _message =
              basisKnownFailureMessage88(error) ??
              tr(
                '登録結果を確認できません。再送せず、保存済みの状態を再読み込みしてください。',
                'The save result is unknown. Reload the saved state before another operation.',
              );
        });
      }
      throw StateError(
        basisKnownFailureMessage88(error) ??
            tr(
              '登録結果を確認できません。再送せず、保存済みの状態を再読み込みしてください。',
              'The save result could not be verified. Reload saved settings before trying again.',
            ),
      );
    }
  }

  bool get _hasDraftChanges {
    final value = _value;
    return _newCatalog.isNotEmpty ||
        value != null &&
            _draftGroups.entries.any(
              (entry) => !samePayrollUnitItems(
                value.items
                    .where((i) => i.group == entry.key)
                    .map((i) => i.draft)
                    .toList(),
                entry.value,
              ),
            );
  }

  Future<void> _review() async {
    final v = _value, gateway = widget.gateway;
    if (v == null || !_editable || gateway is! BasisAdoptionGateway88) return;
    _rememberVisibleDrafts();
    if (_hasDraftChanges) {
      setState(
        () => _message = tr(
          '未登録の入力があります。先に金額を登録するか、保存済みの状態を再読み込みしてから分類変更してください。',
          'There are unsaved inputs. Save the amounts or reload saved settings before reclassification.',
        ),
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_message!)));
      return;
    }
    final eligible = v.items
        .where((i) => i.section == PayrollItemSection.earning)
        .toList();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BasisAdoptionPage88(
          gateway: gateway as BasisAdoptionGateway88,
          items: eligible,
          initialMonth: v.month,
        ),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  List<PayrollUnitItemDraft> _drafts(BasisWorkerWorkspace88 v) => [
    ...(_draftGroups[_group] ??
        [for (final i in v.items.where((i) => i.group == _group)) i.draft]),
    if (_group == 'basic_pay')
      for (final e in _newCatalog.entries.where(
        (e) => !(_draftGroups[_group]?.any((d) => d.id == e.key) ?? false),
      ))
        PayrollUnitItemDraft(
          id: e.key,
          section: PayrollItemSection.earning,
          unit: PayrollItemUnit.values.byName(e.value.unit.name),
          name: e.value.name,
          rate: '',
          source: e.value.unit.name == 'day'
              ? 'attendance_days'
              : e.value.unit.name == 'month'
              ? 'monthly_fixed'
              : 'manual_hours',
        ),
  ];
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final v = _value;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr('基本給に含める支給・別手当', 'Basic-pay earnings / separate allowances'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_loading) const LinearProgressIndicator(),
            if (_message != null) Text(_message!),
            TextButton.icon(
              onPressed: _loading || _saving ? null : _load,
              icon: const Icon(Icons.refresh),
              label: Text(tr('再読み込み', 'Reload')),
            ),
            if (v != null) ...[
              Text(
                '${v.workerName} / ${v.month.substring(0, 7)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                tr(
                  '分類を変えても同じ項目を二重支給しません。会社で項目名・単位、個人ごとに金額を設定します。',
                  'The same item is not paid twice when reclassified. Names and units are company definitions; amounts are personal.',
                ),
              ),
              if (v.blocked)
                Text(
                  tr(
                    '計算は保留中です。未設定の換算条件や数量を確認してください。未設定を0円にはしていません。',
                    'Calculation is on hold. Check missing conversion conditions and quantities; unset values are not treated as zero.',
                  ),
                ),
              if (widget.onOpenCompany != null)
                TextButton(
                  onPressed: _saving ? null : widget.onOpenCompany,
                  child: Text(
                    tr(
                      '会社の項目名・換算条件',
                      'Company item names and conversion conditions',
                    ),
                  ),
                ),
              if (v.canEdit && widget.gateway is BasisAdoptionGateway88)
                OutlinedButton(
                  onPressed: _editable ? _review : null,
                  child: Text(
                    tr('日手当の移行・分類変更', 'Move and reclassify daily allowances'),
                  ),
                ),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'basic_pay',
                    label: Text(tr('基本給に含める支給', 'Included in basic pay')),
                  ),
                  ButtonSegment(
                    value: 'separate_allowance',
                    label: Text(tr('別手当', 'Separate allowances')),
                  ),
                ],
                selected: {_group},
                onSelectionChanged: _saving || _uncertain
                    ? null
                    : (s) {
                        _rememberVisibleDrafts();
                        setState(() {
                          _group = s.single;
                        });
                      },
              ),
              if (_group == 'basic_pay') ...[
                Text(
                  tr(
                    '有給・残業早出・夜勤の算入対象です。実際の換算・支給範囲は登録条件で決まり、未設定時は計算を保留します。',
                    'Eligible for paid leave, overtime, early work and night-work bases. Actual conversion and coverage depend on saved conditions; missing conditions hold calculation.',
                  ),
                ),
                for (final i in v.items.where(
                  (i) => i.group == 'basic_pay' && i.catalogName != i.name,
                ))
                  Text(
                    tr(
                      '会社名「${i.catalogName ?? '未確認'}」／元の保存名「${i.name}」。個人から会社名は変更しません。',
                      'Company name “${i.catalogName ?? 'unverified'}”; original saved name “${i.name}”. Personal editing does not rename the company definition.',
                    ),
                  ),
                if (v.items.any(
                  (i) =>
                      i.group == 'basic_pay' && i.unit == PayrollItemUnit.hour,
                ))
                  Text(
                    tr('時間支給の範囲：', 'Hourly payment coverage: ') +
                        switch (v.conversion.values['hour_quantity_scope']) {
                          'day_only' => tr(
                            '日勤の実勤務（有給・夜勤を除く）',
                            'Day work excluding paid leave and night work',
                          ),
                          'all_regular' => tr(
                            '日勤・夜勤の実勤務（有給を除く）',
                            'Day and night work excluding paid leave',
                          ),
                          'all_paid' => tr(
                            '日勤・夜勤・有給を含む支給時間（手入力）',
                            'Day, night and paid-leave hours (manual)',
                          ),
                          _ => tr('未設定', 'Unset'),
                        },
                  ),
                if (v.items.any(
                  (i) =>
                      i.group == 'basic_pay' && i.unit == PayrollItemUnit.month,
                ))
                  Text(
                    tr('月額の夜勤範囲：', 'Monthly night-work coverage: ') +
                        switch (v.conversion.values['month_night_coverage']) {
                          'regular_inclusive' => tr(
                            '通常勤務分は支給済み',
                            'Ordinary work already paid',
                          ),
                          'additional_shift' => tr(
                            '重複しない追加勤務として支給',
                            'Additional work without overlap',
                          ),
                          _ => tr('未設定', 'Unset'),
                        },
                  ),
                if (_editable)
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr(
                        '会社の項目から追加',
                        'Add from company definitions',
                      ),
                    ),
                    items: [
                      for (final item in v.catalog.where(
                        (i) =>
                            i.active &&
                            !v.items.any((row) => row.catalogId == i.id) &&
                            !_newCatalog.values.any((n) => n.id == i.id),
                      ))
                        DropdownMenuItem(
                          value: item.id,
                          child: Text('${item.name} / ${item.unit.name}'),
                        ),
                    ],
                    onChanged: (id) {
                      if (id == null) return;
                      final item = v.catalog.singleWhere((i) => i.id == id);
                      _rememberVisibleDrafts();
                      setState(() {
                        _newCatalog['new/${item.id}'] = item;
                        _unit = PayrollItemUnit.values.byName(item.unit.name);
                      });
                    },
                  ),
              ],
              for (final code in v.missing)
                ListTile(
                  title: Text(basisMissingMessage88(code)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onOpenCompany,
                ),
              SegmentedButton<PayrollItemUnit>(
                segments: [
                  ButtonSegment(
                    value: PayrollItemUnit.hour,
                    label: Text(tr('時間', 'Hour')),
                  ),
                  ButtonSegment(
                    value: PayrollItemUnit.day,
                    label: Text(tr('日', 'Day')),
                  ),
                  ButtonSegment(
                    value: PayrollItemUnit.month,
                    label: Text(tr('月', 'Month')),
                  ),
                ],
                selected: {_unit},
                onSelectionChanged: _saving || _uncertain
                    ? null
                    : (selection) => setState(() => _unit = selection.single),
              ),
              if (_savedZeroIds89(v).isNotEmpty)
                TextButton.icon(
                  key: const ValueKey('basis-zero-items-toggle89'),
                  onPressed: _saving || _uncertain
                      ? null
                      : () {
                          if (!widget.gateway.currentForWorker(v)) {
                            setState(() {
                              _value = null;
                              _message = tr(
                                '状態が変わりました。再読み込みしてください。',
                                'Your authorization changed. Reload this page.',
                              );
                            });
                            return;
                          }
                          _rememberVisibleDrafts();
                          setState(() {
                            if (!_expandedZeroGroups89.add(_zeroGroup89)) {
                              _expandedZeroGroups89.remove(_zeroGroup89);
                            }
                          });
                        },
                  icon: Icon(
                    _expandedZeroGroups89.contains(_zeroGroup89)
                        ? Icons.expand_less
                        : Icons.expand_more,
                  ),
                  label: Text(
                    _expandedZeroGroups89.contains(_zeroGroup89)
                        ? tr(
                            '0円の項目（${_savedZeroIds89(v).length}）を閉じる',
                            'Hide zero-yen items (${_savedZeroIds89(v).length})',
                          )
                        : tr(
                            '0円の項目（${_savedZeroIds89(v).length}）を設定',
                            'Set zero-yen items (${_savedZeroIds89(v).length})',
                          ),
                  ),
                ),
              PayrollUnitItemEditor(
                key: ValueKey(
                  '${v.sourceToken}/$_group/${_newCatalog.keys.join(',')}',
                ),
                embedded: true,
                controller: _editor,
                initialItems: _drafts(v),
                hiddenItemIds: _expandedZeroGroups89.contains(_zeroGroup89)
                    ? const {}
                    : _savedZeroIds89(v),
                canEdit: _editable,
                section: PayrollItemSection.earning,
                unit: _unit,
                onDraftChanged: (rows) => _draftGroups[_group] = List.of(rows),
                enableQuantitySources: true,
                basicPayQuantitySources: _group == 'basic_pay',
                quantityExplanation: (draft) {
                  if (_group != 'basic_pay') return null;
                  final item = v.items
                      .where((i) => i.id == draft.id)
                      .firstOrNull;
                  if (item == null) {
                    return tr(
                      '未登録。登録後の対象月の計算結果を確認してください。',
                      'Not yet saved. Verify the calculation after registration.',
                    );
                  }
                  if (item.rate == 0 &&
                      item.amount == 0 &&
                      item.projection['known'] == true) {
                    return tr(
                      '0円で登録されています。金額を入力する場合は換算条件も確認してください。',
                      'Saved at zero yen. Review conversion conditions when entering an amount.',
                    );
                  }
                  final included = [
                    if (item.effectiveFlags['include_paid_leave'] == true)
                      tr('有給', 'Paid leave'),
                    if (item.effectiveFlags['include_in_overtime_base'] == true)
                      tr('残業・早出', 'Overtime / early work'),
                    if (item.effectiveFlags['include_in_night_daily_base'] ==
                        true)
                      tr('夜勤', 'Night work'),
                  ];
                  return '${tr('算入対象', 'Eligible bases')}: ${included.isEmpty ? tr('なし', 'None') : included.join('・')} / ${item.projection['known'] == true ? tr('換算確認済み', 'Conversion verified') : tr('換算未確認・計算保留', 'Conversion unverified; calculation on hold')}';
                },
                enableDayBasis: false,
                enableNightDailyBasis: false,
                showDailyReportOption: false,
                allowAdding: _group == 'separate_allowance',
                lockedNameIds: _group == 'basic_pay'
                    ? _drafts(v).map((i) => i.id).toSet()
                    : const {},
                onRegister: _save,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

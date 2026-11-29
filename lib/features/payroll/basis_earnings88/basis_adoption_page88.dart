import '../../../branding/company_logo_text113.dart';
import 'package:flutter/material.dart';

import '../../../international/language_controller.dart';
import 'basis_adoption_contract88.dart';
import '../payroll_unit_item_editor.dart';
import 'company_basis_gateway88.dart';
import 'worker_basis_contract88.dart';
import 'basis_missing_messages88.dart';
import 'basis_month_picker89.dart';

class BasisAdoptionPage88 extends StatefulWidget {
  const BasisAdoptionPage88({
    super.key,
    required this.gateway,
    required this.items,
    required this.initialMonth,
  });
  final BasisAdoptionGateway88 gateway;
  final List<BasisWorkerItem88> items;
  final String initialMonth;
  @override
  State<BasisAdoptionPage88> createState() => _BasisAdoptionPage88State();
}

class _BasisAdoptionPage88State extends State<BasisAdoptionPage88> {
  final _selected = <String>{};
  late final Set<String> _months = {widget.initialMonth};
  BasisAdoptionPreview88? _preview;
  bool _busy = false, _uncertain = false;
  String? _message;
  int _generation = 0;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  String money(num? v) => v == null ? tr('未確認', 'Not verified') : '¥$v';
  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  void _changed(VoidCallback change) => setState(() {
    change();
    _preview = null;
    _message = null;
  });
  String _monthLabel89(String value) {
    final d = DateTime.parse(value);
    return tr(
      '${d.year}年${d.month}月',
      '${d.year}-${d.month.toString().padLeft(2, '0')}',
    );
  }

  String get _previousMonth89 {
    final first = (_months.toList()..sort()).firstOrNull ?? widget.initialMonth;
    final d = DateTime.parse(first);
    final previous = DateTime(d.year, d.month - 1);
    return '${previous.year}-${previous.month.toString().padLeft(2, '0')}-01';
  }

  Future<void> _addMonth() async {
    final initial = DateTime.parse(widget.initialMonth);
    final d = await showDialog<DateTime>(
      context: context,
      builder: (_) => BasisMonthPicker89(
        initial: initial,
        lastYear: initial.year + 10,
        selected: Set.of(_months),
      ),
    );
    if (d == null || !mounted || _busy || _uncertain) return;
    _changed(
      () => _months.add('${d.year}-${d.month.toString().padLeft(2, '0')}-01'),
    );
  }

  Future<void> _calculate() async {
    if (_busy || _uncertain || _months.isEmpty || _selected.isEmpty) return;
    final origins = widget.items
        .where((i) => _selected.contains(i.id))
        .map(
          (i) => BasisAdoptionOrigin88(
            workerId: i.origin['worker_id'],
            itemId: i.id,
            catalogId: i.catalogId,
          ),
        )
        .toList();
    final months = _months.toList()..sort();
    final g = ++_generation;
    setState(() {
      _busy = true;
      _preview = null;
      _message = null;
    });
    try {
      final p = await widget.gateway.previewAdoption(months, origins);
      if (!mounted ||
          g != _generation ||
          !widget.gateway.currentForAdoption(p)) {
        return;
      }
      setState(() {
        _preview = p;
        _busy = false;
      });
    } catch (_) {
      if (mounted && g == _generation) {
        setState(() {
          _busy = false;
          _message = tr(
            '計算結果を確認できません。権限・対象月・元の項目を確認して再読み込みしてください。',
            'Unable to verify the calculation. Check permission, months and original items, then reload.',
          );
        });
      }
    }
  }

  Future<void> _adopt() async {
    final p = _preview;
    if (_busy ||
        _uncertain ||
        p == null ||
        !p.canAdopt ||
        !widget.gateway.currentForAdoption(p)) {
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: CompanyLogoText113(tr('同じ項目を分類変更しますか？', 'Reclassify the same items?')),
        content: CompanyLogoText113(
          '${p.companyName}\n${p.months.map((m) => m.substring(0, 7)).join(' / ')}\n${tr('元の支給をコピーせず、基本給に含める支給へ分類します。確認した明細金額は変わりません。', 'Existing payments are not copied. The verified statement amounts remain unchanged.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: CompanyLogoText113(tr('キャンセル', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: CompanyLogoText113(tr('分類変更を登録', 'Save reclassification')),
          ),
        ],
      ),
    );
    if (ok != true ||
        !mounted ||
        !identical(p, _preview) ||
        !widget.gateway.currentForAdoption(p)) {
      return;
    }
    setState(() => _busy = true);
    final g = ++_generation;
    try {
      await widget.gateway.adopt(p);
      if (!mounted || g != _generation) return;
      Navigator.pop(context, true);
    } catch (_) {
      if (mounted && g == _generation) {
        setState(() {
          _busy = false;
          _uncertain = true;
          _message = tr(
            '登録結果を確認できません。重複操作せず、この画面を閉じて元の設定を再読み込みしてください。',
            'The save result is unknown. Close this page and reload the original settings before any further operation.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final p = _preview;
    return Scaffold(
      appBar: AppBar(title: CompanyLogoText113(tr('分類変更の確認', 'Review reclassification'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CompanyLogoText113(
              tr('基本給に含める支給', 'Earnings included in basic pay'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            CompanyLogoText113(
              tr(
                '登録済みの項目をそのまま使い、同じ手当の支給は1回だけです。分類後の日支給は有給・残業早出・夜勤の基礎に含みます。登録前に対象月の全明細金額を確認します。',
                'Existing source items are retained and paid only once. Daily basic-pay earnings contribute to paid leave, overtime, early work and night-work bases. Verify every statement component before applying.',
              ),
            ),
            CompanyLogoText113(
              tr('比較する勤務月', 'Work months to compare'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final m in _months.toList()..sort())
                  InputChip(
                    label: CompanyLogoText113(_monthLabel89(m)),
                    onDeleted: _busy || _uncertain
                        ? null
                        : () => _changed(() => _months.remove(m)),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('basis-add-month89'),
                  onPressed: _busy || _uncertain ? null : _addMonth,
                  icon: const Icon(Icons.calendar_month),
                  label: CompanyLogoText113(tr('年・月を選んで追加', 'Choose year and month')),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('basis-add-previous-month89'),
                  onPressed:
                      _busy ||
                          _uncertain ||
                          DateTime.parse(_previousMonth89).year < 2000
                      ? null
                      : () => _changed(() => _months.add(_previousMonth89)),
                  icon: const Icon(Icons.add),
                  label: CompanyLogoText113(
                    tr(
                      '${_monthLabel89(_previousMonth89)}を追加',
                      'Add ${_monthLabel89(_previousMonth89)}',
                    ),
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: _busy || _uncertain
                  ? null
                  : () => _changed(
                      () => _selected.addAll(widget.items.map((i) => i.id)),
                    ),
              child: CompanyLogoText113(
                tr('表示中の元項目を全て選択', 'Select all displayed original items'),
              ),
            ),
            for (final item in widget.items)
              CheckboxListTile(
                dense: true,
                title: CompanyLogoText113(item.name),
                subtitle: CompanyLogoText113(
                  '${money(item.rate)} / ${switch (item.unit) {
                    PayrollItemUnit.hour => tr("時間", "hour"),
                    PayrollItemUnit.day => tr("日", "day"),
                    PayrollItemUnit.month => tr("月", "month"),
                  }}',
                ),
                value: _selected.contains(item.id),
                onChanged: _busy || _uncertain
                    ? null
                    : (v) => _changed(
                        () => v == true
                            ? _selected.add(item.id)
                            : _selected.remove(item.id),
                      ),
              ),
            FilledButton(
              onPressed:
                  _busy || _uncertain || _selected.isEmpty || _months.isEmpty
                  ? null
                  : _calculate,
              child: CompanyLogoText113(tr('変更前後を計算して確認', 'Calculate and compare')),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_message != null) CompanyLogoText113(_message!),
            if (p != null) ...[
              CompanyLogoText113(
                p.companyName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (p.catalogPlan.any((item) => item['create_on_adopt'] == true))
                ExpansionTile(
                  title: CompanyLogoText113(
                    tr('会社の項目名として追加する定義', 'Company item definitions to add'),
                  ),
                  children: [
                    for (final item in p.catalogPlan.where(
                      (item) => item['create_on_adopt'] == true,
                    ))
                      ListTile(
                        title: CompanyLogoText113(item['name'] as String),
                        subtitle: CompanyLogoText113(
                          tr(
                            '項目名だけを登録します。支給行はコピーしません。',
                            'Only the definition is registered; no payable row is copied.',
                          ),
                        ),
                      ),
                  ],
                ),
              for (final review in p.reviews) ...[
                CompanyLogoText113(
                  review.month.substring(0, 7),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final proof in review.financials)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CompanyLogoText113(
                            review.rows
                                    .where((r) => r.workerId == proof.workerId)
                                    .firstOrNull
                                    ?.workerName ??
                                tr('対象従業員', 'Employee'),
                          ),
                          CompanyLogoText113(
                            tr('移行前 → 移行後（差額）', 'Before → After (difference)'),
                          ),
                          for (final key in [
                            'earnings',
                            'tax',
                            'insurance',
                            'deductions',
                            'net',
                          ])
                            CompanyLogoText113(
                              '${switch (key) {
                                'earnings' => tr('総支給額', 'Gross pay'),
                                'tax' => tr('税', 'Tax'),
                                'insurance' => tr('保険料', 'Insurance'),
                                'deductions' => tr('控除合計', 'Total deductions'),
                                _ => tr('差引支給額', 'Net pay'),
                              }}: ${money(proof.before.totals[key])} → ${money(proof.after.totals[key])} (${proof.before.totals[key] == null || proof.after.totals[key] == null ? tr('未確認', 'Not verified') : money(proof.after.totals[key]! - proof.before.totals[key]!)})',
                            ),
                          ExpansionTile(
                            title: CompanyLogoText113(
                              tr(
                                '保険・税・数量の照合詳細',
                                'Insurance, tax and quantity details',
                              ),
                            ),
                            children: [
                              for (final e in proof.before.components.entries)
                                if (e.value != proof.after.components[e.key])
                                  CompanyLogoText113(
                                    tr(
                                      '一致していない計算項目があります。登録できません。',
                                      'Some calculation components differ. Adoption is unavailable.',
                                    ),
                                  ),
                              CompanyLogoText113(
                                proof.preserved
                                    ? tr(
                                        '全明細・税保険の内訳・数量が一致しています。',
                                        'All line items, tax/insurance components and quantities match.',
                                      )
                                    : tr(
                                        '未確認または一致しない項目があります。',
                                        'Some components are unverified or different.',
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ExpansionTile(
                  title: CompanyLogoText113(
                    tr(
                      '項目の分類・計算条件（${review.rows.length}項目）',
                      'Item classification / conditions (${review.rows.length} items)',
                    ),
                  ),
                  children: [
                    for (final r in review.rows)
                      ListTile(
                        title: CompanyLogoText113('${r.workerName} / ${r.itemName}'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CompanyLogoText113(
                              '${money(r.beforeRate)} → ${money(r.afterRate)}',
                            ),
                            if (r.catalogName != r.itemName)
                              CompanyLogoText113(
                                tr(
                                  '会社の項目名：${r.catalogName}（元の保存名は維持）',
                                  'Company name: ${r.catalogName} (original saved name retained)',
                                ),
                              ),
                            for (final key in r.beforeFlags.keys)
                              CompanyLogoText113(
                                '${switch (key) {
                                  'include_paid_leave' => tr('有給', 'Paid leave'),
                                  'include_in_overtime_base' => tr('残業・早出', 'Overtime / early work'),
                                  _ => tr('夜勤', 'Night work'),
                                }}: ${r.beforeFlags[key] == true ? tr('対象', 'Included') : tr('対象外', 'Excluded')} → ${r.afterFlags[key] == true ? tr('対象', 'Included') : tr('対象外', 'Excluded')}',
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              if (!p.canAdopt)
                for (final reason in {
                  ...p.reasons,
                  for (final r in p.reviews) ...r.reasons,
                })
                  CompanyLogoText113(basisMissingMessage88(reason)),
              if (!p.canAdopt)
                CompanyLogoText113(
                  tr(
                    '明細金額・計算条件の確認が完了していないため登録できません。元の明細を保持しています。',
                    'Reclassification is unavailable until all amounts and conditions are verified. Original statements are retained.',
                  ),
                ),
              FilledButton(
                onPressed:
                    !_busy &&
                        !_uncertain &&
                        p.canAdopt &&
                        widget.gateway.currentForAdoption(p)
                    ? _adopt
                    : null,
                child: CompanyLogoText113(
                  tr(
                    '同じ項目の分類変更を確認',
                    'Confirm reclassification of the same items',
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

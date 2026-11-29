import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import 'payroll_formula_repository85.dart';

class PayrollFormulaPage85 extends StatefulWidget {
  const PayrollFormulaPage85({
    super.key,
    required this.repository,
    required this.companyId,
    required this.workerId,
    required this.workerName,
    this.initialMonth,
  });
  final PayrollFormulaRepository85 repository;
  final String companyId, workerId, workerName;
  final DateTime? initialMonth;
  @override
  State<PayrollFormulaPage85> createState() => _PayrollFormulaPage85State();
}

class _PayrollFormulaPage85State extends State<PayrollFormulaPage85> {
  late DateTime _month;
  final _hours = TextEditingController();
  final _quantities = <String, TextEditingController>{};
  PayrollFormulaWorkspace85? _workspace;
  PayrollFormulaForecast85? _forecast;
  bool _loading = true,
      _saving = false,
      _forecasting = false,
      _companyScope = false,
      _inherit = false;
  bool _saveUncertain = false;
  int _generation = 0;
  String? _error, _forecastError, _message;
  bool get _busy => _loading || _saving || _forecasting;
  String get _monthKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}-01';
  String tr(String text) => SkoLanguageController.tr(text);
  String errorText(Object error, {bool forecast = false}) =>
      tr(payrollFormulaErrorMessage85(error, forecast: forecast));
  @override
  void initState() {
    super.initState();
    final now = widget.initialMonth ?? DateTime.now();
    _month = DateTime(now.year, now.month);
    _load();
  }

  @override
  void dispose() {
    _hours.dispose();
    for (final controller in _quantities.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      _forecast = null;
      _forecastError = null;
    });
    try {
      final value = await widget.repository.load(
        widget.companyId,
        widget.workerId,
        _monthKey,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _workspace = value;
        _hours.text = value.hoursPerDay.toString().replaceFirst(
          RegExp(r'\.0$'),
          '',
        );
        _companyScope = false;
        _inherit = value.scope == 'company';
        _saveUncertain = false;
        for (final key in value.supportedQuantities) {
          _quantities.putIfAbsent(key, () => TextEditingController(text: '0'));
        }
      });
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _workspace = null;
          _error = errorText(error);
        });
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _move(int offset) async {
    if (_busy || _saveUncertain) return;
    // This page never edits its caller's draft; changing the month does not save conditions.
    setState(() {
      _month = DateTime(_month.year, _month.month + offset);
      _message = null;
    });
    await _load();
  }

  Future<void> _save() async {
    final current = _workspace;
    final hours = double.tryParse(_hours.text.trim());
    if (current == null ||
        hours == null ||
        !hours.isFinite ||
        hours <= 0 ||
        hours > 24) {
      setState(() => _message = tr('1日の時間数を0より大きく24以下で入力してください'));
      return;
    }
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('勤務月別の計算設定を保存しますか？')),
        content: Text(
          '${widget.workerName}\n$_monthKey\n${tr(_companyScope ? '会社の従業員に適用' : 'この社員に適用')}\n${_inherit && !_companyScope ? tr('会社設定を引き継ぐ') : '${tr('1日の時間数')}：$hours'}\n${tr('勤務月から適用します。給与の承認・発行はしません。')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('設定を保存')),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    setState(() {
      _saving = true;
      _message = null;
      _forecast = null;
    });
    try {
      final value = await widget.repository.save(
        current,
        hoursPerDay: hours,
        companyScope: _companyScope,
        inheritCompany: !_companyScope && _inherit,
      );
      if (!mounted) return;
      setState(() {
        _workspace = value;
        _hours.text = value.hoursPerDay.toString().replaceFirst(
          RegExp(r'\.0$'),
          '',
        );
        _message = tr('勤務月別の計算設定を保存しました');
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _saveUncertain = true;
          _message = '${tr('保存結果を確認してください')}\n${errorText(error)}';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _preview() async {
    final current = _workspace;
    if (current == null) return;
    final values = <String, num>{};
    for (final key in current.supportedQuantities) {
      final value = num.tryParse(_quantities[key]!.text.trim());
      if (value == null || !value.isFinite || value < 0 || value > 99999999) {
        setState(() => _forecastError = tr('予定の数量を0以上の数値で入力してください'));
        return;
      }
      values[key] = value;
    }
    setState(() {
      _forecasting = true;
      _forecast = null;
      _forecastError = null;
    });
    try {
      final result = await widget.repository.preview(current, values);
      if (mounted && identical(current, _workspace)) {
        setState(() => _forecast = result);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _forecastError = errorText(error, forecast: true));
      }
    } finally {
      if (mounted) setState(() => _forecasting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final value = _workspace;
    return Scaffold(
      appBar: AppBar(title: Text(tr('勤務月別の計算設定・予定試算'))),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    widget.workerName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Row(
                    children: [
                      IconButton(
                        key: const ValueKey('formula-month-before'),
                        onPressed: _busy || _saveUncertain
                            ? null
                            : () => _move(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Text(
                          '${_month.year}/${_month.month.toString().padLeft(2, '0')} ${tr('勤務分')}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('formula-month-after'),
                        onPressed: _busy || _saveUncertain
                            ? null
                            : () => _move(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    Text(_error!),
                    OutlinedButton(
                      onPressed: _busy ? null : _load,
                      child: Text(tr('再読み込み')),
                    ),
                  ],
                  if (value != null) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              tr('月別の計算設定'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(tr('勤務月から適用します。支払月ではありません。')),
                            Text(
                              '${tr('現在の1日の時間数')}：${value.hoursPerDay}\n${tr('適用元')}：${tr(value.scope == 'company'
                                  ? '会社設定'
                                  : value.scope == 'worker'
                                  ? '個人設定'
                                  : '従来の設定')}',
                            ),
                            Text(
                              tr('基本日給と、選んだ日額手当を割増計算の基礎に使います。月額手当や交通費は含めません。'),
                            ),
                            if (value.canEditCompany)
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(tr('会社の従業員に適用')),
                                subtitle: Text(
                                  tr('個人の明示設定は保持します。協力会社の別手当明細には適用しません。'),
                                ),
                                value: _companyScope,
                                onChanged: _busy || _saveUncertain
                                    ? null
                                    : (v) => setState(
                                        () => _companyScope = v == true,
                                      ),
                              ),
                            if (!_companyScope)
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(tr('会社設定を引き継ぐ')),
                                value: _inherit,
                                onChanged:
                                    !value.canEdit || _busy || _saveUncertain
                                    ? null
                                    : (v) =>
                                          setState(() => _inherit = v == true),
                              ),
                            TextField(
                              key: const ValueKey('formula-hours-per-day'),
                              controller: _hours,
                              enabled:
                                  value.canEdit &&
                                  !_busy &&
                                  !_saveUncertain &&
                                  (_companyScope || !_inherit),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: tr('1日の時間数'),
                                suffixText: tr('時間'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              key: const ValueKey('formula-save'),
                              onPressed:
                                  value.canEdit && !_busy && !_saveUncertain
                                  ? _save
                                  : null,
                              child: Text(tr(_saving ? '保存中…' : '設定を保存')),
                            ),
                            if (_message != null) Text(_message!),
                            if (_saveUncertain)
                              OutlinedButton(
                                onPressed: _busy ? null : _load,
                                child: Text(tr('保存済みの状態を確認')),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              tr('保存しない予定試算'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              tr('保存済みの計算条件を使った予定です。入力した数量は出勤・給与明細に保存しません。'),
                            ),
                            Text(tr('日勤の予定を試算します。夜勤・休日出勤を含む予定は現在対象外です。')),
                            for (final key in value.supportedQuantities)
                              TextField(
                                key: ValueKey('forecast-$key'),
                                controller: _quantities[key],
                                enabled: !_busy,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) =>
                                    setState(() => _forecast = null),
                                decoration: InputDecoration(
                                  labelText: tr(
                                    PayrollFormulaWorkspace85
                                        .quantityLabels[key]!,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              key: const ValueKey('formula-preview'),
                              onPressed: !_busy && !_saveUncertain
                                  ? _preview
                                  : null,
                              child: Text(
                                tr(_forecasting ? '計算中…' : '予定を試算（保存しない）'),
                              ),
                            ),
                            if (_forecastError != null) Text(_forecastError!),
                            if (_forecast case final result?) ...[
                              Text(
                                tr('予定の試算結果'),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              for (final item in result.items)
                                Text('${tr(item.name)}：¥${item.amount}'),
                              Text(
                                '${tr('予定総支給額')}：¥${result.gross}',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              if (result.taxCalculated) ...[
                                Text(tr('保存済みの税・保険条件による予定です。確定額ではありません。')),
                                Text('${tr('予定控除額')}：¥${result.deductions}'),
                                Text('${tr('予定差引額')}：¥${result.net}'),
                              ] else
                                Text(tr('税・保険料はこの予定試算では未算定のため、差引額は表示しません。')),
                              for (final warning in result.warnings)
                                Text(tr(warning)),
                            ],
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

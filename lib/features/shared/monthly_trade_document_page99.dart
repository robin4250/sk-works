import '../../branding/company_logo_text113.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import 'monthly_trade_document_model99.dart';
import 'monthly_trade_document_repository99.dart';
import 'trade_document_form_renderer.dart';
import 'trade_document_output_page.dart';
import 'trade_document_template_settings_page.dart';

String _t99(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

class MonthlyTradeDocumentPage99 extends StatefulWidget {
  const MonthlyTradeDocumentPage99({
    super.key,
    required this.companyId,
    required this.tradeCompanyId,
    required this.companyName,
    this.repositoryOverride,
  });
  final String companyId, tradeCompanyId, companyName;
  final MonthlyTradeDocumentGateway99? repositoryOverride;
  @override
  State<MonthlyTradeDocumentPage99> createState() => _MonthlyState99();
}

class _MonthlyState99 extends State<MonthlyTradeDocumentPage99> {
  MonthlyTradeDocumentGateway99? _repo;
  final _pageGuard = ValueNotifier<bool>(true);
  final _form = GlobalKey<FormState>();
  final _price = TextEditingController(),
      _notes = TextEditingController(),
      _work = TextEditingController(),
      _address = TextEditingController(),
      _payment = TextEditingController();
  String _mode = 'attendance_months';
  DateTime _start = DateTime(DateTime.now().year, DateTime.now().month),
      _end = DateTime(DateTime.now().year, DateTime.now().month);
  bool _hasEnd = false,
      _enabled = true,
      _busy = true,
      _dirty = false,
      _allowPop = false,
      _targetChanged = false;
  String? _message;
  bool get _editable => !_busy && !_targetChanged && (_repo?.canEdit ?? false);
  @override
  void initState() {
    super.initState();
    _repo =
        widget.repositoryOverride ??
        (SupabaseBackend.isInitialized
            ? MonthlyTradeDocumentRepository99(
                SupabaseBackend.client,
                widget.companyId,
                widget.tradeCompanyId,
              )
            : null);
    _repo?.addListener(_changed);
    _load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant MonthlyTradeDocumentPage99 old) {
    super.didUpdateWidget(old);
    if (old.companyId != widget.companyId ||
        old.tradeCompanyId != widget.tradeCompanyId ||
        !identical(old.repositoryOverride, widget.repositoryOverride)) {
      _targetChanged = true;
      _pageGuard.value = false;
      _message = _t99(
        '会社が変わりました。画面を開き直してください。',
        'The company changed. Reopen this page.',
      );
    }
  }

  @override
  void dispose() {
    _pageGuard.value = false;
    _pageGuard.dispose();
    _repo?.removeListener(_changed);
    if (widget.repositoryOverride == null) _repo?.dispose();
    for (final c in [_price, _notes, _work, _address, _payment]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill() {
    final w = _repo!.workspace!, v = w.plan?.values.json;
    _mode = v?['mode'] as String? ?? 'attendance_months';
    _start = v == null
        ? DateTime(DateTime.now().year, DateTime.now().month)
        : DateTime.parse(v['start_month'] as String);
    _hasEnd = v?['end_month'] != null;
    _end = _hasEnd ? DateTime.parse(v!['end_month'] as String) : _start;
    _enabled = v?['enabled'] as bool? ?? true;
    _price.text =
        (v?['unit_price_yen'] ?? w.defaults['registered_unit_price_yen'])
            ?.toString() ??
        '';
    _notes.text = (v?['notes'] ?? w.defaults['notes']) as String;
    _work.text = (v?['work_name'] ?? w.defaults['work_name']) as String;
    _address.text =
        (v?['work_address'] ?? w.defaults['work_address']) as String;
    _payment.text =
        (v?['payment_conditions'] ?? w.defaults['payment_conditions'])
            as String;
    _dirty = false;
  }

  String _failure(Object error) {
    if (error is PostgrestException) {
      return switch (error.code) {
        '42501' => _t99(
          '会社・書類の権限が変わりました。画面を開き直してください。',
          'Company or document access changed. Reopen this page.',
        ),
        '40001' => _t99(
          '設定または原本が更新されています。再読み込みしてください。',
          'The plan or original changed. Reload to verify.',
        ),
        '22023' => _t99('入力内容を確認してください。', 'Check the entered values.'),
        '54000' => _t99(
          '一度に作成できる範囲を超えています。対象期間を確認してください。',
          'The requested period exceeds the processing limit. Check the period.',
        ),
        _ => _t99(
          '内容を確認できません。再読み込みしてください。',
          'Unable to verify the result. Reload.',
        ),
      };
    }
    return _t99(
      '内容を確認できません。再読み込みしてください。',
      'Unable to verify the result. Reload.',
    );
  }

  Future<bool> _discard() async =>
      !_dirty ||
      await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: CompanyLogoText113(_t99('未保存の入力があります', 'Unsaved changes')),
              content: CompanyLogoText113(
                _t99(
                  '入力を破棄して続けますか。',
                  'Discard the entered changes and continue?',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: CompanyLogoText113(_t99('戻る', 'Back')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: CompanyLogoText113(_t99('破棄して続ける', 'Discard and continue')),
                ),
              ],
            ),
          ) ==
          true;
  Future<void> _load({bool more = false}) async {
    if (_targetChanged) return;
    if (!more && !await _discard()) return;
    if (!mounted) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (_repo == null) throw StateError('Unavailable session');
      await _repo!.load(more: more);
      if (!mounted) return;
      if (!more) _fill();
    } catch (e) {
      if (mounted) _message = _failure(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_editable) {
      setState(
        () => _message = _t99(
          '状態が変わりました。再読み込みしてください。',
          'The state changed. Reload before continuing.',
        ),
      );
      return;
    }
    if (!_form.currentState!.validate()) return;
    MonthlyTradeValues99 values;
    try {
      values = MonthlyTradeValues99.fromJson({
        'mode': _mode,
        'start_month': _date(_start),
        'end_month': _hasEnd ? _date(_end) : null,
        'enabled': _enabled,
        'unit_price_yen': int.tryParse(_price.text),
        'notes': _notes.text,
        'work_name': _work.text,
        'work_address': _address.text,
        'payment_conditions': _payment.text,
      });
    } catch (_) {
      setState(
        () => _message = _t99(
          '期間と入力内容を確認してください。',
          'Check the period and entered values.',
        ),
      );
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: CompanyLogoText113(_t99('月次設定を保存', 'Save the monthly plan')),
        content: CompanyLogoText113(
          _t99(
            '対象月の注文書・請書を未署名で保存します。保存済み原本と既存の給与・支払金額は変更しません。',
            'Orders and acceptances for due months will be saved unsigned. Existing originals and payroll/payment amounts will remain unchanged.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: CompanyLogoText113(_t99('戻る', 'Back')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: CompanyLogoText113(_t99('保存する', 'Save')),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    if (!_editable) {
      setState(
        () => _message = _t99(
          '状態が変わりました。再読み込みしてください。',
          'The state changed. Reload before continuing.',
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final n = await _repo!.save(values);
      if (!mounted) return;
      _fill();
      _message = _t99(
        '保存内容を再確認しました。新しく$n件の未署名原本を保存しました。',
        'Saved values were verified. $n new unsigned originals were saved.',
      );
    } catch (e) {
      if (mounted) _message = _failure(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _requirePageCurrent() {
    if (!mounted || !_pageGuard.value || _targetChanged) {
      throw StateError('Document target changed');
    }
    _repo!.requireCurrent();
  }

  Future<void> _preview(MonthlyTradeSaved99 row) async {
    if (_busy || _targetChanged) return;
    setState(() => _busy = true);
    try {
      final repo = _repo!,
          copy = await repo.copy(row),
          bytes = await TradeDocumentFormRenderer.canonical(copy.payload);
      await repo.verifyCopy(copy);
      _requirePageCurrent();
      if (!mounted || _targetChanged) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => TradeDocumentOutputPage(
            payload: copy.payload,
            canonicalBytes: bytes,
            requireScope: _requirePageCurrent,
            scopeChanges: Listenable.merge([repo, _pageGuard]),
            refreshScope: () async {
              _requirePageCurrent();
              await repo.verifyCopy(copy);
              _requirePageCurrent();
            },
          ),
        ),
      );
    } catch (e) {
      if (mounted) _message = _failure(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _templates() async {
    if (!_editable || !await _discard() || !mounted) return;
    _dirty = false;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: CompanyLogoText113(_t99('登録済みテンプレート', 'Registered template')),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TradeDocumentTemplateSettingsSection(
                subjectKind: 'payment_certificate',
                companyId: widget.companyId,
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted) await _load();
  }

  String _date(DateTime v) =>
      '${v.year.toString().padLeft(4, '0')}-${v.month.toString().padLeft(2, '0')}-01';
  String _month(DateTime v) =>
      '${v.year}-${v.month.toString().padLeft(2, '0')}';
  Future<void> _pickMonth(bool end) async {
    final initial = end ? _end : _start;
    var year = initial.year, month = initial.month;
    final value = await showDialog<DateTime>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: CompanyLogoText113(
            end ? _t99('終了月', 'End month') : _t99('開始月', 'Start month'),
          ),
          content: SizedBox(
            width: 280,
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: year,
                    decoration: InputDecoration(labelText: _t99('年', 'Year')),
                    items: [
                      for (var y = 2000; y <= 2100; y++)
                        DropdownMenuItem(value: y, child: CompanyLogoText113('$y')),
                    ],
                    onChanged: (v) => set(() => year = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: month,
                    decoration: InputDecoration(labelText: _t99('月', 'Month')),
                    items: [
                      for (var m = 1; m <= 12; m++)
                        DropdownMenuItem(value: m, child: CompanyLogoText113('$m')),
                    ],
                    onChanged: (v) => set(() => month = v!),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: CompanyLogoText113(_t99('戻る', 'Back')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, DateTime(year, month)),
              child: CompanyLogoText113(_t99('選択', 'Select')),
            ),
          ],
        ),
      ),
    );
    if (value != null && mounted && _editable) {
      setState(() {
        if (end) {
          _end = value;
        } else {
          _start = value;
        }
        _dirty = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final w = _repo?.workspace;
    final saved = _repo?.saved ?? const <MonthlyTradeSaved99>[];
    Widget field(
      TextEditingController c,
      String label, {
      int lines = 1,
      int max = 240,
      bool required = true,
      bool number = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        enabled: _editable,
        maxLines: lines,
        maxLength: max,
        keyboardType: number ? TextInputType.number : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() => _dirty = true),
        validator: (v) {
          if (required && (v == null || v.trim().isEmpty)) {
            return _t99('入力してください', 'Required');
          }
          if (number &&
              (int.tryParse(v ?? '') == null ||
                  (int.tryParse(v ?? '') ?? 0) < 1 ||
                  (int.tryParse(v ?? '') ?? 0) > 2147483647)) {
            return _t99(
              '1円以上の整数を入力してください',
              'Enter a positive whole-yen amount',
            );
          }
          return null;
        },
      ),
    );
    return PopScope(
      canPop: (!_dirty && !_busy) || _allowPop,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _busy) return;
        if (await _discard() && mounted) {
          setState(() => _allowPop = true);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.pop(context);
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: CompanyLogoText113(_t99('月次注文書・請書', 'Monthly orders and acceptances')),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CompanyLogoText113(
                  widget.companyName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (_busy) const LinearProgressIndicator(),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: CompanyLogoText113(
                      _message!,
                      key: const ValueKey('monthly99-message'),
                    ),
                  ),
                if (_repo?.uncertain == true)
                  CompanyLogoText113(
                    _t99(
                      '保存結果が未確認です。再送せず、再読み込みまたは画面を開き直して保存内容を確認してください。',
                      'The save result is unconfirmed. Do not resend; reload or reopen this page to check the saved facts.',
                    ),
                    key: const ValueKey('monthly99-uncertain'),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _busy
                        ? null
                        : _repo?.requiresReopen == true
                        ? () {
                            setState(() => _allowPop = true);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) Navigator.maybePop(context);
                            });
                          }
                        : () => _load(),
                    icon: const Icon(Icons.refresh),
                    label: CompanyLogoText113(
                      _repo?.requiresReopen == true
                          ? _t99('閉じて開き直す', 'Close and reopen')
                          : _t99('再読み込み', 'Reload'),
                    ),
                  ),
                ),
                if (w != null && !_targetChanged) ...[
                  if (!w.canEdit) CompanyLogoText113(_t99('閲覧のみの権限です。', 'Read-only access.')),
                  CompanyLogoText113(
                    _t99(
                      '対象月の前月15日を発行日として、未署名の注文書・請書を一組ずつ保存します。数量・総額は未確定の単価契約です。',
                      'An unsigned order and acceptance are saved together, dated the 15th of the preceding month. Quantity and total remain unspecified in this unit-price agreement.',
                    ),
                  ),
                  const SizedBox(height: 16),
                  ExpansionTile(
                    title: CompanyLogoText113(_t99('使い方', 'How to use')),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: CompanyLogoText113(
                          _t99(
                            '対象期間は毎月1日〜末日、発行日は前月15日です。\n注文書・請書は未署名で保存します。\n停止する場合は「月次作成を有効にする」をOFFにして保存します。\n停止・設定変更後も保存済み原本は保持します。',
                            'Each work period runs from the first to the last day of the month, dated the 15th of the preceding month.\nOrders and acceptances are saved unsigned.\nTo stop, turn off Enable monthly generation and save.\nStopping or changing the plan keeps existing originals.',
                          ),
                        ),
                      ),
                    ],
                  ),
                  Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<String>(
                          key: ValueKey('mode-$_mode'),
                          initialValue: _mode,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: _t99('作成する月', 'Months to generate'),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'attendance_months',
                              child: CompanyLogoText113(
                                _t99('出勤実績がある月', 'Months with attendance'),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'active_until_contract_end',
                              child: CompanyLogoText113(
                                _t99(
                                  '契約期間中の各月',
                                  'Each month in the contract period',
                                ),
                              ),
                            ),
                          ],
                          onChanged: _editable
                              ? (v) => setState(() {
                                  _mode = v!;
                                  _dirty = true;
                                })
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: _editable
                                  ? () => _pickMonth(false)
                                  : null,
                              child: CompanyLogoText113(
                                '${_t99('開始月', 'Start month')} ${_month(_start)}',
                              ),
                            ),
                            if (_hasEnd)
                              OutlinedButton(
                                onPressed: _editable
                                    ? () => _pickMonth(true)
                                    : null,
                                child: CompanyLogoText113(
                                  '${_t99('終了月', 'End month')} ${_month(_end)}',
                                ),
                              ),
                          ],
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: CompanyLogoText113(_t99('終了月を指定', 'Specify an end month')),
                          value: _hasEnd,
                          onChanged: _editable
                              ? (v) => setState(() {
                                  _hasEnd = v!;
                                  _dirty = true;
                                })
                              : null,
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: CompanyLogoText113(
                            _t99('月次作成を有効にする', 'Enable monthly generation'),
                          ),
                          subtitle: CompanyLogoText113(
                            _t99(
                              '停止しても保存済み原本は保持します。',
                              'Disabling keeps all saved originals.',
                            ),
                          ),
                          value: _enabled,
                          onChanged: _editable
                              ? (v) => setState(() {
                                  _enabled = v;
                                  _dirty = true;
                                })
                              : null,
                        ),
                        field(
                          _price,
                          _t99(
                            '帳票専用の日額単価（円）',
                            'Document-only daily unit price (yen)',
                          ),
                          number: true,
                          max: 10,
                        ),
                        field(_work, _t99('工事名・業務名', 'Work name')),
                        field(_address, _t99('工事場所', 'Work address')),
                        field(
                          _payment,
                          _t99('支払条件', 'Payment conditions'),
                          lines: 3,
                          max: 400,
                        ),
                        field(
                          _notes,
                          _t99('特記事項', 'Special notes'),
                          lines: 5,
                          max: 1600,
                          required: false,
                        ),
                        FilledButton.icon(
                          key: const ValueKey('monthly99-save'),
                          onPressed: _editable ? _save : null,
                          icon: const Icon(Icons.save_outlined),
                          label: CompanyLogoText113(
                            _t99(
                              '設定を保存して対象月を作成',
                              'Save plan and generate due months',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ExpansionTile(
                    title: CompanyLogoText113(_t99('登録済みテンプレート', 'Registered template')),
                    children: [
                      ListTile(
                        title: CompanyLogoText113(_t99('注文文', 'Order text')),
                        subtitle: CompanyLogoText113(w.defaults['intro_text'] as String),
                      ),
                      ListTile(
                        title: CompanyLogoText113(_t99('承諾文', 'Acceptance text')),
                        subtitle: CompanyLogoText113(w.defaults['acceptance_text'] as String),
                      ),
                      TextButton(
                        onPressed: _editable ? _templates : null,
                        child: CompanyLogoText113(
                          _t99(
                            '登録済みテンプレートを確認・編集',
                            'Review or edit the registered template',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  CompanyLogoText113(
                    _t99('保存済みの月次原本', 'Saved monthly originals'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  CompanyLogoText113(
                    _t99(
                      '未署名の保存原本です。設定変更では書き換わりません。',
                      'These saved originals are unsigned and are not rewritten by plan changes.',
                    ),
                  ),
                  if (saved.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: CompanyLogoText113(_t99('保存済み原本はありません。', 'No saved originals.')),
                    ),
                  for (final month in saved.map((r) => r.month).toSet())
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CompanyLogoText113(
                              month.substring(0, 7),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            CompanyLogoText113(
                              '${_t99('発行日', 'Issue date')} ${saved.firstWhere((r) => r.month == month).issueDate}',
                            ),
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final row in saved.where(
                                  (r) => r.month == month,
                                ))
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _preview(row),
                                    icon: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                    ),
                                    label: CompanyLogoText113(
                                      row.kind == 'order'
                                          ? _t99('注文書を表示', 'View order')
                                          : _t99('請書を表示', 'View acceptance'),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (w.hasMore)
                    TextButton(
                      onPressed: _busy ? null : () => _load(more: true),
                      child: CompanyLogoText113(_t99('以前の月を表示', 'Load earlier months')),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

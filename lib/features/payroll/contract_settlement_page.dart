import '../../branding/company_logo_text113.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'common_allowance_entry_access.dart';
import '../../international/language_controller.dart';

String _tr(String source) => SkoLanguageController.tr(source);

const contractSettlementSources = {
  'payroll_social': '手当明細：本人負担の保険料',
  'payroll_employer_social': '月次業務支援費精算',
  'payroll_custom_deduction': '手当明細：個別の控除項目',
  'fixed': '月次業務支援費精算（固定額）',
};

// Display aliases only. Existing rule identities and financial source keys stay intact.
String contractSettlementDisplayName114(Map row) {
  final name = row['name']?.toString() ?? '';
  final compact = name.replaceAll(RegExp(r'\s'), '');
  if (row['source'] == 'payroll_employer_social' && const {
    '社会保険会社負担', '会社負担保険料', '社会保険料会社負担',
    '会社負担分の保険料', '社会保険の会社負担分',
  }.contains(compact)) {
    return '月次業務支援費精算';
  }
  return name;
}

String contractSettlementDisplayReason114(Map row) {
  final reason = row['reason']?.toString() ?? '';
  if (row['source'] == 'payroll_employer_social' &&
      reason == '契約に基づく精算：すみだ発行の手当明細に対応する会社負担保険料') {
    return '安全衛生管理及び業務支援に関する費用負担';
  }
  return reason;
}

/// One protected issuer/partner scope; no cross-company payroll reads.
class ContractSettlementRepository {
  ContractSettlementRepository(
    this.client,
    this.entry,
    this.companyId,
    this.partnerId,
    this.workerId, {
    this.selectableTargets = false,
  }) : _identity = client.auth.currentSession?.accessToken;
  final SupabaseClient client;
  final CommonAllowanceEntryAccess entry;
  final String companyId, partnerId;
  String? workerId;
  final bool selectableTargets;
  bool _targetSelected = false;
  void selectWorker(String? id) {
    if (!selectableTargets || !current) throw StateError('対象者を変更できません。');
    workerId = id;
    _targetSelected = true;
  }

  void useSavedWorker() => _targetSelected = false;
  final String? _identity;
  bool get current =>
      entry.isOpen &&
      _identity != null &&
      client.auth.currentSession?.accessToken == _identity;
  Future<Map<String, dynamic>> request(
    DateTime month, {
    List<Map<String, dynamic>>? rules,
    int? revision,
  }) async {
    if (!current) throw StateError('認証が切れました。開き直してください。');
    final requestedWorker = workerId, selected = _targetSelected;
    final day = '${month.year}-${month.month.toString().padLeft(2, '0')}-01';
    final raw = await client
        .rpc(
          rules == null
              ? (selectableTargets
                    ? 'contract_settlement_workspace83'
                    : 'contract_settlement_workspace82')
              : (selectableTargets
                    ? 'contract_settlement_save83'
                    : 'contract_settlement_save82'),
          params: {
            'p_company_id': companyId,
            'p_partner_id': partnerId,
            'p_month': day,
            'p_access': entry.access,
            if (rules == null && selectableTargets) ...{
              'p_worker_id': requestedWorker,
              'p_select_worker': selected,
            },
            if (rules != null) ...{
              'p_worker_id': requestedWorker,
              'p_expected_revision': revision,
              'p_rules': rules,
            },
          },
        )
        .setHeader('Authorization', 'Bearer $_identity')
        .timeout(const Duration(seconds: 25));
    if (!current ||
        raw is! Map ||
        raw['version'] != 1 ||
        raw['company_id'] != companyId ||
        raw['partner_id'] != partnerId ||
        raw['month'] != day ||
        raw['actor_id'] != client.auth.currentUser?.id ||
        raw['rules'] is! List ||
        raw['write_revision'] is! int ||
        (selectableTargets &&
            (raw['entry_version'] != 83 ||
                raw['workers'] is! List ||
                raw['target_locked'] is! bool)) ||
        (selectableTargets &&
            (selected || rules != null) &&
            raw['worker_id'] != requestedWorker) ||
        (!selectableTargets &&
            raw['worker_id'] != null &&
            raw['worker_id'] != requestedWorker)) {
      throw StateError('保存状態を確認できません。再保存せず再読み込みしてください。');
    }
    return Map<String, dynamic>.from(raw);
  }
}

class ContractSettlementPage extends StatefulWidget {
  const ContractSettlementPage({
    super.key,
    required this.repository,
    required this.companyName,
    required this.initialMonth,
  });
  final ContractSettlementRepository repository;
  final String companyName;
  final DateTime initialMonth;
  @override
  State<ContractSettlementPage> createState() => _ContractSettlementPageState();
}

class _ContractSettlementPageState extends State<ContractSettlementPage> {
  late DateTime _month;
  List<Map<String, dynamic>> _rules = [];
  List<Map> _options = [];
  List<Map> _workers = [];
  bool _targetLocked = false;
  int _revision = 0, _generation = 0;
  bool _loading = true, _saving = false, _uncertain = false, _editable = false;
  String? _message;
  StreamSubscription? _auth;
  @override
  void initState() {
    super.initState();
    _month = DateTime(widget.initialMonth.year, widget.initialMonth.month);
    widget.repository.entry.addListener(_scopeChanged);
    _auth = widget.repository.client.auth.onAuthStateChange.listen(
      (_) => _scopeChanged(),
    );
    _load();
  }

  @override
  void didUpdateWidget(covariant ContractSettlementPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository == widget.repository) return;
    oldWidget.repository.entry.removeListener(_scopeChanged);
    _auth?.cancel();
    widget.repository.entry.addListener(_scopeChanged);
    _auth = widget.repository.client.auth.onAuthStateChange.listen(
      (_) => _scopeChanged(),
    );
    _month = DateTime(widget.initialMonth.year, widget.initialMonth.month);
    _workers = [];
    _rules = [];
    _options = [];
    _uncertain = false;
    _saving = false;
    _editable = false;
    _load();
  }

  void _scopeChanged() {
    if (!mounted || widget.repository.current) return;
    _generation++;
    setState(() {
      _rules = [];
      _options = [];
      _workers = [];
      _editable = false;
    });
  }

  @override
  void dispose() {
    widget.repository.entry.removeListener(_scopeChanged);
    _auth?.cancel();
    super.dispose();
  }

  void _accept(Map<String, dynamic> value) {
    if (widget.repository.selectableTargets) {
      widget.repository.selectWorker(value['worker_id'] as String?);
    }
    _rules = (value['rules'] as List)
        .map((r) => Map<String, dynamic>.from(r as Map))
        .toList();
    _options = (value['custom_options'] as List).cast<Map>();
    _revision = value['write_revision'] as int;
    _editable = value['can_edit'] == true;
    _workers = (value['workers'] as List? ?? []).cast<Map>();
    _targetLocked = value['target_locked'] == true;
  }

  Future<void> _load({bool keepRules = false}) async {
    final previousRules = _rules;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _message = null;
      _rules = [];
      _options = [];
    });
    try {
      final result = await widget.repository.request(_month);
      if (!mounted || generation != _generation) return;
      setState(() {
        _accept(result);
        if (keepRules) _rules = previousRules;
        _uncertain = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _message = '設定を読み込めませんでした。認証と権限を確認して再読み込みしてください。');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    final repository = widget.repository, generation = _generation;
    if (widget.repository.workerId == null &&
        _rules.any((r) => r['source'] != 'fixed')) {
      setState(() => _message = '明細に連動する項目には対象者を選んでください。');
      return;
    }
    if (_rules.any(
      (r) =>
          r['source'] == 'payroll_custom_deduction' &&
          !_options.any((o) => o['key'] == r['source_key']),
    )) {
      setState(() => _message = '対象月の明細にある控除項目を選び直してください。');
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      final result = await widget.repository.request(
        _month,
        rules: _rules,
        revision: _revision,
      );
      if (!mounted ||
          generation != _generation ||
          repository != widget.repository) {
        return;
      }
      setState(() {
        _accept(result);
        _message = '設定を保存しました。対象月の手当明細と支払証明書の下書きを再計算してください。';
      });
    } catch (_) {
      if (mounted &&
          generation == _generation &&
          repository == widget.repository) {
        setState(() {
          _uncertain = true;
          _message = '保存を確認できません。重複操作を避け、再読み込みして設定を確認してください。';
        });
      }
    } finally {
      if (mounted &&
          generation == _generation &&
          repository == widget.repository) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _chooseWorker() async {
    final repository = widget.repository, generation = _generation;
    final choice = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => _SettlementTargetPage(
          repository: widget.repository,
          workers: _workers,
        ),
      ),
    );
    if (!mounted ||
        generation != _generation ||
        repository != widget.repository ||
        !repository.current ||
        choice == null) {
      return;
    }
    widget.repository.selectWorker(choice['id'] as String?);
    await _load(keepRules: true);
  }

  Future<void> _edit(int? index) async {
    final repository = widget.repository, generation = _generation;
    final value = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => _RuleEditor(
          original: index == null ? null : _rules[index],
          options: _options,
          repository: widget.repository,
        ),
      ),
    );
    if (!mounted ||
        generation != _generation ||
        repository != widget.repository ||
        !repository.current ||
        value == null) {
      return;
    }
    setState(() {
      if (index == null) {
        _rules.add(value);
      } else {
        _rules[index] = value;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    if (!widget.repository.current) {
      return Scaffold(
        appBar: AppBar(title: CompanyLogoText113(_tr('契約に基づく精算項目'))),
        body: Center(child: CompanyLogoText113(_tr('認証状態が変わりました。画面を開き直してください。'))),
      );
    }
    final enabled = !_loading && !_saving && !_uncertain && _editable;
    return Scaffold(
      appBar: AppBar(title: CompanyLogoText113(_tr('契約に基づく精算項目'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CompanyLogoText113(
            widget.companyName,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Row(
            children: [
              IconButton(
                onPressed: _saving || _loading
                    ? null
                    : () {
                        widget.repository.useSavedWorker();
                        _month = DateTime(_month.year, _month.month - 1);
                        _load();
                      },
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: CompanyLogoText113(
                  SkoLanguageController.trParams('{year}年{month}月から適用', {
                    'year': _month.year,
                    'month': _month.month,
                  }),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                onPressed: _saving || _loading
                    ? null
                    : () {
                        widget.repository.useSavedWorker();
                        _month = DateTime(_month.year, _month.month + 1);
                        _load();
                      },
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          CompanyLogoText113(
            _tr(
              '安全衛生管理及び業務支援に関する費用負担を、同じ対象月の支払証明書に反映します。明細連動の金額は毎月計算し、固定額は変更するまで継続します。確定済み帳票は変更しません。',
            ),
          ),
          if (widget.repository.selectableTargets && !_loading)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: CompanyLogoText113(_tr('精算元の対象者')),
              subtitle: CompanyLogoText113(
                widget.repository.workerId == null
                    ? _tr('固定額のみ（対象者なし）')
                    : _workers
                              .where(
                                (w) => w['id'] == widget.repository.workerId,
                              )
                              .map((w) => w['name'] ?? _tr('氏名未設定'))
                              .firstOrNull
                              ?.toString() ??
                          _tr('対象者を確認してください'),
              ),
              trailing: _targetLocked
                  ? const Icon(Icons.lock_outline)
                  : const Icon(Icons.chevron_right),
              onTap: enabled && !_targetLocked ? _chooseWorker : null,
            ),
          if (_loading) const LinearProgressIndicator(),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: CompanyLogoText113(_tr(_message!)),
            ),
          for (var i = 0; i < _rules.length; i++)
            Card(
              child: ListTile(
                title: CompanyLogoText113(_tr(contractSettlementDisplayName114(_rules[i]))),
                subtitle: CompanyLogoText113(
                  '${_tr(contractSettlementSources[_rules[i]['source']]!)}${_rules[i]['source'] == 'fixed' ? SkoLanguageController.trParams('：{amount}円／月', {'amount': _rules[i]['amount_yen']}) : ''}\n${contractSettlementDisplayReason114(_rules[i])}',
                ),
                isThreeLine: true,
                onTap: enabled ? () => _edit(i) : null,
                trailing: IconButton(
                  tooltip: _tr('項目を削除'),
                  onPressed: enabled
                      ? () => setState(() => _rules.removeAt(i))
                      : null,
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            ),
          TextButton.icon(
            onPressed: enabled && _rules.length < 20 ? () => _edit(null) : null,
            icon: const Icon(Icons.add),
            label: CompanyLogoText113(_tr('精算項目を追加')),
          ),
          CompanyLogoText113(_tr('経費・立替金は既存の経費精算設定で対象を指定します。同じ費用をここで重ねて登録しないでください。')),
          FilledButton(
            onPressed: enabled ? _save : null,
            child: CompanyLogoText113(_saving ? _tr('保存中…') : _tr('この月からの設定を保存')),
          ),
          TextButton(
            onPressed: _saving || _loading
                ? null
                : () {
                    widget.repository.useSavedWorker();
                    _load();
                  },
            child: CompanyLogoText113(_tr('再読み込み')),
          ),
        ],
      ),
    );
  }
}

class _RuleEditor extends StatefulWidget {
  const _RuleEditor({
    required this.original,
    required this.options,
    required this.repository,
  });
  final Map<String, dynamic>? original;
  final List<Map> options;
  final ContractSettlementRepository repository;
  @override
  State<_RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends State<_RuleEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: contractSettlementDisplayName114(widget.original ?? const {}));
  late final _reason = TextEditingController(text: contractSettlementDisplayReason114(widget.original ?? const {}));
  late final _amount = TextEditingController(
    text: '${widget.original?['amount_yen'] ?? 0}',
  );
  late String _source = widget.original?['source'] ?? 'fixed';
  late String? _key = widget.original?['source_key'];
  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.repository.entry.addListener(_changed);
  }

  @override
  void dispose() {
    widget.repository.entry.removeListener(_changed);
    _name.dispose();
    _reason.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: CompanyLogoText113(_tr('精算項目の設定'))),
      body: !widget.repository.current
          ? Center(child: CompanyLogoText113(_tr('認証状態が変わりました。開き直してください。')))
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _name,
                    maxLength: 80,
                    decoration: InputDecoration(
                      labelText: _tr('月次業務支援費精算の項目名'),
                    ),
                    validator: (s) => s == null || s.trim().isEmpty
                        ? _tr('項目名を入力してください')
                        : null,
                  ),
                  TextFormField(
                    controller: _reason,
                    maxLength: 500,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: _tr('安全衛生管理及び業務支援に関する費用負担'),
                    ),
                    validator: (s) => s == null || s.trim().isEmpty
                        ? _tr('理由を入力してください')
                        : null,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _source,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: _tr('金額の参照元')),
                    items: [
                      for (final source in contractSettlementSources.entries)
                        DropdownMenuItem(
                          value: source.key,
                          enabled:
                              (source.key == 'fixed' ||
                                  widget.repository.workerId != null) &&
                              (source.key != 'payroll_custom_deduction' ||
                                  widget.options.isNotEmpty),
                          child: CompanyLogoText113(
                            _tr(source.value),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (s) => setState(() => _source = s!),
                  ),
                  if (_source == 'payroll_custom_deduction')
                    DropdownButtonFormField<String>(
                      initialValue: widget.options.any((o) => o['key'] == _key)
                          ? _key
                          : null,
                      isExpanded: true,
                      items: [
                        for (final o in widget.options)
                          DropdownMenuItem(
                            value: o['key'] as String,
                            child: CompanyLogoText113(o['name'] as String),
                          ),
                      ],
                      onChanged: (s) => _key = s,
                      validator: (s) => s == null ? _tr('控除項目を選んでください') : null,
                    ),
                  if (_source == 'fixed')
                    TextFormField(
                      controller: _amount,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: _tr('毎月の固定額（円）')),
                      validator: (s) {
                        final n = int.tryParse(s ?? '');
                        return n == null || n < 0 || n > 2147483647
                            ? _tr('0以上の整数を入力してください')
                            : null;
                      },
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      if (!widget.repository.current ||
                          !_form.currentState!.validate()) {
                        return;
                      }
                      Navigator.pop(context, <String, dynamic>{
                        'name': widget.original != null && _name.text.trim() == contractSettlementDisplayName114(widget.original!)
                            ? widget.original!['name'] : _name.text.trim(),
                        'reason': widget.original != null && _reason.text.trim() == contractSettlementDisplayReason114(widget.original!)
                            ? widget.original!['reason'] : _reason.text.trim(),
                        'source': _source,
                        if (_source == 'fixed')
                          'amount_yen': int.parse(_amount.text),
                        if (_source == 'payroll_custom_deduction')
                          'source_key': _key,
                      });
                    },
                    child: CompanyLogoText113(_tr('この項目を使用')),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SettlementTargetPage extends StatefulWidget {
  const _SettlementTargetPage({
    required this.repository,
    required this.workers,
  });
  final ContractSettlementRepository repository;
  final List<Map> workers;
  @override
  State<_SettlementTargetPage> createState() => _SettlementTargetPageState();
}

class _SettlementTargetPageState extends State<_SettlementTargetPage> {
  @override
  void initState() {
    super.initState();
    widget.repository.entry.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.repository.entry.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: CompanyLogoText113(_tr('精算元の対象者'))),
      body: !widget.repository.current
          ? Center(child: CompanyLogoText113(_tr('認証状態が変わりました。画面を開き直してください。')))
          : ListView(
              children: [
                Padding(
                  padding: EdgeInsets.all(16),
                  child: CompanyLogoText113(
                    _tr('この協力会社に紐づく対象者だけ表示します。対象者を選ばない場合は固定額のみ設定できます。'),
                  ),
                ),
                ListTile(
                  title: CompanyLogoText113(_tr('固定額のみ（対象者なし）')),
                  onTap: () =>
                      Navigator.pop(context, <String, dynamic>{'id': null}),
                ),
                for (final worker in widget.workers)
                  ListTile(
                    title: CompanyLogoText113(worker['name'] as String? ?? _tr('氏名未設定')),
                    onTap: () => Navigator.pop(context, <String, dynamic>{
                      'id': worker['id'],
                    }),
                  ),
              ],
            ),
    );
  }
}

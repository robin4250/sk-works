import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import '../../domain/municipal_nhi_calculator.dart';
import 'domain/construction_nhi_calculator.dart';

/// A draft for the existing tax-condition writer, never a separate payroll write.
class NationalHealthDraft86 {
  NationalHealthDraft86(Map<String, dynamic> value)
    : value = Map<String, dynamic>.unmodifiable(value) {
    if (!validNationalHealthValue86(value)) {
      throw const FormatException('Invalid national health draft');
    }
  }
  final Map<String, dynamic> value;
  String get month => value['payroll_month'] as String;
}

bool validNationalHealthValue86(Object? raw) {
  if (raw is! Map ||
      raw.length != 6 ||
      raw.keys.any(
        (k) => !const {
          'scheme',
          'payment_method',
          'insurance_month',
          'payroll_month',
          'employee_premiums',
          'source',
        }.contains(k),
      ) ||
      !['municipal_nhi', 'national_union'].contains(raw['scheme']) ||
      ![
        'direct_payment',
        'payroll_deduction',
      ].contains(raw['payment_method']) ||
      raw['payroll_month'] is! String ||
      !RegExp(r'^20\d{2}-(0[1-9]|1[0-2])-01$').hasMatch(raw['payroll_month']) ||
      raw['insurance_month'] is! String ||
      !RegExp(r'^20\d{2}-(0[1-9]|1[0-2])-01$').hasMatch(raw['insurance_month'])) {
    return false;
  }
  final premiums = raw['employee_premiums'], source = raw['source'];
  if (premiums is! Map ||
      premiums.length != 3 ||
      ['health_insurance', 'nursing_insurance', 'child_support'].any(
        (k) =>
            premiums[k] is! int ||
            (premiums[k] as int) < 0 ||
            (premiums[k] as int) > 2147483647,
      )) {
    return false;
  }
  if (premiums.values.fold<int>(0, (a, b) => a + (b as int)) > 2147483647) {
    return false;
  }
  return source is Map &&
      source.length == 3 &&
      source.keys.every(
        (k) => const {'kind', 'reference', 'calculation_version'}.contains(k),
      ) &&
      ['notice', 'calculator'].contains(source['kind']) &&
      source['reference'] is String &&
      (source['reference'] as String).trim().isNotEmpty &&
      (source['reference'] as String).length <= 240 &&
      source['calculation_version'] is String &&
      (source['calculation_version'] as String).trim().isNotEmpty &&
      (source['calculation_version'] as String).length <= 128;
}

class NationalHealthInsurancePage86 extends StatefulWidget {
  const NationalHealthInsurancePage86({
    super.key,
    required this.initialMonth,
    required this.canApply,
    this.initialBirthDate,
    this.initialInsuranceMonth,
  });
  final DateTime initialMonth;
  final bool canApply;
  final String? initialBirthDate;
  final DateTime? initialInsuranceMonth;
  @override
  State<NationalHealthInsurancePage86> createState() =>
      _NationalHealthInsurancePage86State();
}

class _InsuredInput86 {
  final birth = TextEditingController(), income = TextEditingController();
  void dispose() {
    birth.dispose();
    income.dispose();
  }
}

class _NationalHealthInsurancePage86State
    extends State<NationalHealthInsurancePage86> {
  final _payrollMonth = TextEditingController();
  final _month = TextEditingController(),
      _providerName = TextEditingController(),
      _reference = TextEditingController();
  final _judgmentIncome = TextEditingController(),
      _recipientCount = TextEditingController(text: '0');
  final _members = <_InsuredInput86>[_InsuredInput86()];
  final _notice = {
    for (final k in ['health_insurance', 'nursing_insurance', 'child_support'])
      k: TextEditingController(),
  };
  String? _provider, _payment;
  ConstructionNhiMemberType? _memberType;
  bool _declared = false, _special = false, _usingNotice = false;
  Map<String, int>? _premiums;
  int? _annual;
  String? _error, _source;
  List<String> _notices = [];
  String tr(String s) => SkoLanguageController.tr(s);
  bool get _municipal =>
      _provider == 'sumida' || _provider == 'other_municipal';
  bool get _noticeProvider =>
      _provider == 'other_municipal' || _provider == 'other_union';
  String get _monthKey => '${_month.text}-01';
  @override
  void initState() {
    super.initState();
    _payrollMonth.text =
        '${widget.initialMonth.year}-${widget.initialMonth.month.toString().padLeft(2, '0')}';
    final insurance = widget.initialInsuranceMonth;
    _month.text = insurance == null
        ? ''
        : '${insurance.year}-${insurance.month.toString().padLeft(2, '0')}';
    _members.first.birth.text = widget.initialBirthDate ?? '';
  }

  @override
  void dispose() {
    for (final c in [
      _month,
      _payrollMonth,
      _providerName,
      _reference,
      _judgmentIncome,
      _recipientCount,
      ..._notice.values,
    ]) {
      c.dispose();
    }
    for (final m in _members) {
      m.dispose();
    }
    super.dispose();
  }

  DateTime _date(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      throw const FormatException();
    }
    final d = DateTime.tryParse(value);
    if (d == null || d.toIso8601String().substring(0, 10) != value) {
      throw const FormatException();
    }
    return d;
  }

  DateTime _insuranceMonth() {
    if (!RegExp(r'^20\d{2}-(0[1-9]|1[0-2])$').hasMatch(_month.text)) {
      throw const FormatException();
    }
    return _date(_monthKey);
  }

  void _clear() {
    _premiums = null;
    _annual = null;
    _error = null;
    _source = null;
    _notices = [];
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool money = false,
    String? keyName,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: TextField(
      key: keyName == null ? null : ValueKey(keyName),
      controller: c,
      keyboardType: money ? TextInputType.number : TextInputType.text,
      onChanged: (_) => setState(_clear),
      decoration: InputDecoration(
        labelText: tr(label),
        border: const OutlineInputBorder(),
      ),
    ),
  );
  void _calculate() {
    setState(_clear);
    try {
      final month = _insuranceMonth();
      if (!RegExp(r'^20\d{2}-(0[1-9]|1[0-2])$').hasMatch(_payrollMonth.text)) {
        throw const FormatException();
      }
      _date('${_payrollMonth.text}-01');
      if (_provider == null) {
        setState(() => _error = tr('保険者を選択してください。'));
        return;
      }
      if (_noticeProvider || _usingNotice) {
        if (_reference.text.trim().isEmpty ||
            (_noticeProvider && _providerName.text.trim().isEmpty)) {
          throw const FormatException();
        }
        final values = <String, int>{};
        for (final e in _notice.entries) {
          final v = int.tryParse(e.value.text);
          if (v == null || v < 0 || v > 2147483647) {
            throw const FormatException();
          }
          values[e.key] = v;
        }
        if (values.values.fold<int>(0, (a, b) => a + b) > 2147483647) {
          throw const FormatException();
        }
        setState(() {
          _premiums = values;
          _source = _reference.text.trim();
        });
        return;
      }
      if (_provider == 'construction') {
        if (_memberType == null) {
          setState(() => _error = tr('加入区分を選択してください。'));
          return;
        }
        final people = [
          for (var i = 0; i < _members.length; i++)
            ConstructionNhiPerson(
              id: 'insured-$i',
              birthDate: _date(_members[i].birth.text),
            ),
        ];
        final q = ConstructionNhiCalculator().calculate(
          insuranceMonth: month,
          memberType: _memberType!,
          member: people.first,
          family: people.skip(1).toList(),
          specialReduction: _special,
        );
        setState(() {
          _premiums = q.employeePremiums;
          _source = ConstructionNhiQuote.sourceUrl;
        });
      } else {
        final fy = month.month >= 4 ? month.year : month.year - 1;
        final q = quoteMunicipalNhi(
          MunicipalNhiHousehold(
            municipalityCode: '131075',
            fiscalYear: fy,
            members: [
              for (var i = 0; i < _members.length; i++)
                MunicipalNhiMember(
                  id: 'insured-$i',
                  birthDate: _date(_members[i].birth.text),
                  previousYearIncomeYen: int.tryParse(_members[i].income.text),
                  declared: _declared,
                ),
            ],
            reductionJudgmentIncomeYen: int.tryParse(_judgmentIncome.text),
            salaryPensionRecipientCount:
                int.tryParse(_recipientCount.text) ?? -1,
            allHouseholdIncomeDeclared: _declared,
            specialCases: _special ? ['notice_required'] : const [],
          ),
        );
        setState(() {
          _annual = q.annualEstimateYen;
          _notices = q.notices;
          _source = q.sourceUrls.first;
        });
      }
    } on UnsupportedError {
      setState(() => _error = tr('この条件の自動計算は対象外です。保険者の通知額を登録してください。'));
    } catch (_) {
      setState(() => _error = tr('対象月・生年月日・所得・通知額を確認してください。空欄を0円として扱いません。'));
    }
  }

  Future<void> _apply() async {
    if (!widget.canApply ||
        _premiums == null ||
        _payment == null ||
        _provider == null) {
      return;
    }
    final reference = _noticeProvider
        ? '${_providerName.text.trim()} / ${_source!}'
        : _source!;
    if (reference.length > 240) {
      setState(() => _error = tr('保険者名と根拠は合わせて240文字以内で入力してください。'));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('この月の給与条件に入力しますか？')),
        content: Text(
          '${tr('給与月')}：${_payrollMonth.text}\n${tr('保険月')}：${_month.text}\n${tr('ここでは保存しません。健康保険・介護保険・支援金の勤務先料率は外し、この月の国保等を使います。厚生年金・雇用保険は変更しません。')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(tr('条件に入力')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    Navigator.pop(
      context,
      NationalHealthDraft86({
        'scheme': _municipal ? 'municipal_nhi' : 'national_union',
        'payment_method': _payment,
        'insurance_month': _monthKey,
        'payroll_month': '${_payrollMonth.text}-01',
        'employee_premiums': Map<String, int>.from(_premiums!),
        'source': {
          'kind': _noticeProvider || _usingNotice ? 'notice' : 'calculator',
          'reference': reference,
          'calculation_version': _noticeProvider || _usingNotice
              ? 'notice-monthly-v1'
              : ConstructionNhiQuote.calculationVersion,
        },
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('国保・建設国保を計算'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(tr('加入の申込みではありません。選択した保険者・年度の試算と、通知額の入力を行います。')),
            if (!widget.canApply)
              Text(tr('現在は試算のみです。対応した保存機能・編集権限・料率計算モードが必要です。')),
            DropdownButtonFormField<String>(
              key: const ValueKey('national-provider'),
              initialValue: _provider,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('保険者を選択')),
              items: [
                for (final e in const {
                  'construction': '全国建設工事業国保（対応表で月額計算）',
                  'sumida': '墨田区国保（対応表で年額試算）',
                  'other_municipal': 'その他の市区町村国保（通知額）',
                  'other_union': 'その他の国保組合（通知額）',
                }.entries)
                  DropdownMenuItem(
                    value: e.key,
                    child: Text(tr(e.value), maxLines: 2),
                  ),
              ],
              onChanged: (v) => setState(() {
                _provider = v;
                _usingNotice = false;
                _clear();
              }),
            ),
            _field(
              _payrollMonth,
              '控除を反映する給与月（YYYY-MM）',
              keyName: 'national-payroll-month',
            ),
            _field(_month, '対象の保険月（YYYY-MM）', keyName: 'national-month'),
            if (_provider != null) ...[
              Text(tr('年度は対象の保険月から判定します。未登録年度は自動計算しません。')),
              if (_noticeProvider) _field(_providerName, '保険者の正式名称'),
              if (_provider == 'construction')
                DropdownButtonFormField<ConstructionNhiMemberType>(
                  isExpanded: true,
                  initialValue: _memberType,
                  decoration: InputDecoration(labelText: tr('加入区分')),
                  items: [
                    for (final e in const {
                      ConstructionNhiMemberType.corporateOwner: '法人の事業主',
                      ConstructionNhiMemberType.corporateEmployee: '法人の従業員',
                      ConstructionNhiMemberType.soleProprietor: '個人事業主',
                      ConstructionNhiMemberType.soleProprietorEmployee:
                          '個人事業所の従業員',
                      ConstructionNhiMemberType.independentContractor: '一人親方',
                    }.entries)
                      DropdownMenuItem(value: e.key, child: Text(tr(e.value))),
                  ],
                  onChanged: (v) => setState(() {
                    _memberType = v;
                    _clear();
                  }),
                ),
              if (!_noticeProvider) ...[
                Text(tr('本人と、この保険に加入している家族だけを入力してください。家族全員を自動追加しません。')),
                for (var i = 0; i < _members.length; i++)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        children: [
                          Text(tr(i == 0 ? '本人' : '加入家族')),
                          _field(
                            _members[i].birth,
                            '生年月日（YYYY-MM-DD）',
                            keyName: 'national-birth-$i',
                          ),
                          if (_municipal)
                            _field(
                              _members[i].income,
                              '前年の総所得等（円・給与収入ではありません）',
                              money: true,
                            ),
                        ],
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    if (_members.length < 30) _members.add(_InsuredInput86());
                    _clear();
                  }),
                  icon: const Icon(Icons.add),
                  label: Text(tr('加入家族を追加')),
                ),
                ExpansionTile(
                  title: Text(tr('軽減・所得申告などの確認')),
                  children: [
                    if (_municipal) ...[
                      _field(_judgmentIncome, '世帯主等を含む軽減判定所得（円）', money: true),
                      _field(_recipientCount, '給与・年金所得者等の人数', money: true),
                      CheckboxListTile(
                        value: _declared,
                        title: Text(tr('世帯の所得申告を確認済み')),
                        onChanged: (v) => setState(() {
                          _declared = v == true;
                          _clear();
                        }),
                      ),
                    ],
                    CheckboxListTile(
                      value: _special,
                      title: Text(tr('減免・年度途中の加入など通知確認が必要な事情がある')),
                      onChanged: (v) => setState(() {
                        _special = v == true;
                        _clear();
                      }),
                    ),
                  ],
                ),
                CheckboxListTile(
                  value: _usingNotice,
                  title: Text(tr('計算表ではなく通知書の月額を入力する')),
                  onChanged: (v) => setState(() {
                    _usingNotice = v == true;
                    _clear();
                  }),
                ),
              ],
              if (_noticeProvider || _usingNotice) ...[
                _field(_reference, '通知書の名称・根拠'),
                _field(
                  _notice['health_insurance']!,
                  '当月の医療分・後期高齢者支援分（円）',
                  money: true,
                ),
                _field(
                  _notice['nursing_insurance']!,
                  '当月の介護分（円・対象外は0）',
                  money: true,
                ),
                _field(
                  _notice['child_support']!,
                  '当月の子ども・子育て支援分（円・対象外は0）',
                  money: true,
                ),
              ],
              DropdownButtonFormField<String>(
                key: const ValueKey('national-payment'),
                initialValue: _payment,
                decoration: InputDecoration(labelText: tr('納付方法を選択')),
                items: [
                  DropdownMenuItem(
                    value: 'direct_payment',
                    child: Text(tr('本人が直接納付する')),
                  ),
                  DropdownMenuItem(
                    value: 'payroll_deduction',
                    child: Text(tr('この月の給与から控除する')),
                  ),
                ],
                onChanged: (v) => setState(() => _payment = v),
              ),
              FilledButton(
                key: const ValueKey('national-calculate'),
                onPressed: _calculate,
                child: Text(
                  tr(_noticeProvider || _usingNotice ? '通知額を確認' : '保存しない試算'),
                ),
              ),
            ],
            if (_error != null) Text(_error!),
            if (_source != null) Text('${tr('算定根拠')}：$_source'),
            if (_annual != null) Text('${tr('年額の試算')}：¥$_annual'),
            if (_annual != null || _provider == 'sumida')
              Text(tr('年額は給与控除額ではありません。12分割や納期への自動変換は行いません。月額は通知書で確認してください。')),
            for (final n in _notices) Text(tr(n)),
            if (_premiums != null) ...[
              for (final e in _premiums!.entries)
                Text(
                  '${tr(const {'health_insurance': '医療分・後期高齢者支援分', 'nursing_insurance': '介護分', 'child_support': '子ども・子育て支援分'}[e.key]!)}：¥${e.value}',
                ),
              Text(tr('会社負担分を自動で作成しません。直接納付の場合、給与の控除は0円です。')),
              if (_payment == null) Text(tr('給与条件に入力する前に、納付方法を選択してください。')),
              OutlinedButton(
                key: const ValueKey('national-apply'),
                onPressed: widget.canApply && _payment != null ? _apply : null,
                child: Text(tr('この月の給与条件に入力（まだ保存しない）')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

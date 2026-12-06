import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import 'site_payment_agreement_document.dart';
import 'site_payment_terms_comparison.dart';
import 'site_contract_review_page.dart';
import 'site_contract_action_coordinator.dart';
import 'site_contract_action_review_page.dart';
import 'site_contract_confirmation_mode.dart';
import 'payment_certificates_page.dart';

/// Only the deployed, enabled server workspace exposes editable agreements.
class SitePaymentAgreementPage extends StatefulWidget {
  const SitePaymentAgreementPage({super.key, this.sharedItemId});
  final String? sharedItemId;
  @override
  State<SitePaymentAgreementPage> createState() =>
      _SitePaymentAgreementPageState();
}

class _SitePaymentAgreementPageState extends State<SitePaymentAgreementPage> {
  String? _company;
  String? _item;
  Map<String, dynamic>? _workspace;
  List<Map<String, dynamic>> _targets = [];
  bool _busy = true;
  String? _error;
  var _confirmationMode = SiteContractConfirmationMode.unknown;
  SupabaseClient get _client => SupabaseBackend.client;

  @override
  void initState() {
    super.initState();
    _item = widget.sharedItemId;
    _load();
  }

  Future<void> _load() async {
    if (!SupabaseBackend.isInitialized || _client.auth.currentUser == null) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'ログインが必要です。';
        });
      }
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _workspace = null;
      _confirmationMode = SiteContractConfirmationMode.unknown;
    });
    try {
      final memberships = await _client
          .from('company_members')
          .select('company_id')
          .eq('user_id', _client.auth.currentUser!.id)
          .limit(1);
      if (memberships.isEmpty) throw StateError('会社情報が見つかりません。');
      _company = memberships.first['company_id'].toString();
      final raw = await _client.rpc(
        'site_payment_agreement_targets',
        params: {'p_company': _company},
      );
      _targets = [
        if (raw is List)
          for (final item in raw)
            if (item is Map) Map<String, dynamic>.from(item),
      ];
      if (_item != null) {
        final rawWorkspace = await _client.rpc(
          'site_payment_agreement_workspace',
          params: {'p_item': _item, 'p_company': _company},
        );
        _workspace = Map<String, dynamic>.from(rawWorkspace as Map);
        try {
          final sealed = await _client.rpc(
            'site_contract_workspace',
            params: {'p_item': _item, 'p_company': _company},
          );
          _confirmationMode = siteContractConfirmationMode(sealed);
        } on PostgrestException catch (error) {
          // Only an explicitly absent sealed API permits the deployed legacy path.
          _confirmationMode = const {'42883', 'PGRST202'}.contains(error.code)
              ? SiteContractConfirmationMode.legacy
              : SiteContractConfirmationMode.unknown;
        } catch (_) {
          _confirmationMode = SiteContractConfirmationMode.unknown;
        }
      }
    } on PostgrestException catch (e) {
      _error = e.code == '42883' || e.code == 'PGRST202' || e.code == '55000'
          ? '現場別支払合意はまだ利用できません。'
          : e.message;
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _busy = false);
  }

  List<Map<String, dynamic>> get _proposals => [
    if (_workspace?['proposals'] is List)
      for (final p in _workspace!['proposals'] as List)
        if (p is Map) Map<String, dynamic>.from(p),
  ];

  Widget _contractReview() => OutlinedButton.icon(
    icon: const Icon(Icons.fact_check_outlined),
    label: Text(SkoLanguageController.tr("契約候補を確認")),
    onPressed: _company == null || _item == null
        ? null
        : () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SiteContractReviewPage(
                sharedItemId: _item!,
                companyId: _company!,
              ),
            ),
          ),
  );

  Future<void> _confirm(Map<String, dynamic> proposal) async {
    if (_confirmationMode != SiteContractConfirmationMode.legacy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await _client.rpc(
        'confirm_site_payment_terms',
        params: {'p_proposal': proposal['id'], 'p_company': _company},
      );
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _busy = false;
        });
      }
    }
  }

  Future<void> _edit() async {
    final latest = _proposals.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(_proposals.first['terms'] as Map);
    if (latest.isEmpty && _workspace?['own_site_billing'] is Map) {
      final source = Map<String, dynamic>.from(
        _workspace!['own_site_billing'] as Map,
      );
      final price =
          (source['billing_square_meter_unit_price_yen'] as num?) ?? 0;
      final area = (source['billing_square_meter_quantity'] as num?) ?? 0;
      final lump = (source['billing_contract_amount_yen'] as num?) ?? 0;
      if (price > 0 && area > 0) {
        latest.addAll({
          'mode': 'square_meter',
          'unit_price_yen': price,
          'area': area,
          'base_amount_yen': price * area,
        });
      } else if (lump > 0) {
        latest.addAll({'mode': 'lump_sum', 'base_amount_yen': lump});
      }
      latest['adjustments'] = [
        for (var i = 1; i <= 3; i++)
          if ((source['billing_allowance_${i}_name']?.toString().trim() ?? '')
              .isNotEmpty)
            {
              'name': source['billing_allowance_${i}_name'],
              'amount_yen': source['billing_allowance_${i}_amount_yen'] ?? 0,
              'direction': 'addition',
            },
      ];
    }
    final now = DateTime.now();
    String date(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final fields = <String, TextEditingController>{
      for (final key in [
        'unit_price_yen',
        'area',
        'base_amount_yen',
        'tax_amount_yen',
        'tax_rate',
        'taxable_amount_yen',
        'period_start',
        'period_end',
      ])
        key: TextEditingController(
          text:
              latest[key]?.toString() ??
              (key == 'period_start'
                  ? date(DateTime(now.year, now.month))
                  : key == 'period_end'
                  ? date(DateTime(now.year, now.month + 1, 0))
                  : '0'),
        ),
    };
    final extraCount =
        latest['adjustments'] is List &&
            (latest['adjustments'] as List).length > 3
        ? (latest['adjustments'] as List).length
        : 3;
    final extras = [
      for (var i = 0; i < extraCount; i++)
        <String, TextEditingController>{
          'name': TextEditingController(),
          'amount_yen': TextEditingController(text: '0'),
        },
    ];
    final directions = List<String>.filled(
      extraCount,
      'addition',
      growable: true,
    );
    final allExtraControllers = [...extras];
    final taxReason = TextEditingController(
      text: latest['tax_override_reason']?.toString() ?? '',
    );
    var manualTax = taxReason.text.trim().isNotEmpty;
    if (latest['adjustments'] is List) {
      final saved = latest['adjustments'] as List;
      for (var i = 0; i < saved.length && i < extraCount; i++) {
        final item = saved[i] as Map;
        extras[i]['name']!.text = item['name']?.toString() ?? '';
        extras[i]['amount_yen']!.text = item['amount_yen']?.toString() ?? '0';
        directions[i] = item['direction']?.toString() ?? 'addition';
      }
    }
    var mode = latest['mode']?.toString() ?? 'square_meter';
    var rounding = latest['rounding_rule']?.toString() ?? 'floor';
    var included = latest['tax_included'] == true;
    void recalculate() {
      num rounded(num value) => rounding == 'ceil'
          ? value.ceil()
          : rounding == 'nearest'
          ? value.round()
          : value.floor();
      final price = num.tryParse(fields['unit_price_yen']!.text);
      final area = num.tryParse(fields['area']!.text);
      if (mode == 'square_meter' &&
          price != null &&
          area != null &&
          price.isFinite &&
          area.isFinite &&
          (price * area).isFinite) {
        fields['base_amount_yen']!.text = rounded(price * area).toString();
      }
      final taxable = num.tryParse(fields['taxable_amount_yen']!.text);
      final rate = num.tryParse(fields['tax_rate']!.text);
      if (!manualTax &&
          taxable != null &&
          rate != null &&
          taxable.isFinite &&
          rate.isFinite &&
          (taxable * rate / 100).isFinite) {
        fields['tax_amount_yen']!.text = rounded(
          taxable * rate / 100,
        ).toString();
      }
    }

    recalculate();
    final result = await showTaskPage<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => TaskPage(
          title: Text(SkoLanguageController.tr("現場別の金額提案")),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    SkoLanguageController.tr(
                      "相手の登録額は変更しません。双方が同じ最新版を確認すると合意済みになります。残業等の割増は計算しません。消費税は課税対象・税率・端数処理から計算します。手動変更には理由を入力し、相手にもその内容を確認してもらいます。",
                    ),
                  ),
                  DropdownButton<String>(
                    value: mode,
                    items: [
                      DropdownMenuItem(
                        value: 'square_meter',
                        child: Text(SkoLanguageController.tr("平米計算")),
                      ),
                      DropdownMenuItem(
                        value: 'lump_sum',
                        child: Text(SkoLanguageController.tr("請け負い")),
                      ),
                    ],
                    onChanged: (v) => update(() {
                      mode = v!;
                      recalculate();
                    }),
                  ),
                  for (final entry in fields.entries)
                    if (mode == 'square_meter' ||
                        !['unit_price_yen', 'area'].contains(entry.key))
                      TextField(
                        controller: entry.value,
                        readOnly:
                            (mode == 'square_meter' &&
                                entry.key == 'base_amount_yen') ||
                            (entry.key == 'tax_amount_yen' && !manualTax),
                        onChanged: (_) => update(recalculate),
                        decoration: InputDecoration(
                          labelText: {
                            'unit_price_yen': SkoLanguageController.tr(
                              "平米単価（円）",
                            ),
                            'area': SkoLanguageController.tr("平米数"),
                            'base_amount_yen': SkoLanguageController.tr(
                              "基本総額（円）",
                            ),
                            'tax_amount_yen': SkoLanguageController.tr(
                              "消費税額（円）",
                            ),
                            'tax_rate': SkoLanguageController.tr("税率（%）"),
                            'taxable_amount_yen': SkoLanguageController.tr(
                              "課税対象額（円）",
                            ),
                            'period_start': SkoLanguageController.tr(
                              "対象期間 開始（YYYY-MM-DD）",
                            ),
                            'period_end': SkoLanguageController.tr(
                              "対象期間 終了（YYYY-MM-DD）",
                            ),
                          }[entry.key],
                        ),
                      ),
                  DropdownButton<String>(
                    value: rounding,
                    items: [
                      DropdownMenuItem(
                        value: 'floor',
                        child: Text(SkoLanguageController.tr("端数切り捨て")),
                      ),
                      DropdownMenuItem(
                        value: 'nearest',
                        child: Text(SkoLanguageController.tr("四捨五入")),
                      ),
                      DropdownMenuItem(
                        value: 'ceil',
                        child: Text(SkoLanguageController.tr("端数切り上げ")),
                      ),
                    ],
                    onChanged: (v) => update(() {
                      rounding = v!;
                      recalculate();
                    }),
                  ),
                  CheckboxListTile(
                    value: manualTax,
                    title: Text(SkoLanguageController.tr("消費税額を手動変更する")),
                    onChanged: (v) => update(() {
                      manualTax = v!;
                      recalculate();
                    }),
                  ),
                  if (manualTax)
                    TextField(
                      controller: taxReason,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("消費税額を変更する理由（必須）"),
                      ),
                    ),
                  CheckboxListTile(
                    value: included,
                    title: Text(
                      SkoLanguageController.tr("基本額・追加額は税込（消費税を加算しない）"),
                    ),
                    onChanged: (v) => update(() => included = v!),
                  ),
                  for (var i = 0; i < extras.length; i++) ...[
                    TextField(
                      controller: extras[i]['name'],
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.trParams(
                          "追加項目{value0} 名称（福利厚生費等）",
                          {"value0": i + 1},
                        ),
                      ),
                    ),
                    TextField(
                      controller: extras[i]['amount_yen'],
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("金額（円）"),
                      ),
                    ),
                    DropdownButton<String>(
                      value: directions[i],
                      items: [
                        DropdownMenuItem(
                          value: 'addition',
                          child: Text(SkoLanguageController.tr("加算")),
                        ),
                        DropdownMenuItem(
                          value: 'deduction',
                          child: Text(SkoLanguageController.tr("控除")),
                        ),
                      ],
                      onChanged: (v) => update(() => directions[i] = v!),
                    ),
                    TextButton.icon(
                      onPressed: () => update(() {
                        extras.removeAt(i);
                        directions.removeAt(i);
                      }),
                      icon: const Icon(Icons.remove_circle_outline),
                      label: Text(
                        SkoLanguageController.trParams("追加項目{value0}を削除", {
                          "value0": i + 1,
                        }),
                      ),
                    ),
                  ],
                  OutlinedButton.icon(
                    onPressed: () => update(() {
                      final item = <String, TextEditingController>{
                        'name': TextEditingController(),
                        'amount_yen': TextEditingController(text: '0'),
                      };
                      extras.add(item);
                      allExtraControllers.add(item);
                      directions.add('addition');
                    }),
                    icon: const Icon(Icons.add),
                    label: Text(SkoLanguageController.tr("追加項目を増やす")),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(SkoLanguageController.tr("取消")),
            ),
            FilledButton(
              onPressed: () {
                if (manualTax && taxReason.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        SkoLanguageController.tr("消費税額を変更する理由を入力してください。"),
                      ),
                    ),
                  );
                  return;
                }
                for (final extra in extras) {
                  final amount = num.tryParse(extra['amount_yen']!.text);
                  if (extra['name']!.text.trim().isEmpty &&
                      (amount == null || amount != 0)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          SkoLanguageController.tr("金額を入力した追加項目には名称も入力してください。"),
                        ),
                      ),
                    );
                    return;
                  }
                }
                final adjustments = [
                  for (var i = 0; i < extras.length; i++)
                    if (extras[i]['name']!.text.trim().isNotEmpty)
                      {
                        'name': extras[i]['name']!.text.trim(),
                        'amount_yen': num.tryParse(
                          extras[i]['amount_yen']!.text,
                        ),
                        'direction': directions[i],
                      },
                ];
                final base = num.tryParse(fields['base_amount_yen']!.text);
                final tax = num.tryParse(fields['tax_amount_yen']!.text);
                if (base == null ||
                    !base.isFinite ||
                    tax == null ||
                    !tax.isFinite ||
                    adjustments.any(
                      (a) =>
                          a['amount_yen'] == null ||
                          !(a['amount_yen'] as num).isFinite,
                    )) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        SkoLanguageController.tr("金額は数値で入力してください。"),
                      ),
                    ),
                  );
                  return;
                }
                final total =
                    base +
                    adjustments.fold<num>(
                      0,
                      (s, a) =>
                          s +
                          (a['amount_yen'] as num) *
                              (a['direction'] == 'deduction' ? -1 : 1),
                    ) +
                    (included ? 0 : tax);
                if (!total.isFinite || total < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        SkoLanguageController.tr(
                          "最終額は0円以上の有限の金額にしてください。加算・控除と消費税額を確認してください。",
                        ),
                      ),
                    ),
                  );
                  return;
                }
                Navigator.pop(context, <String, dynamic>{
                  'mode': mode,
                  'rounding_rule': rounding,
                  'tax_included': included,
                  if (manualTax) 'tax_override_reason': taxReason.text.trim(),
                  for (final e in fields.entries)
                    e.key: e.key.startsWith('period_')
                        ? e.value.text
                        : num.tryParse(e.value.text),
                  'adjustments': adjustments,
                  'final_amount_yen': total,
                });
              },
              child: Text(SkoLanguageController.tr("提案を保存")),
            ),
          ],
        ),
      ),
    );
    for (final field in fields.values) {
      field.dispose();
    }
    for (final extra in allExtraControllers) {
      for (final field in extra.values) {
        field.dispose();
      }
    }
    taxReason.dispose();
    if (result == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await _client.rpc(
        'propose_site_payment_terms',
        params: {
          'p_item': _item,
          'p_company': _company,
          'p_expected_revision': _proposals.isEmpty
              ? 0
              : _proposals.first['revision'],
          'p_terms': result,
        },
      );
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _preview(Map<String, dynamic> proposal) async {
    setState(() => _busy = true);
    try {
      await _openPreview(proposal);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openPreview(Map<String, dynamic> proposal) async {
    final rawSnapshot = await _client.rpc(
      'saved_site_payment_document',
      params: {'p_proposal': proposal['id'], 'p_company': _company},
    );
    final snapshot = Map<String, dynamic>.from(rawSnapshot as Map);
    final record = SitePaymentAgreementDocument.fromSnapshot(snapshot);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaymentCertificatePreviewPage(record: record),
      ),
    );
  }

  Widget _comparison() {
    final comparison = SitePaymentTermsComparison.fromWorkspace(_workspace!);
    Widget companyValue(
      String name,
      Map<String, dynamic>? proposal,
      String field,
    ) => Expanded(child: Text('$name：${comparison.display(proposal, field)}'));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              SkoLanguageController.tr("双方の共有提案の照合"),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              SkoLanguageController.trParams(
                "親会社 第{value0}版／下請け会社 第{value1}版",
                {
                  "value0":
                      comparison.parent?['revision'] ??
                      SkoLanguageController.tr("未共有"),
                  "value1":
                      comparison.child?['revision'] ??
                      SkoLanguageController.tr("未共有"),
                },
              ),
            ),
            Text(
              SkoLanguageController.tr(
                "各社が実際に共有した最新提案を比較します。未共有の元登録額は取得していません。提案の一致だけでは合意になりません。双方が同じ最新版を確認してください。",
              ),
            ),
            if (!comparison.bothShared)
              Text(SkoLanguageController.tr("双方の提案が揃うまで差異は判定しません。")),
            for (final field in SitePaymentTermsComparison.fields.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${field.value}${comparison.differs(field.key)
                          ? SkoLanguageController.tr("：不一致")
                          : comparison.bothShared
                          ? SkoLanguageController.tr("：一致")
                          : ''}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: comparison.differs(field.key)
                            ? Theme.of(context).colorScheme.error
                            : null,
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        companyValue('親会社・支払提案', comparison.parent, field.key),
                        const SizedBox(width: 12),
                        companyValue('下請け会社・請求提案', comparison.child, field.key),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr("現場別の支払金額調整")),
        actions: [
          IconButton(
            onPressed: () => showTaskPage<void>(
              context: context,
              builder: (c) => TaskPage(
                title: Text(SkoLanguageController.tr("金額調整の使い方")),
                content: Text(
                  SkoLanguageController.tr(
                    "承認済みの親会社・下請け会社の共有現場が対象です。「契約候補を確認」では、保存済みの押印記録をもとに現在の合意・変更候補・適用開始待ちを分けて確認できます。契約確認画面を見るだけでは送信・押印・承認しません。従来の「この内訳を確認」は双方押印の契約承認とは区別します。押印方式へ移行した現場では「押印承認内容を確認」へ切り替えます。承認方式を確認できない時は操作を停止し、再読み込みしてください。金額提案は履歴に保存し、双方が最新版を確認します。照合には各社が共有した最新提案を使い、未共有の元登録額は推測しません。内訳・追加項目・福利厚生費・税条件・最終額の不一致を表示します。相手の内容は上書きせず、新しい提案で調整してください。平米・請負では残業などを計算しません。追加項目は必要な数だけ増やし、名称・金額・加算／控除を登録できます。消費税は課税対象・税率・端数処理から計算し、手動変更するときは理由を添えて双方で確認します。会社固有の率や条件は自動設定しません。合意済みの最新版のみ同じPDFをプレビュー・印刷・共有できます。",
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: Text(SkoLanguageController.tr("戻る")),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) Text(SkoLanguageController.tr(_error!)),
                if (_targets.isEmpty)
                  Text(
                    SkoLanguageController.tr(
                      "利用可能な共有現場はありません。双方の会社で機能が有効な承認済み現場が対象です。",
                    ),
                  ),
                for (final target in _targets)
                  ListTile(
                    title: Text(
                      '${target['site_name']}／${target['counterparty_name']}',
                    ),
                    onTap: () {
                      _item = target['shared_item_id'].toString();
                      _load();
                    },
                  ),
                if (_workspace != null) ...[
                  _contractReview(),
                  _comparison(),
                  FilledButton(
                    onPressed: _edit,
                    child: Text(SkoLanguageController.tr("新しい金額を提案")),
                  ),
                  for (var i = 0; i < _proposals.length; i++)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              SkoLanguageController.trParams(
                                "第{value0}版　{value1}円",
                                {
                                  "value0": _proposals[i]['revision'],
                                  "value1":
                                      (_proposals[i]['terms']
                                          as Map)['final_amount_yen'],
                                },
                              ),
                            ),
                            Text(
                              SkoLanguageController.trParams(
                                "基本額 {value0}円／確認 {value1}/2社",
                                {
                                  "value0":
                                      (_proposals[i]['terms']
                                          as Map)['base_amount_yen'],
                                  "value1":
                                      (_proposals[i]['confirmations'] as List)
                                          .length,
                                },
                              ),
                            ),
                            Text(
                              SkoLanguageController.trParams(
                                "対象期間 {value0}～{value1}",
                                {
                                  "value0":
                                      (_proposals[i]['terms']
                                          as Map)['period_start'],
                                  "value1":
                                      (_proposals[i]['terms']
                                          as Map)['period_end'],
                                },
                              ),
                            ),
                            Text(
                              SkoLanguageController.trParams(
                                "方式 {value0}／平米単価 {value1}／平米数 {value2}",
                                {
                                  "value0":
                                      (_proposals[i]['terms'] as Map)['mode'],
                                  "value1":
                                      (_proposals[i]['terms']
                                          as Map)['unit_price_yen'],
                                  "value2":
                                      (_proposals[i]['terms'] as Map)['area'],
                                },
                              ),
                            ),
                            Text(
                              SkoLanguageController.trParams(
                                "税込 {value0}／消費税 {value1}円／税率 {value2}%／課税対象 {value3}円／端数 {value4}",
                                {
                                  "value0":
                                      (_proposals[i]['terms']
                                          as Map)['tax_included'],
                                  "value1":
                                      (_proposals[i]['terms']
                                          as Map)['tax_amount_yen'],
                                  "value2":
                                      (_proposals[i]['terms']
                                          as Map)['tax_rate'],
                                  "value3":
                                      (_proposals[i]['terms']
                                          as Map)['taxable_amount_yen'],
                                  "value4":
                                      (_proposals[i]['terms']
                                          as Map)['rounding_rule'],
                                },
                              ),
                            ),
                            if (((_proposals[i]['terms']
                                            as Map)['tax_override_reason']
                                        ?.toString()
                                        .trim() ??
                                    '')
                                .isNotEmpty)
                              Text(
                                SkoLanguageController.trParams(
                                  "消費税額の手動変更理由：{value0}",
                                  {
                                    "value0":
                                        (_proposals[i]['terms']
                                            as Map)['tax_override_reason'],
                                  },
                                ),
                              ),
                            for (final extra
                                in (_proposals[i]['terms']
                                        as Map)['adjustments']
                                    as List)
                              Text(
                                SkoLanguageController.trParams(
                                  "{value0}：{value1} {value2}円",
                                  {
                                    "value0": (extra as Map)['name'],
                                    "value1": extra['direction'] == 'deduction'
                                        ? SkoLanguageController.tr("控除")
                                        : SkoLanguageController.tr("加算"),
                                    "value2": extra['amount_yen'],
                                  },
                                ),
                              ),
                            if (i == 0 &&
                                _confirmationMode ==
                                    SiteContractConfirmationMode.legacy)
                              OutlinedButton(
                                onPressed: () => _confirm(_proposals[i]),
                                child: Text(
                                  SkoLanguageController.tr("この内訳を確認"),
                                ),
                              ),
                            if (i == 0 &&
                                _confirmationMode ==
                                    SiteContractConfirmationMode.sealed)
                              OutlinedButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        SiteContractActionReviewPage(
                                          action: SiteContractAction.approve,
                                          sharedItemId: _item!,
                                          companyId: _company!,
                                        ),
                                  ),
                                ),
                                child: Text(
                                  SkoLanguageController.tr("押印承認内容を確認"),
                                ),
                              ),
                            if (i == 0 &&
                                _confirmationMode ==
                                    SiteContractConfirmationMode.unknown)
                              Text(
                                SkoLanguageController.tr(
                                  "承認方式を確認できません。再読み込みしてから確認してください。",
                                ),
                              ),
                            if (i == 0 &&
                                (_proposals[i]['confirmations'] as List)
                                        .length ==
                                    2)
                              OutlinedButton(
                                onPressed: () => _preview(_proposals[i]),
                                child: Text(
                                  SkoLanguageController.tr("合意額の支払証明書"),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

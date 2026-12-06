import '../../branding/company_logo_pdf113.dart';
import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import '../payroll/resident_tax_annual_entry_card.dart';
import '../payroll/payroll_official_remuneration_table.dart';
import '../payroll/resident_tax_annual_page.dart';
import '../payroll/resident_tax_reminder_panel.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/supabase_backend.dart';
import 'package:url_launcher/url_launcher.dart';

import 'company_payroll_rates_repository.dart';
import 'company_payroll_rate_pending_store.dart';
import 'company_income_tax_page.dart';
import 'payroll_rate_month_picker.dart';
import 'initial_official_company_rates.dart';

const payrollRateConfirmation = '表示された料率・適用年月・情報元をご自身で確認したうえで適用してください';
const payrollScopeInsurers = <String, String>{
  'unconfigured': '未設定',
  'kyokai': '協会けんぽ',
  'union': '健康保険組合',
  'other': 'その他',
};
const payrollScopeBusinesses = <String, String>{
  'general': '一般の事業',
  'agriculture_forestry_fisheries_sake': '農林水産・清酒製造の事業',
  'construction': '建設の事業',
};

const payrollRateKinds = <String, String>{
  'health_insurance': '健康保険料率',
  'nursing_insurance': '介護保険料率',
  'pension_insurance': '厚生年金保険料率',
  'employment_insurance': '雇用保険料率',
  'child_support': '子ども・子育て支援金率',
};

// User-requested starting inputs, not verified official candidates or saved rates.
// Unspecified child-support shares remain blank until explicitly confirmed.
const payrollManualStartingRates = <String, Map<String, String>>{
  'health_insurance': {'total': '9.9', 'employee': '4.95', 'employer': '4.95'},
  'nursing_insurance': {
    'total': '1.62',
    'employee': '0.81',
    'employer': '0.81',
  },
  'pension_insurance': {
    'total': '18.3',
    'employee': '9.15',
    'employer': '9.15',
  },
  'employment_insurance': {
    'total': '1.65',
    'employee': '0.6',
    'employer': '1.05',
  },
  'child_support': {'total': '0.23'},
};

class CompanyPayrollRatesPage extends StatefulWidget {
  const CompanyPayrollRatesPage({
    super.key,
    required this.companyId,
    this.repository,
    this.pendingStore,
  });
  final String companyId;
  final CompanyPayrollRatesRepository? repository;
  final PayrollRatePendingStore? pendingStore;
  @override
  State<CompanyPayrollRatesPage> createState() =>
      _CompanyPayrollRatesPageState();
}

class _CompanyPayrollRatesPageState extends State<CompanyPayrollRatesPage> {
  late CompanyPayrollRatesRepository _repository;
  late PayrollRatePendingStore _pendingStore;
  CompanyPayrollRatesData? _data;
  String? _error;
  bool _busy = false;
  bool _loading = false;
  PayrollRatePendingWrite? _pendingWrite;
  bool _unavailable = false;
  String? _recoveryNotice;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SupabaseCompanyPayrollRatesRepository();
    _pendingStore = widget.pendingStore ?? FilePayrollRatePendingStore();
    _load();
  }

  @override
  void didUpdateWidget(covariant CompanyPayrollRatesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId ||
        oldWidget.repository != widget.repository ||
        oldWidget.pendingStore != widget.pendingStore) {
      _repository =
          widget.repository ?? SupabaseCompanyPayrollRatesRepository();
      _pendingStore = widget.pendingStore ?? FilePayrollRatePendingStore();
      _data = null;
      _pendingWrite = null;
      _recoveryNotice = null;
      _load();
    }
  }

  Future<void> _fetchOfficial() async {
    if (_writeBlocked ||
        !_canEdit ||
        _repository is! OfficialCompanyPayrollRateFetcher) {
      return;
    }
    final generation = _generation;
    final companyId = widget.companyId;
    final repository = _repository as OfficialCompanyPayrollRateFetcher;
    final actor = repository.officialFetchActor;
    setState(() => _busy = true);
    try {
      final months = await showTaskPage<Map<String, String>>(
        context: context,
        builder: (_) => const _OfficialRateMonthsDialog(),
      );
      if (!mounted || generation != _generation || months == null) return;
      if (actor.isEmpty || actor != repository.officialFetchActor) {
        setState(() => _data = null);
        throw StateError('Account changed');
      }
      final warnings = await repository.fetchOfficial(companyId, months);
      if (!mounted || generation != _generation) return;
      if (actor != repository.officialFetchActor) {
        setState(() => _data = null);
        throw StateError('Account changed');
      }
      await _load();
      if (!mounted || generation + 1 != _generation) return;
      if (_data != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              warnings.isEmpty
                  ? (_data!.candidates.any(
                          (candidate) =>
                              PayrollOfficialRemunerationTable.fromRate(
                                candidate.value,
                              ) !=
                              null,
                        )
                        ? SkoLanguageController.tr(
                            "公式料率と標準報酬月額の上限・下限を取得しました。現在値と比較して、項目ごとに適用してください。",
                          )
                        : SkoLanguageController.tr(
                            "公式料率を取得しました。現在値と比較して、項目ごとに適用してください。",
                          ))
                  : warnings.join('\n'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = '公式料率を取得できませんでした。現在の設定は変更していません。会社条件・適用月・接続を確認してください。',
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _loading = true;
      _error = null;
      _unavailable = false;
    });
    try {
      final storedPending = await _pendingStore.read(widget.companyId);
      if (!mounted || generation != _generation) return;
      _pendingWrite = storedPending;
      final data = await _repository.read(widget.companyId);
      if (!mounted || generation != _generation) return;
      final pending = _pendingWrite;
      if (pending != null &&
          pending.companyId == widget.companyId &&
          pending.matches(data)) {
        await _pendingStore.clear(pending);
        if (!mounted || generation != _generation) return;
        _pendingWrite = null;
        _recoveryNotice = '保存済みの設定を確認しました';
      }
      setState(() => _data = data);
    } on PayrollRatesUnavailable {
      if (!mounted || generation != _generation) return;
      setState(() {
        _data = null;
        _unavailable = true;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _data = null;
        _error = '料率設定を取得できませんでした。接続・利用権限・設定機能の導入状況を確認してください。';
      });
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _loading = false;
        });
      }
    }
  }

  Future<bool> _prepareWrite(
    PayrollRatePendingWrite pending,
    int generation,
  ) async {
    await _pendingStore.write(pending);
    if (!mounted || generation != _generation) return false;
    _pendingWrite = pending;
    _recoveryNotice = null;
    return true;
  }

  Future<void> _completeWrite(int generation) async {
    final store = _pendingStore;
    final pending = _pendingWrite;
    if (pending == null) throw StateError('確認対象の保存結果がありません');
    await store.clear(pending);
    if (!mounted || generation != _generation) return;
    _pendingWrite = null;
  }

  Future<void> _recoverRejected(int generation) async {
    if (!mounted || generation != _generation) return;
    try {
      await _completeWrite(generation);
      if (!mounted || generation != _generation) return;
      _data = null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.tr("保存は拒否されました。最新設定を読み込み、入力内容を確認してください。"),
          ),
        ),
      );
      await _load();
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("保存結果の確認情報を更新できません。再読み込みして確認してください。"),
            ),
          ),
        );
      }
    }
  }

  Future<bool> _confirm(String title, Map<String, dynamic> value) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(SkoLanguageController.tr(title)),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _valueDetails(value),
                const SizedBox(height: 16),
                Text(SkoLanguageController.tr(payrollRateConfirmation)),
                const SizedBox(height: 8),
                Text(SkoLanguageController.tr("この操作では給与の計算・確定は行いません。")),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(SkoLanguageController.tr("キャンセル")),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(SkoLanguageController.tr("確認して適用")),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _apply(
    CompanyPayrollRateCandidate candidate,
    CompanyPayrollRateItem? item,
  ) async {
    if (_writeBlocked || !_canEdit || !_scopeMatches(candidate)) {
      return;
    }
    final generation = _generation;
    setState(() => _busy = true);
    try {
      final confirmed = await _confirm('確認値を適用', candidate.value);
      if (!mounted || generation != _generation || !confirmed) return;
      if (!await _prepareWrite(
        PayrollRatePendingWrite(
          companyId: widget.companyId,
          itemId: candidate.itemId,
          expectedVersion: item?.version ?? 0,
          value: candidate.value,
          origin: 'official_candidate',
        ),
        generation,
      )) {
        return;
      }
      await _repository.applyCandidate(
        companyId: widget.companyId,
        itemId: candidate.itemId,
        candidateId: candidate.id,
        expectedVersion: item?.version ?? 0,
        expectedValue: candidate.value,
      );
      if (!mounted || generation != _generation) return;
      await _completeWrite(generation);
      if (!mounted || generation != _generation) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("選択した項目を適用しました"))),
      );
      await _load();
    } on PayrollRateWriteRejected {
      await _recoverRejected(generation);
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("適用結果を確認できません。再読み込みして設定を確認してください。"),
            ),
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _edit(String kind, CompanyPayrollRateItem? item) async {
    if (_writeBlocked || !_canEdit) {
      return;
    }
    final generation = _generation;
    setState(() => _busy = true);
    try {
      final value = await showTaskPage<Map<String, dynamic>>(
        context: context,
        builder: (_) => _PayrollRateEditor(
          kind: kind,
          initialValue: item?.value,
          companyScope: _data?.companyScope,
        ),
      );
      if (!mounted || generation != _generation || value == null) return;
      if (!await _confirm('手動設定を保存', value)) return;
      if (!mounted || generation != _generation) return;
      final itemId = item?.id ?? (kind == 'custom' ? _newCustomId() : kind);
      if (!await _prepareWrite(
        PayrollRatePendingWrite(
          companyId: widget.companyId,
          itemId: itemId,
          expectedVersion: item?.version ?? 0,
          value: value,
          origin: 'manual',
        ),
        generation,
      )) {
        return;
      }
      await _repository.saveManual(
        companyId: widget.companyId,
        itemId: itemId,
        expectedVersion: item?.version ?? 0,
        value: value,
      );
      if (!mounted || generation != _generation) return;
      await _completeWrite(generation);
      if (!mounted || generation != _generation) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("手動設定を保存しました"))),
      );
      await _load();
    } on PayrollRateWriteRejected {
      await _recoverRejected(generation);
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("保存結果を確認できません。再読み込みして設定を確認してください。"),
            ),
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _saveStartingRates() async {
    if (_writeBlocked || !_canEdit || _data?.companyScope == null) return;
    final missing = payrollRateKinds.keys
        .where((kind) => _findKind(kind) == null)
        .toList();
    if (missing.isEmpty) return;
    final generation = _generation;
    final companyId = widget.companyId;
    final repository = _repository;
    final scope = _data!.companyScope!;
    setState(() => _busy = true);
    try {
      final months = await showTaskPage<Map<String, String>>(
        context: context,
        builder: (_) => _OfficialRateMonthsDialog(
          title: '未設定の初期値を保存',
          submitLabel: '確認して保存',
          introduction: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                SkoLanguageController.tr(
                  "表示した未設定項目だけを順に保存します。保存済みの料率は保持します。初期値は利用者指定で、最新の公式料率として扱いません。",
                ),
              ),
              const SizedBox(height: 8),
              _scopeDetails(scope.value),
              for (final kind in missing)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    SkoLanguageController.trParams(
                      "{value0}：全体 {value1}% / 従業員 {value2}% / 会社 {value3}%",
                      {
                        "value0": SkoLanguageController.tr(
                          payrollRateKinds[kind] ?? kind,
                        ),
                        "value1": payrollManualStartingRates[kind]!['total'],
                        "value2": kind == 'child_support'
                            ? '0.115'
                            : payrollManualStartingRates[kind]!['employee'],
                        "value3": kind == 'child_support'
                            ? '0.115'
                            : payrollManualStartingRates[kind]!['employer'],
                      },
                    ),
                  ),
                ),
              Text(
                SkoLanguageController.tr(
                  "情報元：利用者指定の初期値。会社条件・負担内訳・年月を確認して保存してください。給与の計算・確定は行いません。",
                ),
              ),
            ],
          ),
        ),
      );
      if (!mounted || generation != _generation || months == null) return;
      for (final kind in missing) {
        final rates = payrollManualStartingRates[kind]!;
        final value = <String, dynamic>{
          'kind': kind,
          'label': payrollRateKinds[kind],
          'total': parsePayrollRatePercent(rates['total']!),
          'employee': parsePayrollRatePercent(
            kind == 'child_support' ? '0.115' : rates['employee']!,
          ),
          'employer': parsePayrollRatePercent(
            kind == 'child_support' ? '0.115' : rates['employer']!,
          ),
          ...months,
          'source': {
            'publisher': '利用者指定の初期値',
            'url': 'https://github.com/robin4250/sk-works/issues/273',
            'document_hash': 'admin-manual-entry',
            'applicability': {
              for (final key in [
                'insurer',
                'prefecture',
                'employment_business',
              ])
                if (scope.value[key] != null) key: scope.value[key],
              'company_scope_version': scope.version.toString(),
              'admin_confirmed_conditions': '本人確認済み',
            },
          },
        };
        if (!await _prepareWrite(
          PayrollRatePendingWrite(
            companyId: companyId,
            itemId: kind,
            expectedVersion: 0,
            value: value,
            origin: 'manual',
          ),
          generation,
        )) {
          return;
        }
        await repository.saveManual(
          companyId: companyId,
          itemId: kind,
          expectedVersion: 0,
          value: value,
        );
        if (!mounted || generation != _generation) return;
        await _completeWrite(generation);
        if (!mounted || generation != _generation) return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("未設定の初期値を保存しました"))),
      );
      await _load();
    } on PayrollRateWriteRejected {
      await _recoverRejected(generation);
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr(
                "初期値の保存を中断しました。保存済み項目は保持されています。再読み込みして保存結果を確認してください。",
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  bool get _canEdit => _data?.canEdit == true;
  bool get _writeBlocked => _busy || _pendingWrite != null;

  bool _scopeMatches(CompanyPayrollRateCandidate candidate) =>
      _data?.companyScope != null &&
      candidate.scopeVersion == _data!.companyScope!.version;

  static Widget _scopeDetails(Map<String, dynamic>? value) {
    if (value == null) return Text(SkoLanguageController.tr("会社条件は未登録です"));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          SkoLanguageController.trParams("保険者 {value0}", {
            "value0": SkoLanguageController.tr(
              payrollScopeInsurers[value['insurer']] ?? '未設定',
            ),
          }),
        ),
        Text(
          SkoLanguageController.trParams("都道府県 {value0}", {
            "value0": value['prefecture'] ?? SkoLanguageController.tr("未設定"),
          }),
        ),
        Text(
          SkoLanguageController.trParams("雇用保険の事業区分 {value0}", {
            "value0": SkoLanguageController.tr(
              payrollScopeBusinesses[value['employment_business']] ?? '未設定',
            ),
          }),
        ),
      ],
    );
  }

  Future<void> _editScope() async {
    if (_writeBlocked || !_canEdit) {
      return;
    }
    final generation = _generation;
    final previous = _data?.companyScope;
    setState(() => _busy = true);
    try {
      final value = await showTaskPage<Map<String, dynamic>>(
        context: context,
        builder: (_) => _PayrollScopeEditor(initialValue: previous?.value),
      );
      if (!mounted || generation != _generation || value == null) return;
      final confirmed =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(SkoLanguageController.tr("会社の適用条件を保存")),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _scopeDetails(value),
                  const SizedBox(height: 12),
                  Text(
                    SkoLanguageController.tr(
                      "会社の保険者・都道府県・事業区分を確認して保存してください。既存料率は変更されません。登録済み確認値は会社条件が変わると再確認が必要になります。",
                    ),
                  ),
                ],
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
      if (!mounted || generation != _generation || !confirmed) return;
      if (!await _prepareWrite(
        PayrollRatePendingWrite(
          companyId: widget.companyId,
          expectedVersion: previous?.version ?? 0,
          value: value,
        ),
        generation,
      )) {
        return;
      }
      await _repository.saveScope(
        companyId: widget.companyId,
        expectedVersion: previous?.version ?? 0,
        value: value,
      );
      if (!mounted || generation != _generation) return;
      await _completeWrite(generation);
      if (!mounted || generation != _generation) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("会社の適用条件を保存しました"))),
      );
      await _load();
    } on PayrollRateWriteRejected {
      await _recoverRejected(generation);
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("会社条件の保存結果を確認できません。再読み込みしてください。"),
            ),
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Widget _scopeCard() {
    final scope = _data!.companyScope;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    SkoLanguageController.tr("会社の適用条件"),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_canEdit)
                  TextButton(
                    onPressed: _writeBlocked ? null : _editScope,
                    child: Text(SkoLanguageController.tr("会社の適用条件を編集")),
                  ),
              ],
            ),
            if (scope == null)
              Text(SkoLanguageController.tr("会社条件は未登録です"))
            else ...[
              Text(
                '${SkoLanguageController.tr(payrollScopeInsurers[scope.value['insurer']] ?? '未設定')} · ${scope.value['prefecture'] ?? SkoLanguageController.tr("都道府県未設定")} · ${SkoLanguageController.tr(payrollScopeBusinesses[scope.value['employment_business']] ?? '事業区分未設定')}',
              ),
              ExpansionTile(
                title: Text(SkoLanguageController.tr("条件の詳細")),
                tilePadding: EdgeInsets.zero,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _scopeDetails(scope.value),
                        if (scope.updatedBy != null)
                          Text(
                            SkoLanguageController.trParams("変更者 {value0}", {
                              "value0": scope.updatedBy,
                            }),
                          ),
                        Text(
                          SkoLanguageController.trParams("変更日時 {value0}", {
                            "value0": scope.updatedAt,
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _newCustomId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  static Widget _valueDetails(Map<String, dynamic> value) {
    final source = payrollRateObject(value['source']);
    final applicability = source['applicability'];
    final table = PayrollOfficialRemunerationTable.fromRate(value);
    String yen(int amount) =>
        '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}円';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          payrollRateKinds.values.contains(value['label'])
              ? SkoLanguageController.tr(value['label'] as String)
              : value['label'] as String,
        ),
        Text(
          SkoLanguageController.trParams("全体 {value0}%", {
            "value0": formatPayrollRatePercent(value['total'] as int),
          }),
        ),
        Text(
          SkoLanguageController.trParams("従業員負担 {value0}%", {
            "value0": formatPayrollRatePercent(value['employee'] as int),
          }),
        ),
        Text(
          SkoLanguageController.trParams("会社負担 {value0}%", {
            "value0": formatPayrollRatePercent(value['employer'] as int),
          }),
        ),
        Text(
          SkoLanguageController.trParams("保険適用年月 {value0}", {
            "value0": SkoLanguageController.tr(
              _month(value['insurance_month']),
            ),
          }),
        ),
        Text(
          SkoLanguageController.trParams("給与対象年月 {value0}", {
            "value0": SkoLanguageController.tr(_month(value['payroll_month'])),
          }),
        ),
        Text(
          SkoLanguageController.trParams("支払年月 {value0}", {
            "value0": SkoLanguageController.tr(_month(value['payment_month'])),
          }),
        ),
        Text(
          SkoLanguageController.trParams("情報元 {value0}", {
            "value0": source['publisher'] ?? SkoLanguageController.tr("未記載"),
          }),
        ),
        SelectableText(
          '${source['url'] ?? SkoLanguageController.tr("未記載")}',
          key: PageStorageKey('payroll-rate-source-url-${source['url']}'),
        ),
        _PayrollRateSourceLink(url: source['url']?.toString() ?? ''),
        if (table != null) ...[
          Text(
            SkoLanguageController.trParams("公式表の標準報酬月額：{value0}〜{value1}", {
              "value0": yen(table.minimumYen),
              "value1": yen(table.maximumYen),
            }),
          ),
          Text(
            SkoLanguageController.trParams("平均月収{value0}未満 → {value1}で計算", {
              "value0": yen(table.minimumIncomeExclusiveYen),
              "value1": yen(table.minimumYen),
            }),
          ),
          Text(
            SkoLanguageController.trParams("平均月収{value0}以上 → {value1}で計算", {
              "value0": yen(table.maximumIncomeInclusiveYen),
              "value1": yen(table.maximumYen),
            }),
          ),
          Text(
            SkoLanguageController.trParams("等級表の適用開始：{value0}", {
              "value0": SkoLanguageController.tr(_month(table.effectiveFrom)),
            }),
          ),
          Text(SkoLanguageController.tr("公式表の全等級とアプリの計算表の一致を確認済み")),
          _PayrollRateSourceLink(url: table.sourceUrl),
          if (table.verificationUrl != null)
            _PayrollRateSourceLink(url: table.verificationUrl!),
        ],
        if (applicability is Map)
          for (final entry in applicability.entries)
            if (!PayrollOfficialRemunerationTable.keys.contains(entry.key))
              Text(_applicabilityText(entry.key.toString(), entry.value)),
      ],
    );
  }

  static String _applicabilityText(String key, dynamic value) {
    const labels = {
      'prefecture': '都道府県',
      'insurer': '保険者',
      'employment_business': '事業区分',
      'business_category': '事業区分',
      'company_scope_version': '会社条件の版',
      'admin_confirmed_conditions': '適用条件の確認',
    };
    final display = key == 'insurer'
        ? payrollScopeInsurers[value] ?? value
        : key == 'employment_business'
        ? payrollScopeBusinesses[value] ?? value
        : value;
    final label = labels.containsKey(key)
        ? SkoLanguageController.tr(labels[key]!)
        : key;
    final knownValue = key == 'insurer'
        ? payrollScopeInsurers[value]
        : key == 'employment_business'
        ? payrollScopeBusinesses[value]
        : null;
    return '$label: ${knownValue == null ? display : SkoLanguageController.tr(knownValue)}';
  }

  static String _month(dynamic value) =>
      value is String && value.length >= 7 ? value.substring(0, 7) : '未確認';

  static String _officialStartMonth(Map<String, dynamic> value) {
    final source = value['source'];
    final conditions = source is Map ? source['applicability'] : null;
    if (conditions is! Map || conditions.containsKey('initial_reference')) {
      return '未確認';
    }
    final month = conditions['effective_insurance_month'];
    return month is String &&
            RegExp(r'^20\d{2}-(0[1-9]|1[0-2])-01$').hasMatch(month)
        ? month.substring(0, 7)
        : '未確認';
  }

  Widget _valueSummary(Map<String, dynamic> value, String detailsId) {
    final source = payrollRateObject(value['source']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          SkoLanguageController.trParams("全体 {value0}%", {
            "value0": formatPayrollRatePercent(value['total'] as int),
          }),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          SkoLanguageController.trParams("従業員負担 {value0}%", {
            "value0": formatPayrollRatePercent(value['employee'] as int),
          }),
        ),
        Text(
          SkoLanguageController.trParams("会社負担 {value0}%", {
            "value0": formatPayrollRatePercent(value['employer'] as int),
          }),
        ),
        const SizedBox(height: 4),
        Text(
          SkoLanguageController.trParams("公式料率の施行年月 {value0}", {
            "value0": SkoLanguageController.tr(_officialStartMonth(value)),
          }),
        ),
        Text(
          SkoLanguageController.trParams("会社での適用年月 {value0}", {
            "value0": SkoLanguageController.tr(
              _month(value['insurance_month']),
            ),
          }),
        ),
        Text(
          SkoLanguageController.trParams("情報元 {value0}", {
            "value0": source['publisher'],
          }),
        ),
        ExpansionTile(
          key: PageStorageKey('rate-details-$detailsId'),
          title: Text(SkoLanguageController.tr("適用月・資料の詳細")),
          tilePadding: EdgeInsets.zero,
          children: [
            Align(alignment: Alignment.centerLeft, child: _valueDetails(value)),
          ],
        ),
      ],
    );
  }

  bool _changed(Map<String, dynamic>? current, Map<String, dynamic> candidate) {
    if (current == null) return true;
    return [
          'total',
          'employee',
          'employer',
          'insurance_month',
          'payroll_month',
          'payment_month',
        ].any((key) => current[key] != candidate[key]) ||
        !_sameValue(current['source'], candidate['source']);
  }

  bool _sameValue(dynamic left, dynamic right) {
    if (left is Map && right is Map) {
      return left.length == right.length &&
          left.keys.every(
            (key) =>
                right.containsKey(key) && _sameValue(left[key], right[key]),
          );
    }
    if (left is List && right is List) {
      if (left.length != right.length) return false;
      for (var index = 0; index < left.length; index++) {
        if (!_sameValue(left[index], right[index])) return false;
      }
      return true;
    }
    return left == right;
  }

  Widget _itemCard(
    String kind,
    String label,
    CompanyPayrollRateItem? item,
    String itemId,
  ) {
    final candidates = _data!.candidates
        .where((candidate) => candidate.itemId == itemId)
        .toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    SkoLanguageController.tr(label),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_canEdit)
                  TextButton(
                    onPressed: _writeBlocked ? null : () => _edit(kind, item),
                    child: Text(SkoLanguageController.tr("編集")),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final current = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      SkoLanguageController.tr("現在設定値"),
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (item == null)
                      Text(SkoLanguageController.tr("未設定"))
                    else ...[
                      _valueSummary(item.value, '$itemId-current'),
                      Text(
                        item.origin == 'manual'
                            ? SkoLanguageController.tr("手動設定・初期参考値")
                            : SkoLanguageController.tr("公式確認値を反映した設定"),
                      ),
                    ],
                  ],
                );
                final checked = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      SkoLanguageController.tr("登録済みの確認値"),
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (candidates.isEmpty)
                      Text(SkoLanguageController.tr("確認値はまだ登録されていません")),
                    for (final candidate in candidates) ...[
                      _valueSummary(candidate.value, candidate.id),
                      Text(
                        SkoLanguageController.trParams("確認日時 {value0}", {
                          "value0": candidate.checkedAt,
                        }),
                      ),
                      if (_changed(item?.value, candidate.value))
                        Text(
                          SkoLanguageController.tr("変更あり"),
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      if (!_scopeMatches(candidate))
                        Text(SkoLanguageController.tr("会社条件が変更されています。再確認が必要")),
                      if (_canEdit)
                        FilledButton(
                          key: ValueKey('apply-${candidate.id}'),
                          onPressed: _writeBlocked || !_scopeMatches(candidate)
                              ? null
                              : () => _apply(candidate, item),
                          child: Text(SkoLanguageController.tr("適用")),
                        ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
                if (constraints.maxWidth < 280) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [current, const Divider(), checked],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: current),
                    const SizedBox(width: 12),
                    Expanded(child: checked),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportRates({required bool printDocument}) async {
    if (_busy || _loading || _data == null) return;
    final actor = SupabaseBackend.isInitialized
        ? SupabaseBackend.client.auth.currentUser?.id
        : null;
    final generation = _generation;
    final companyId = widget.companyId;
    bool current() =>
        mounted &&
        generation == _generation &&
        companyId == widget.companyId &&
        (!SupabaseBackend.isInitialized ||
            (actor != null &&
                actor == SupabaseBackend.client.auth.currentUser?.id));

    setState(() => _busy = true);
    try {
      // Use a fresh, server-authorized read for every export.
      final rates = await _repository.read(companyId);
      final font = await PdfGoogleFonts.notoSansJPRegular();
      if (!current()) return;
      final document = pw.Document();
      document.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(base: font),
          build: (context) => [
            CompanyLogoPdf113.text('会社共通の税率・保険料率', style: const pw.TextStyle(fontSize: 18)),
            pw.SizedBox(height: 12),
            if (rates.items.isEmpty) CompanyLogoPdf113.text('登録済みの料率はありません。'),
            for (final item in rates.items)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 12),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    CompanyLogoPdf113.text(item.value['label'] as String),
                    CompanyLogoPdf113.text(
                      '全体 ${formatPayrollRatePercent(item.value['total'] as int)}% / '
                      '従業員 ${formatPayrollRatePercent(item.value['employee'] as int)}% / '
                      '会社 ${formatPayrollRatePercent(item.value['employer'] as int)}%',
                    ),
                    CompanyLogoPdf113.text('適用年月 ${_month(item.value['insurance_month'])}'),
                    CompanyLogoPdf113.text(
                      '情報元 ${payrollRateObject(item.value['source'])['publisher']}',
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
      final bytes = await document.save();
      if (!current()) return;
      const filename = 'SKO-tax-rates.pdf';
      if (printDocument) {
        await Printing.layoutPdf(
          name: filename,
          onLayout: (_) {
            if (!current()) throw StateError('Account changed');
            return bytes;
          },
        );
      } else {
        await Printing.sharePdf(bytes: bytes, filename: filename);
      }
    } catch (_) {
      if (mounted && current()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(SkoLanguageController.tr("料率を出力できませんでした。"))),
        );
      }
    } finally {
      if (current()) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: kToolbarHeight,
        title: Text(SkoLanguageController.tr("会社共通の税率・保険料率")),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("税率設定の使い方"),
            icon: const Icon(Icons.help_outline),
            onPressed: () => showTaskPage<void>(
              context: context,
              builder: (context) => TaskPage(
                title: Text(SkoLanguageController.tr("税率設定の使い方")),
                content: _canEdit
                    ? Text(
                        SkoLanguageController.tr(
                          "会社の適用条件と資料を確認して料率を設定します。未設定項目の編集には利用者指定の初期入力値を表示します。既存値は保持し、適用月・情報元の入力と確認後に保存します。支援金の負担内訳は資料確認が必要です。新規編集では被用者保険の標準折半値を選んで入力できます。会社条件と適用月を確認して「最新の公式料率を取得」を押すと、対応する公式資料の値を比較できます。取得だけでは設定を変更しません。\n\n適用月・資料の詳細から情報元と給与対象月・支払月を確認できます。変更履歴は画面下で開けます。\n\n保存結果が不明な場合は再送せず、再読み込みで保存値を確認してください。確認できるまで変更操作を停止します。\n\n「住民税一括入力」では通知額を従業員ごとに確認し、同額でも更新できます。前・現在の額と年度は表示専用で、記入枠と更新ボタンだけで操作します。元に戻す操作は直前の自分の更新を確認して実行します。個別の住民税入力も引き続き使えます。個別給与設定の「給与の税計算」で加入条件・標準報酬・適用開始月を確認して自動計算へ切り替えます。介護保険は登録した生年月日と保険適用月から判定します。",
                        ),
                      )
                    : Text(
                        SkoLanguageController.tr(
                          "会社の料率・適用月・情報元と年度PDF資料を確認できます。設定の変更・適用は管理者が行います。確認値は登録済み資料の値です。公式資料の取得・設定への適用は会社管理者が行います。給与への適用は個別給与設定で管理します。「住民税一括入力」から前・現在の通知額と年度、最終更新日を閲覧できます。変更は会社管理者が行います。",
                        ),
                      ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(SkoLanguageController.tr("戻る")),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              SkoLanguageController.tr(
                "会社共通の料率を管理します。給与への適用は個別給与設定の「給与の税計算」で確認します。",
              ),
            ),
            ResidentTaxAnnualEntryCard(
              onOpen: _busy
                  ? null
                  : () {
                      final fiscalYear = residentTaxAnnualInitialYear(
                        DateTime.now(),
                      );
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ResidentTaxAnnualUpdatePage(
                            companyId: widget.companyId,
                            fiscalYear: fiscalYear,
                            reminderPanel: ResidentTaxReminderPanel(
                              companyId: widget.companyId,
                            ),
                          ),
                        ),
                      );
                    },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _load,
              icon: const Icon(Icons.refresh),
              label: Text(SkoLanguageController.tr("確認値を再読み込み")),
            ),
            if (_canEdit &&
                _repository is OfficialCompanyPayrollRateFetcher) ...[
              FilledButton.icon(
                onPressed: _writeBlocked || _data?.companyScope == null
                    ? null
                    : _fetchOfficial,
                icon: const Icon(Icons.cloud_download_outlined),
                label: Text(SkoLanguageController.tr("最新の公式料率を取得")),
              ),
              Text(
                SkoLanguageController.tr(
                  "取得した値を現在値と比較し、確認した項目だけ適用します。所得税は別の税額表で計算します。",
                ),
              ),
              if (_data?.companyScope == null)
                Text(SkoLanguageController.tr("先に会社の適用条件を保存してください。")),
            ],
            if (_loading) const LinearProgressIndicator(),
            if (_unavailable)
              Text(SkoLanguageController.tr("準備中：この会社では料率設定をまだ利用できません。")),
            if (_pendingWrite != null)
              Text(
                SkoLanguageController.tr(
                  "保存結果が不明です。設定を再読み込みして確認するまで、変更操作を停止しています。",
                ),
              ),
            if (_recoveryNotice != null)
              Text(SkoLanguageController.tr(_recoveryNotice!)),
            if (_error != null) ...[
              Text(SkoLanguageController.tr(_error!)),
              TextButton(
                onPressed: _busy ? null : _load,
                child: Text(SkoLanguageController.tr("再試行")),
              ),
            ],
            if (_data != null) ...[
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy || _loading
                        ? null
                        : () => _exportRates(printDocument: true),
                    icon: const Icon(Icons.print_outlined),
                    label: Text(SkoLanguageController.tr("印刷")),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy || _loading
                        ? null
                        : () => _exportRates(printDocument: false),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(SkoLanguageController.tr("PDF保存")),
                  ),
                ],
              ),
              if (hasInitialReference(_data!))
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      SkoLanguageController.tr(
                        "初期参考値を使用しています（最新未確認）。最新の料率がある可能性があります。「最新の公式料率を取得」で比較し、確認して適用してください。",
                      ),
                    ),
                  ),
                ),
              if (_canEdit &&
                  payrollRateKinds.keys.any((kind) => _findKind(kind) == null))
                OutlinedButton.icon(
                  key: const ValueKey('save-starting-rates'),
                  onPressed: _writeBlocked || _data?.companyScope == null
                      ? null
                      : _saveStartingRates,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(SkoLanguageController.tr("未設定の初期値を保存")),
                ),
              if (!_canEdit)
                Text(SkoLanguageController.tr("閲覧のみ：料率・適用月・情報元を確認できます。")),
              _scopeCard(),
              for (final entry in payrollRateKinds.entries)
                _itemCard(
                  entry.key,
                  entry.value,
                  _findKind(entry.key),
                  _findKind(entry.key)?.id ?? entry.key,
                ),
              for (final item in _data!.items.where(
                (item) => item.value['kind'] == 'custom',
              ))
                _itemCard(
                  'custom',
                  item.value['label'] as String,
                  item,
                  item.id,
                ),
              if (_canEdit)
                OutlinedButton.icon(
                  onPressed: _writeBlocked ? null : () => _edit('custom', null),
                  icon: const Icon(Icons.add),
                  label: Text(SkoLanguageController.tr("料率項目を追加")),
                ),
              Card(
                child: ExpansionTile(
                  title: Text(SkoLanguageController.tr("所得税")),
                  subtitle: Text(SkoLanguageController.tr("年度・PDF資料管理")),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            SkoLanguageController.tr(
                              "年度別の資料を登録します。月払い給与の自動計算は個別給与設定で選択します。アップロード資料は自動的に計算用税額表にはなりません。",
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => CompanyIncomeTaxPage(
                                        companyId: widget.companyId,
                                      ),
                                    ),
                                  ),
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: Text(
                              _canEdit
                                  ? SkoLanguageController.tr("年度・PDF資料を管理")
                                  : SkoLanguageController.tr("年度・PDF資料を閲覧"),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_canEdit)
                Card(
                  child: ExpansionTile(
                    key: const PageStorageKey('payroll-rate-history'),
                    title: Text(SkoLanguageController.tr("変更履歴")),
                    subtitle: Text(
                      SkoLanguageController.trParams(
                        "料率 {value0}件・会社条件 {value1}件",
                        {
                          "value0": _data!.history.length,
                          "value1": _data!.scopeHistory.length,
                        },
                      ),
                    ),
                    children: [
                      for (final history in _data!.scopeHistory)
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(SkoLanguageController.tr("会社条件の変更履歴")),
                              Text(SkoLanguageController.tr("変更前")),
                              _scopeDetails(
                                history['before_value'] == null
                                    ? null
                                    : payrollRateObject(
                                        history['before_value'],
                                      ),
                              ),
                              Text(SkoLanguageController.tr("変更後")),
                              _scopeDetails(
                                payrollRateObject(history['after_value']),
                              ),
                              Text(
                                SkoLanguageController.trParams("変更者 {value0}", {
                                  "value0": history['actor_id'],
                                }),
                              ),
                              Text(
                                SkoLanguageController.trParams(
                                  "変更日時 {value0}",
                                  {"value0": history['changed_at']},
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_data!.history.isEmpty && _data!.scopeHistory.isEmpty)
                        Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(SkoLanguageController.tr("変更履歴はありません")),
                        ),
                      for (final history in _data!.history)
                        _historyCard(history),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  CompanyPayrollRateItem? _findKind(String kind) {
    for (final item in _data!.items) {
      if (item.value['kind'] == kind) return item;
    }
    return null;
  }

  Widget _historyCard(Map<String, dynamic> history) {
    final before = history['before_value'];
    final after = history['after_value'];
    String rates(dynamic value) {
      if (value == null) return '未設定';
      try {
        final parsed = validatePayrollRateValue(value);
        return '全体${formatPayrollRatePercent(parsed['total'] as int)}% / 従業員${formatPayrollRatePercent(parsed['employee'] as int)}% / 会社${formatPayrollRatePercent(parsed['employer'] as int)}%';
      } catch (_) {
        return '履歴の数値を確認できません';
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              SkoLanguageController.trParams("項目 {value0}", {
                "value0": history['item_id'],
              }),
            ),
            Text('${rates(before)} → ${rates(after)}'),
            Text(
              SkoLanguageController.trParams("変更者 {value0}", {
                "value0": history['actor_id'],
              }),
            ),
            Text(
              SkoLanguageController.trParams("変更日時 {value0}", {
                "value0": history['changed_at'],
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _PayrollRateEditor extends StatefulWidget {
  const _PayrollRateEditor({
    required this.kind,
    this.initialValue,
    this.companyScope,
  });
  final String kind;
  final Map<String, dynamic>? initialValue;
  final CompanyPayrollRateScope? companyScope;
  @override
  State<_PayrollRateEditor> createState() => _PayrollRateEditorState();
}

class _PayrollRateEditorState extends State<_PayrollRateEditor> {
  final _form = GlobalKey<FormState>();
  bool _conditionsConfirmed = false;
  late final Map<String, dynamic> _initialApplicability;
  late final Map<String, TextEditingController> _fields;
  @override
  void initState() {
    super.initState();
    final value = widget.initialValue;
    final startingMonths = payrollRateStartingMonths(DateTime.now());
    final source = value == null
        ? <String, dynamic>{}
        : payrollRateObject(value['source']);
    final applicability = source['applicability'] is Map
        ? payrollRateObject(source['applicability'])
        : <String, dynamic>{};
    _initialApplicability = Map<String, dynamic>.from(applicability);
    _fields = {
      'label': TextEditingController(
        text: value?['label'] as String? ?? payrollRateKinds[widget.kind] ?? '',
      ),
      for (final key in ['total', 'employee', 'employer'])
        key: TextEditingController(
          text: value == null
              ? (payrollManualStartingRates[widget.kind]?[key] ?? '')
              : formatPayrollRatePercent(value[key] as int),
        ),
      for (final key in ['insurance_month', 'payroll_month', 'payment_month'])
        key: TextEditingController(
          text: value == null
              ? startingMonths[key]
              : (value[key] as String).substring(0, 7),
        ),
      'publisher': TextEditingController(
        text: source['publisher'] as String? ?? '',
      ),
      'url': TextEditingController(text: source['url'] as String? ?? ''),
    };
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field(
    String key,
    String label, {
    bool rate = false,
    bool month = false,
    bool optional = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      key: ValueKey('rate-field-$key'),
      controller: _fields[key],
      decoration: InputDecoration(
        labelText: SkoLanguageController.tr(label),
        suffixIcon: month
            ? IconButton(
                tooltip: SkoLanguageController.tr("年月を選択"),
                icon: const Icon(Icons.calendar_month),
                onPressed: () async {
                  final selected = await showPayrollRateMonthPicker(
                    context,
                    _fields[key]!.text,
                  );
                  if (mounted && selected != null) {
                    _fields[key]!.text = selected;
                  }
                },
              )
            : null,
      ),
      keyboardType: rate
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      validator: (text) {
        final input = text?.trim() ?? '';
        if (optional && input.isEmpty) return null;
        if (input.isEmpty) return SkoLanguageController.tr("入力してください");
        if (rate) {
          try {
            parsePayrollRatePercent(input);
          } on FormatException catch (error) {
            return error.message;
          }
        }
        if (month &&
            (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(input) ||
                input.startsWith('0000-'))) {
          return SkoLanguageController.tr("YYYY-MMで入力してください");
        }
        if (key == 'url') {
          final uri = Uri.tryParse(input);
          if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
            return SkoLanguageController.tr("httpsの情報元URLを入力してください");
          }
        }
        return null;
      },
    ),
  );

  void _submit() {
    if (!_form.currentState!.validate()) return;
    if (!_conditionsConfirmed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("適用条件の確認にチェックしてください"))),
      );
      return;
    }
    final total = parsePayrollRatePercent(_fields['total']!.text);
    final employee = parsePayrollRatePercent(_fields['employee']!.text);
    final employer = parsePayrollRatePercent(_fields['employer']!.text);
    if (total != employee + employer) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.tr("全体料率は従業員負担率＋会社負担率と一致させてください"),
          ),
        ),
      );
      return;
    }
    final applicability = Map<String, dynamic>.from(_initialApplicability);
    final scope = widget.companyScope;
    if (scope != null) {
      for (final key in ['insurer', 'prefecture', 'employment_business']) {
        if (scope.value[key] == null) {
          applicability.remove(key);
        } else {
          applicability[key] = scope.value[key];
        }
      }
      applicability['company_scope_version'] = scope.version.toString();
    }
    applicability['admin_confirmed_conditions'] = '本人確認済み';
    Navigator.pop(context, <String, dynamic>{
      'kind': widget.kind,
      'label': _fields['label']!.text.trim(),
      'total': total,
      'employee': employee,
      'employer': employer,
      for (final key in ['insurance_month', 'payroll_month', 'payment_month'])
        key: '${_fields[key]!.text.trim()}-01',
      'source': {
        'publisher': _fields['publisher']!.text.trim(),
        'url': _fields['url']!.text.trim(),
        'document_hash': 'admin-manual-entry',
        'applicability': applicability,
      },
    });
  }

  @override
  Widget build(BuildContext context) => TaskPage(
    title: Text(SkoLanguageController.tr("料率の手動設定")),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                SkoLanguageController.tr(
                  "数値は公式資料と照合して入力してください。手動設定は正式資料の検証済みデータとして扱いません。",
                ),
              ),
              if (widget.initialValue == null &&
                  payrollManualStartingRates.containsKey(widget.kind))
                Text(
                  SkoLanguageController.tr(
                    "初期入力値は利用者指定です。適用月と情報元を確認して保存してください。保存するまで現在設定値は変わりません。",
                  ),
                ),
              if (widget.kind == 'child_support' && widget.initialValue == null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      SkoLanguageController.tr(
                        "被用者保険の2026年度は全体0.23%、基本は労使折半です。加入条件を確認してから入力してください。",
                      ),
                    ),
                    const _PayrollRateSourceLink(
                      url:
                          'https://www.cfa.go.jp/policies/kodomokosodateshienkinseido',
                    ),
                    TextButton(
                      key: const ValueKey('child-support-standard-shares'),
                      onPressed: () {
                        _fields['total']!.text = '0.23';
                        _fields['employee']!.text = '0.115';
                        _fields['employer']!.text = '0.115';
                      },
                      child: Text(SkoLanguageController.tr("標準の折半値を入力")),
                    ),
                  ],
                ),
              _field('label', '項目名'),
              _field('total', '全体料率（%）', rate: true),
              _field('employee', '従業員負担率（%）', rate: true),
              _field('employer', '会社負担率（%）', rate: true),
              Text(
                SkoLanguageController.tr(
                  "新規設定は登録日の月・支払月は翌月を初期表示します。適用する年月を確認し、カレンダーから変更してください。",
                ),
              ),
              _field('insurance_month', '保険適用年月（YYYY-MM）', month: true),
              _field('payroll_month', '給与対象年月（YYYY-MM）', month: true),
              _field('payment_month', '支払年月（YYYY-MM）', month: true),
              _field('publisher', '情報元の名称'),
              _field('url', '情報元URL'),
              Text(SkoLanguageController.tr("保存時の会社条件を資料の適用条件の記録へ反映します")),
              _CompanyPayrollRatesPageState._scopeDetails(
                widget.companyScope?.value,
              ),
              CheckboxListTile(
                value: _conditionsConfirmed,
                onChanged: (value) =>
                    setState(() => _conditionsConfirmed = value ?? false),
                title: Text(
                  SkoLanguageController.tr("会社の保険者・都道府県・事業区分などの適用条件を確認しました"),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(SkoLanguageController.tr("キャンセル")),
      ),
      FilledButton(
        onPressed: _submit,
        child: Text(SkoLanguageController.tr("入力内容を確認")),
      ),
    ],
  );
}

class _PayrollRateSourceLink extends StatelessWidget {
  const _PayrollRateSourceLink({required this.url});
  final String url;
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      icon: const Icon(Icons.open_in_new),
      label: Text(SkoLanguageController.tr("情報元を開く")),
      onPressed: () async {
        try {
          final opened = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (!opened && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(SkoLanguageController.tr("情報元を開けませんでした"))),
            );
          }
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(SkoLanguageController.tr("情報元を開けませんでした"))),
            );
          }
        }
      },
    );
  }
}

class _PayrollScopeEditor extends StatefulWidget {
  const _PayrollScopeEditor({this.initialValue});
  final Map<String, dynamic>? initialValue;
  @override
  State<_PayrollScopeEditor> createState() => _PayrollScopeEditorState();
}

class _PayrollScopeEditorState extends State<_PayrollScopeEditor> {
  late String _insurer;
  late String _prefecture;
  late String _business;
  @override
  void initState() {
    super.initState();
    _insurer = widget.initialValue?['insurer'] as String? ?? 'unconfigured';
    _prefecture = widget.initialValue?['prefecture'] as String? ?? '';
    _business = widget.initialValue?['employment_business'] as String? ?? '';
  }

  @override
  Widget build(BuildContext context) => TaskPage(
    title: Text(SkoLanguageController.tr("会社の適用条件")),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            SkoLanguageController.tr(
              "正式資料と会社の加入先・事業内容を確認してください。未設定は空欄のまま保存できます。",
            ),
          ),
          Text(SkoLanguageController.tr('健康保険の加入先と、雇用保険の事業区分は別の設定です。')),

          DropdownButtonFormField<String>(
            key: const ValueKey('scope-insurer'),
            initialValue: _insurer,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("保険者"),
            ),
            isExpanded: true,
            items: [
              for (final entry in payrollScopeInsurers.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: Text(SkoLanguageController.tr(entry.value)),
                ),
            ],
            onChanged: (value) =>
                setState(() => _insurer = value ?? 'unconfigured'),
          ),
          DropdownButtonFormField<String>(
            key: const ValueKey('scope-prefecture'),
            initialValue: _prefecture,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("都道府県"),
            ),
            isExpanded: true,
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(SkoLanguageController.tr("未設定")),
              ),
              for (final prefecture in companyPayrollScopePrefectures)
                DropdownMenuItem(value: prefecture, child: Text(prefecture)),
            ],
            onChanged: (value) => setState(() => _prefecture = value ?? ''),
          ),
          DropdownButtonFormField<String>(
            key: const ValueKey('scope-business'),
            initialValue: _business,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("雇用保険の事業区分"),
            ),
            isExpanded: true,
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(SkoLanguageController.tr("未設定")),
              ),
              for (final entry in payrollScopeBusinesses.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: Text(SkoLanguageController.tr(entry.value)),
                ),
            ],
            onChanged: (value) => setState(() => _business = value ?? ''),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(SkoLanguageController.tr("キャンセル")),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, <String, dynamic>{
          'insurer': _insurer,
          'prefecture': _prefecture.isEmpty ? null : _prefecture,
          'employment_business': _business.isEmpty ? null : _business,
        }),
        child: Text(SkoLanguageController.tr("会社条件を確認")),
      ),
    ],
  );
}

class _OfficialRateMonthsDialog extends StatefulWidget {
  const _OfficialRateMonthsDialog({
    this.title = '会社で適用する月を確認',
    this.submitLabel = '取得して比較',
    this.introduction,
  });
  final String title;
  final String submitLabel;
  final Widget? introduction;
  @override
  State<_OfficialRateMonthsDialog> createState() =>
      _OfficialRateMonthsDialogState();
}

class _OfficialRateMonthsDialogState extends State<_OfficialRateMonthsDialog> {
  final _form = GlobalKey<FormState>();
  late final _controllers = {
    for (final entry in payrollRateStartingMonths(DateTime.now()).entries)
      entry.key: TextEditingController(text: entry.value),
  };
  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TaskPage(
    title: Text(SkoLanguageController.tr(widget.title)),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            widget.introduction ??
                Text(
                  SkoLanguageController.tr(
                    "最新の公式料率を確認します。会社で採用する開始月を入力してください。資料の納付月と給与支払月は別です。この操作だけでは現在の設定を変更しません。",
                  ),
                ),
            for (final entry in const {
              'insurance_month': '保険適用開始年月',
              'payroll_month': '給与対象開始年月',
              'payment_month': '給与支払年月',
            }.entries)
              TextFormField(
                key: ValueKey('official-${entry.key}'),
                controller: _controllers[entry.key],
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr(entry.value),
                  hintText: 'YYYY-MM',
                  suffixIcon: IconButton(
                    tooltip: SkoLanguageController.tr("年月を選択"),
                    icon: const Icon(Icons.calendar_month),
                    onPressed: () async {
                      final selected = await showPayrollRateMonthPicker(
                        context,
                        _controllers[entry.key]!.text,
                      );
                      if (mounted && selected != null) {
                        _controllers[entry.key]!.text = selected;
                      }
                    },
                  ),
                ),
                keyboardType: TextInputType.datetime,
                validator: (value) =>
                    RegExp(
                      r'^20\d{2}-(0[1-9]|1[0-2])$',
                    ).hasMatch(value?.trim() ?? '')
                    ? null
                    : SkoLanguageController.tr("YYYY-MMで入力してください"),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(SkoLanguageController.tr("キャンセル")),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            _form.currentState!.save();
            Navigator.pop(context, {
              for (final entry in _controllers.entries)
                entry.key: '${entry.value.text.trim()}-01',
            });
          }
        },
        child: Text(SkoLanguageController.tr(widget.submitLabel)),
      ),
    ],
  );
}

/// January-April belong to the current June-start year. May opens preparation
/// for the coming June cutover; notification links instead use the saved year.
int residentTaxAnnualInitialYear(DateTime instant) {
  final jst = instant.toUtc().add(const Duration(hours: 9));
  return jst.month >= 5 ? jst.year : jst.year - 1;
}

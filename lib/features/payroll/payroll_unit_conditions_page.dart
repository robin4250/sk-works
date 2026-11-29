import 'basis_earnings88/company_basis_gateway88.dart';
import 'basis_earnings88/worker_basis_contract88.dart';
import 'basis_earnings88/worker_basis_page88.dart';
import '../../widgets/task_page.dart';

import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import 'payroll_unit_conditions_repository.dart';
import 'payroll_unit_item_editor.dart';
import 'payroll_company_common_card.dart';
import 'company_common_application_status.dart';
import 'individual_allowance_rows.dart';
import 'common_allowance_override_repository.dart';
import 'common_allowance_override_panel.dart';

class PayrollUnitConditionsPage extends StatefulWidget {
  const PayrollUnitConditionsPage({
    super.key,
    required this.repository,
    required this.companyId,
    required this.workerId,
    this.embedded = false,
    this.section,
    this.unit,
    this.onValidationSelection,
    this.editorController,
    this.externalFooter = false,
    this.individualAllowanceItems,
    this.canEditIndividualAllowances = false,
    this.onIndividualAllowanceDraftChanged,
    this.onSaveIndividualAllowances,
    this.individualAllowancesNeedSave,
    this.onReloadIndividualAllowances,
    this.individualAllowanceScopeCurrent,
    this.onIndividualSaveUncertain,
    this.individualSaveUncertain = false,
    this.registeredAllowanceNames = const [],
    this.registeredAllowanceNamesUnavailable = false,
    this.registeredAllowanceNamesLoaded = false,
    this.onOpenCompanyCommonSettings,
    this.commonOverrideGateway,
    this.basisGateway88,
    this.onOpenBasisCompany88,
  });
  final PayrollUnitConditionsRepository repository;
  final BasisWorkerGateway88? basisGateway88;
  final Future<void> Function(String month)? onOpenBasisCompany88;
  final CommonAllowanceOverrideGateway? commonOverrideGateway;
  final String companyId;
  final String workerId;
  final bool embedded;
  final PayrollUnitEditorController? editorController;
  final bool externalFooter;
  final List<PayrollUnitItemDraft>? individualAllowanceItems;
  final bool canEditIndividualAllowances;
  final ValueChanged<List<PayrollUnitItemDraft>>?
  onIndividualAllowanceDraftChanged;
  final Future<bool> Function(List<PayrollUnitItemDraft>)?
  onSaveIndividualAllowances;
  final bool Function(List<PayrollUnitItemDraft>)? individualAllowancesNeedSave;
  final Future<void> Function()? onReloadIndividualAllowances;
  final bool Function()? individualAllowanceScopeCurrent;
  final ValueChanged<bool>? onIndividualSaveUncertain;
  final bool individualSaveUncertain;
  final List<PayrollRegisteredAllowanceName> registeredAllowanceNames;
  final bool registeredAllowanceNamesUnavailable;
  final bool registeredAllowanceNamesLoaded;
  final Future<void> Function()? onOpenCompanyCommonSettings;
  final PayrollItemSection? section;
  final PayrollItemUnit? unit;
  final void Function(PayrollItemSection, PayrollItemUnit)?
  onValidationSelection;
  @override
  State<PayrollUnitConditionsPage> createState() =>
      _PayrollUnitConditionsPageState();
}

class _PayrollUnitConditionsPageState extends State<PayrollUnitConditionsPage> {
  late DateTime _month;
  PayrollUnitConditions? _value;
  BasisWorkerWorkspace88? _basis88;
  String? _error;
  bool _loading = true;
  bool _saving = false;
  bool _registrationUncertain = false;
  String? _registrationMessage;
  int _generation = 0;
  List<PayrollUnitItemDraft> _savedMonthlySource = const [];
  final Set<String> _savedMonthlySourceMonths = {};
  List<PayrollUnitItemDraft> _monthlyCarryDrafts = const [];
  int _monthlyCopyGeneration = 0;
  bool _checkingMonthlyCopy89 = false;
  final _monthlyCopyableIds89 = <String>{};
  final _monthlySourceMonths89 = <String, String>{};
  bool _ordinaryMonthly89(BasisWorkerItem88 item) =>
      item.unit == PayrollItemUnit.month &&
      item.source == 'monthly_fixed' &&
      item.group != 'basic_pay' &&
      item.catalogId == null &&
      item.contract == null &&
      item.classificationRevision == 0;
  bool get _hasUncertainSave =>
      _registrationUncertain || widget.individualSaveUncertain;
  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _load();
  }

  @override
  void didUpdateWidget(covariant PayrollUnitConditionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workerId != widget.workerId ||
        oldWidget.companyId != widget.companyId) {
      _savedMonthlySource = const [];
      _savedMonthlySourceMonths.clear();
      _monthlyCopyableIds89.clear();
      _monthlySourceMonths89.clear();
      _monthlyCarryDrafts = const [];
      _load();
    }
  }

  String get _monthKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}-01';
  Future<void> _moveMonth(int offset) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(SkoLanguageController.tr('月を変更しますか？未登録の入力内容は保存されません。')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(SkoLanguageController.tr('キャンセル')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(SkoLanguageController.tr('月を変更')),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true) return;
    final saved = _value;
    if (saved != null) {
      final monthly = saved.items
          .where((item) => item.unit == PayrollItemUnit.month)
          .toList();
      if (monthly.isNotEmpty) {
        _savedMonthlySource = List.unmodifiable(
          {
            for (final item in _savedMonthlySource) item.id: item,
            for (final item in monthly) item.id: item,
          }.values,
        );
        _savedMonthlySourceMonths.add(saved.month);
        for (final item in monthly) {
          final metadata = _basis88?.items
              .where((row) => row.id == item.id)
              .firstOrNull;
          _monthlySourceMonths89[item.id] = saved.month;
          if (metadata != null &&
              _ordinaryMonthly89(metadata) &&
              widget.basisGateway88?.currentForWorker(_basis88!) == true) {
            _monthlyCopyableIds89.add(item.id);
          } else {
            _monthlyCopyableIds89.remove(item.id);
          }
        }
      }
    }
    _month = DateTime(_month.year, _month.month + offset);
    await _load();
  }

  Future<void> _load() async {
    widget.editorController?.invalidate();
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      // An unavailable refresh must not leave a stale unit version behind the
      // worker-only fallback, where an empty submission could otherwise erase it.
      _value = null;
      _basis88 = null;
      _monthlyCarryDrafts = const [];
    });
    try {
      if (!await widget.repository.available()) {
        throw StateError('not available');
      }
      await widget.onReloadIndividualAllowances?.call();
      if (!mounted || generation != _generation) return;
      final value = await widget.repository.load(
        widget.companyId,
        widget.workerId,
        _monthKey,
      );
      if (!mounted || generation != _generation) return;
      final basis = await widget.basisGateway88?.loadWorker(
        widget.workerId,
        _monthKey,
      );
      if (!mounted || generation != _generation) return;
      if (basis != null &&
          (basis.version != value.version ||
              !widget.basisGateway88!.currentForWorker(basis) ||
              basis.items.length != value.items.length ||
              basis.items.any(
                (i) => !value.items.any(
                  (old) => old.id == i.id && int.tryParse(old.rate) == i.rate,
                ),
              ))) {
        throw StateError('Payroll item scope changed');
      }
      setState(() {
        _value = value;
        _basis88 = basis;
        _loading = false;
        _saving = false;
        _registrationUncertain = false;
        _registrationMessage = null;
      });
      widget.onIndividualSaveUncertain?.call(false);
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _error = '単位別設定を取得できません。サーバー準備状況を確認してください。';
      });
    }
  }

  List<PayrollUnitItemDraft> get _availableSavedMonthlyItems {
    if (widget.unit != PayrollItemUnit.month ||
        _value == null ||
        _value!.canEdit != true ||
        _basis88?.canEdit != true ||
        widget.basisGateway88 == null ||
        !widget.basisGateway88!.currentForWorker(_basis88!) ||
        _checkingMonthlyCopy89 ||
        _saving ||
        _hasUncertainSave ||
        widget.individualAllowanceScopeCurrent?.call() == false) {
      return const [];
    }
    final present = [..._value!.items, ..._monthlyCarryDrafts];
    return [
      for (final item in _savedMonthlySource)
        if (_monthlyCopyableIds89.contains(item.id) &&
            item.source == 'monthly_fixed' &&
            (widget.section == null || item.section == widget.section) &&
            !present.any(
              (row) =>
                  row.id == item.id ||
                  (row.section == item.section &&
                      row.unit == item.unit &&
                      row.name == item.name),
            ))
          item,
    ];
  }

  Future<void> _copySavedMonthlyItems() async {
    final items = List<PayrollUnitItemDraft>.of(_availableSavedMonthlyItems);
    final gateway = widget.basisGateway88;
    if (items.isEmpty || gateway == null) return;
    final generation = _generation, target = _value;
    setState(() => _checkingMonthlyCopy89 = true);
    try {
      // Recheck the source classification instead of copying a stale managed item.
      for (final month
          in items.map((i) => _monthlySourceMonths89[i.id]!).toSet()) {
        final source = await gateway.loadWorker(widget.workerId, month);
        if (!mounted ||
            generation != _generation ||
            !gateway.currentForWorker(source)) {
          return;
        }
        for (final item in items.where(
          (i) => _monthlySourceMonths89[i.id] == month,
        )) {
          final row = source.items.where((i) => i.id == item.id).firstOrNull;
          if (row == null ||
              !_ordinaryMonthly89(row) ||
              row.name != item.name ||
              row.rate.toString() != item.rate ||
              row.section != item.section) {
            throw StateError('Monthly source changed');
          }
        }
      }
      if (!mounted ||
          generation != _generation ||
          !identical(target, _value) ||
          _saving ||
          _basis88 == null ||
          !gateway.currentForWorker(_basis88!) ||
          widget.individualAllowanceScopeCurrent?.call() == false) {
        return;
      }
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            SkoLanguageController.isEnglish
                ? 'Use saved monthly amounts as new items?'
                : '保存済みの月額を参考に新しく追加しますか？',
          ),
          content: Text(
            SkoLanguageController.isEnglish
                ? 'Add the saved monthly names and amounts from ${_savedMonthlySourceMonths.join(", ")} to $_monthKey as new items. Existing target-month items remain in place. Other items are kept. Unsaved editor input will be replaced. Nothing is saved until you register this month.'
                : '${_savedMonthlySourceMonths.join(", ")}の保存済みの名称・金額を参考に、$_monthKeyへ新しい項目として追加します。対象月に登録済みの項目は引き続きそのまま編集できます。他の登録済み項目も保持します。未登録の入力は置き換わります。「対象月を登録」を押すまで保存しません。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(SkoLanguageController.tr('キャンセル')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                SkoLanguageController.isEnglish
                    ? 'Add new items to this month'
                    : 'この月に新しく追加',
              ),
            ),
          ],
        ),
      );
      if (!mounted ||
          accepted != true ||
          generation != _generation ||
          !identical(target, _value) ||
          _saving ||
          _basis88 == null ||
          !gateway.currentForWorker(_basis88!) ||
          widget.individualAllowanceScopeCurrent?.call() == false) {
        return;
      }
      setState(() {
        final copy = _monthlyCopyGeneration++;
        _monthlyCarryDrafts = [
          ..._monthlyCarryDrafts,
          for (var index = 0; index < items.length; index++)
            PayrollUnitItemDraft(
              id: 'new-unit-item-carry-$copy-$index',
              section: items[index].section,
              unit: items[index].unit,
              name: items[index].name,
              rate: items[index].rate,
              source: items[index].source,
              quantity: items[index].quantity,
              showInDailyReport: items[index].showInDailyReport,
              includePaidLeave: items[index].includePaidLeave,
              includeInOvertimeBase: items[index].includeInOvertimeBase,
              includeInNightDailyBase: items[index].includeInNightDailyBase,
            ),
        ];
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.isEnglish
                  ? 'Unable to verify the saved monthly source. Reopen that month and review its settings.'
                  : '追加元の月額設定を確認できません。保存済みの月を開き直して確認してください。',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checkingMonthlyCopy89 = false);
    }
  }

  bool get _showCurrentRegisteredNames {
    final now = DateTime.now();
    return _month.year == now.year &&
        _month.month == now.month &&
        _value?.companyCommonFrozen != true &&
        _value?.companyCommonHistoryMissing != true;
  }

  List<PayrollUnitItemDraft> get _visibleIndividualItems =>
      _showCurrentRegisteredNames
      ? widget.individualAllowanceItems ?? const []
      : const [];

  // Worker allowance slots are ongoing settings, not month-owned values.
  // Show their continuation in future automatic drafts without feeding them
  // into the month editor: its legacy save callback updates the worker's
  // current settings and cannot schedule a future-only change.
  List<PayrollUnitItemDraft> get _continuingIndividualItems {
    final now = DateTime.now();
    final future = _month.isAfter(DateTime(now.year, now.month));
    if (!future ||
        _value?.canEdit != true ||
        _value?.companyCommonFrozen == true ||
        _value?.companyCommonHistoryMissing == true) {
      return const [];
    }
    return [
      for (final item
          in widget.individualAllowanceItems ?? <PayrollUnitItemDraft>[])
        if ((widget.section == null || item.section == widget.section) &&
            (widget.unit == null || item.unit == widget.unit))
          item,
    ];
  }

  Set<int> get _individualSlots => {
    for (final row in _visibleIndividualItems)
      if (individualAllowanceSlot(row.id) != null)
        individualAllowanceSlot(row.id)!,
  };

  Set<String> get _individualCommonIds => !_showCurrentRegisteredNames
      ? const {}
      : {
          for (final row in widget.registeredAllowanceNames)
            if (row.legacySlot != null &&
                _individualSlots.contains(row.legacySlot) &&
                row.itemId != null)
              row.itemId!,
        };

  List<Map<String, dynamic>> get _visibleCommonItems => [
    for (final item in _value?.companyCommonItems ?? <Map<String, dynamic>>[])
      if (!_individualCommonIds.contains(item['id'])) item,
  ];

  bool get _currentRegistrationContext {
    final now = DateTime.now();
    return !_month.isBefore(DateTime(now.year, now.month)) &&
        _value?.companyCommonFrozen != true;
  }

  bool get _displayCurrentRegistration =>
      _currentRegistrationContext &&
      widget.registeredAllowanceNamesLoaded &&
      !widget.registeredAllowanceNamesUnavailable;

  List<PayrollRegisteredAllowanceName> get _currentRegistrationItems => [
    for (final item in widget.registeredAllowanceNames)
      if ((widget.section == null || item.section == widget.section) &&
          (widget.unit == null || item.unit == widget.unit))
        item,
  ];

  bool _matchesCurrentRegistration(Map<String, dynamic> item) =>
      widget.registeredAllowanceNames.any(
        (row) =>
            row.itemId != null &&
            row.itemId == item['id'] &&
            row.name == item['name'] &&
            row.section.name == item['section'] &&
            row.unit.name == item['unit'],
      );

  List<Map<String, dynamic>> get _registeredPayrollItems =>
      _displayCurrentRegistration
      ? [
          for (final item in _visibleCommonItems)
            if (_matchesCurrentRegistration(item)) item,
        ]
      : _visibleCommonItems;

  List<Map<String, dynamic>> get _previousPayrollItems =>
      !_displayCurrentRegistration
      ? const []
      : [
          for (final item in _visibleCommonItems)
            if (!_matchesCurrentRegistration(item)) item,
        ];

  List<PayrollRegisteredAllowanceName> get _referenceNames {
    if (_displayCurrentRegistration) return const [];
    if (!_showCurrentRegisteredNames) return const [];
    final active = {
      for (final item in _value?.companyCommonItems ?? <Map<String, dynamic>>[])
        item['id'],
    };
    return [
      for (final row in widget.registeredAllowanceNames)
        if (!active.contains(row.itemId) &&
            !(row.legacySlot != null &&
                _individualSlots.contains(row.legacySlot)))
          row,
    ];
  }

  Map<String, String> get _registeredNameHints => !_showCurrentRegisteredNames
      ? const {}
      : {
          for (final row in widget.registeredAllowanceNames)
            if (row.legacySlot != null &&
                _individualSlots.contains(row.legacySlot))
              '$individualAllowanceSlotPrefix${row.legacySlot}': row.name,
        };

  Future<void> _confirmSavedStateReload() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(SkoLanguageController.tr("保存済みの状態を確認")),
        content: Text(
          SkoLanguageController.tr(
            "画面の入力を保存し直さず、保存済みの手当を読み直します。表示中の未保存入力は置き換わります。",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(SkoLanguageController.tr("入力を保持")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(SkoLanguageController.tr("保存済みの状態を確認")),
          ),
        ],
      ),
    );
    if (mounted && accepted == true) await _load();
  }

  Future<void> _registerItems(
    List<PayrollUnitItemDraft> items, {
    bool onlyChangedUnits = false,
  }) async {
    final generation = _generation;
    final company = widget.companyId, worker = widget.workerId;
    final current = _value;
    if (widget.individualAllowanceScopeCurrent?.call() == false) {
      throw StateError('ログイン状態が変わりました');
    }
    // The editor validates every visible/hidden row first. Partitioning also
    // validates the original worker slots before either storage write starts.
    final split =
        widget.individualAllowanceItems == null || !_showCurrentRegisteredNames
        ? null
        : splitIndividualAllowanceRows(items);
    final unitItems = split?.unitItems ?? items;
    if (unitItems.length > 100) throw const FormatException('追加できる手当は100件までです');
    if (current == null && unitItems.isNotEmpty) {
      throw StateError('追加手当の保存先を確認できません');
    }
    final saveUnitConditions =
        current != null &&
        (onlyChangedUnits
            ? !samePayrollUnitItems(current.items, unitItems)
            : split == null ||
                  current.items.isNotEmpty ||
                  unitItems.isNotEmpty);
    final saveIndividual =
        split != null &&
        widget.onSaveIndividualAllowances != null &&
        (widget.individualAllowancesNeedSave?.call(items) ?? true);
    var individualSaved = false;
    var writeStarted = false;
    setState(() {
      _saving = true;
      _registrationMessage = null;
    });
    try {
      if (saveIndividual) {
        writeStarted = true;
        individualSaved = await widget.onSaveIndividualAllowances!(items);
      }
      if (!mounted ||
          generation != _generation ||
          widget.companyId != company ||
          widget.workerId != worker) {
        return;
      }
      if (widget.individualAllowanceScopeCurrent?.call() == false) {
        throw StateError('ログイン状態が変わりました');
      }
      var saved = current;
      if (saveUnitConditions) {
        writeStarted = true;
        saved = await widget.repository.save(
          company,
          worker,
          current,
          unitItems,
        );
      }
      if (!mounted ||
          generation != _generation ||
          widget.companyId != company ||
          widget.workerId != worker) {
        return;
      }
      BasisWorkerWorkspace88? refreshedBasis;
      final basisGateway = widget.basisGateway88;
      if (saved != null && basisGateway != null) {
        try {
          final next = await basisGateway.loadWorker(worker, saved.month);
          if (next.version == saved.version &&
              basisGateway.currentForWorker(next) &&
              next.items.length == saved.items.length &&
              next.items.every(
                (row) => saved!.items.any(
                  (item) =>
                      item.id == row.id && int.tryParse(item.rate) == row.rate,
                ),
              )) {
            refreshedBasis = next;
          }
        } catch (_) {
          // The acknowledged save remains valid. Disable optional copying until
          // its classification can be read again; do not repeat the write.
        }
      }
      if (!mounted ||
          generation != _generation ||
          widget.companyId != company ||
          widget.workerId != worker) {
        return;
      }
      setState(() {
        _value = saved;
        _basis88 = refreshedBasis;
        _monthlyCarryDrafts = const [];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            split == null
                ? SkoLanguageController.tr("単位別設定を保存し、対象月の給与を再計算しました")
                : individualSaved || saveUnitConditions
                ? SkoLanguageController.tr("手当を保存しました")
                : SkoLanguageController.tr("手当の変更はありません"),
          ),
        ),
      );
    } catch (_) {
      if (mounted && generation == _generation && split != null) {
        setState(() {
          _registrationUncertain = writeStarted;
          _registrationMessage = individualSaved
              ? '一部の手当は保存済みです。追加項目の保存結果を確認できません。入力を保持し、再送を停止しています。'
              : '手当の保存結果を確認できません。入力を保持し、再送を停止しています。';
        });
        widget.onIndividualSaveUncertain?.call(writeStarted);
      }
      rethrow;
    } finally {
      if (mounted && generation == _generation) setState(() => _saving = false);
    }
  }

  Widget _commonPayrollCard(
    List<Map<String, dynamic>> items, {
    String? title,
    String? message,
    bool readOnly = false,
    bool showResolution = true,
  }) => PayrollCompanyCommonCard(
    key: ValueKey(
      '${widget.companyId}/${widget.workerId}/${_value!.month}/${_value!.companyCommonSourceJson}/$title/${items.map((item) => item['id']).join(',')}',
    ),
    items: items,
    title: title,
    message: message,
    frozen: _value!.companyCommonFrozen,
    resolution: showResolution ? _value!.companyCommonResolution : null,
    canEdit: !readOnly && _value!.canEdit && !_saving,
    section: widget.section,
    unit: widget.unit,
    onReload: _load,
    onSave: (hours) async {
      final generation = _generation;
      final company = widget.companyId;
      final worker = widget.workerId;
      final current = _value!;
      setState(() => _saving = true);
      try {
        final saved = await widget.repository.saveCommonHours(
          company,
          worker,
          current,
          hours,
        );
        if (!mounted ||
            !context.mounted ||
            generation != _generation ||
            widget.companyId != company ||
            widget.workerId != worker) {
          return;
        }
        setState(() => _value = saved);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr('共通手当の時間数を保存し、対象月の給与を再計算しました'),
            ),
          ),
        );
      } finally {
        if (mounted && generation == _generation) {
          setState(() => _saving = false);
        }
      }
    },
  );

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    String tr(String x) => SkoLanguageController.tr(x);
    final value = _value;
    final applicationStatus = value == null
        ? null
        : companyCommonApplicationStatus(
            sourceJson: value.companyCommonSourceJson,
            month: value.month,
            frozen: value.companyCommonFrozen,
            historyMissing: value.companyCommonHistoryMissing,
            hasItems: value.companyCommonItems.isNotEmpty,
            blocked: value.companyCommonResolution?.blocked == true,
          );
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tr(_error!)),
                TextButton(
                  onPressed: _hasUncertainSave
                      ? _confirmSavedStateReload
                      : _load,
                  child: Text(tr(_hasUncertainSave ? '保存済みの状態を確認' : '再読み込み')),
                ),
                if (_registrationMessage != null)
                  Text(tr(_registrationMessage!)),
                if (widget.individualAllowanceItems != null)
                  PayrollUnitItemEditor(
                    embedded: true,
                    showFooter: !widget.externalFooter,
                    allowAdding: false,
                    controller: widget.editorController,
                    section: widget.section,
                    unit: widget.unit,
                    initialItems: _visibleIndividualItems,
                    canEdit:
                        _showCurrentRegisteredNames &&
                        widget.canEditIndividualAllowances &&
                        !_saving &&
                        !_hasUncertainSave &&
                        widget.onSaveIndividualAllowances != null,
                    onDraftChanged: _showCurrentRegisteredNames
                        ? widget.onIndividualAllowanceDraftChanged
                        : null,
                    onRegister: _registerItems,
                    onRegisterPrepared: (items) =>
                        _registerItems(items, onlyChangedUnits: true),
                  ),
              ],
            ),
          )
        : Column(
            mainAxisSize: widget.embedded ? MainAxisSize.min : MainAxisSize.max,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _saving ? null : () => _moveMonth(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    if (!_value!.canEdit)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(tr('閲覧のみ')),
                      ),
                    Expanded(
                      child: Text(
                        '${_month.year}/${_month.month} ${tr('給与の確認月')}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      onPressed: _saving ? null : () => _moveMonth(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              if (widget.unit == PayrollItemUnit.month)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(
                    SkoLanguageController.isEnglish
                        ? 'Monthly items apply once per month. Choose an effective month; a 0 rate schedules the same item to stop. Later saved versions are kept, so check each month. Existing current settings are separate.'
                        : '月額項目は月1回です。対象月を選んで登録し、終了月は同じ項目を0円にします。後月に保存済みの条件がある場合は各月を確認してください。従来の現在設定とは別です。',
                  ),
                ),
              if (_availableSavedMonthlyItems.isNotEmpty ||
                  _checkingMonthlyCopy89)
                TextButton.icon(
                  key: const ValueKey('copy-saved-monthly-items'),
                  onPressed: _checkingMonthlyCopy89
                      ? null
                      : _copySavedMonthlyItems,
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(
                    SkoLanguageController.isEnglish
                        ? 'Use saved monthly names and amounts as new items'
                        : '保存済みの月額を参考に新しく追加',
                  ),
                ),
              if (widget.commonOverrideGateway != null)
                CommonAllowanceOverridePanel(
                  key: ValueKey(
                    'override/${widget.companyId}/${widget.workerId}/${value!.month}',
                  ),
                  gateway: widget.commonOverrideGateway!,
                  companyId: widget.companyId,
                  workerId: widget.workerId,
                  month: value.month,
                  parentCanEdit:
                      value.canEdit && !_saving && !_hasUncertainSave,
                  section: widget.section?.name,
                  unit: widget.unit?.name,
                  onChanged: _load,
                ),
              if (_continuingIndividualItems.isNotEmpty)
                Padding(
                  key: const ValueKey('continuing-individual-allowances'),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(SkoLanguageController.tr("継続中の手当")),
                      Text(
                        SkoLanguageController.tr(
                          "登録済みの名称・単価は翌月以降も継続します。毎月の再登録は不要です。変更は今月の設定で行います。",
                        ),
                      ),
                      for (final item in _continuingIndividualItems)
                        Card(
                          child: ListTile(
                            key: ValueKey('continuing-${item.id}'),
                            title: Text(item.name),
                            subtitle: Text(
                              SkoLanguageController.trParams(
                                "日単位・{value0}　{value1}円",
                                {
                                  "value0":
                                      item.section == PayrollItemSection.earning
                                      ? SkoLanguageController.tr("支給")
                                      : SkoLanguageController.tr("控除"),
                                  "value1": item.rate,
                                },
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (_value!.companyCommonHistoryMissing)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    tr('社内共通手当の適用月が未登録のため、給与計算を保留しています。社内共通手当の適用月を確認してください。'),
                  ),
                ),
              if (applicationStatus != null &&
                  widget.individualAllowanceItems != null &&
                  (!_displayCurrentRegistration ||
                      _currentRegistrationItems.isNotEmpty))
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(tr('会社共通手当は給与への適用前です。登録済みの個別手当はこの一覧で保持しています。')),
                ),
              if (applicationStatus != null &&
                  widget.individualAllowanceItems == null)
                Card(
                  child: ListTile(
                    key: const ValueKey('company-common-application-status'),
                    title: Text(tr('社内共通手当')),
                    subtitle: Text(
                      tr(
                        applicationStatus ==
                                CompanyCommonApplicationStatus.notRegistered
                            ? 'この給与形態の適用開始月は未登録です。社内共通手当で対象を確認して反映してください。'
                            : 'この対象月は社内共通手当の適用開始前です。',
                      ),
                    ),
                  ),
                ),
              if (_currentRegistrationContext)
                PayrollCompanyRegisteredNamesCard(
                  key: const ValueKey('current-company-registration'),
                  initiallyCollapsed: widget.commonOverrideGateway != null,
                  items: _currentRegistrationItems,
                  loaded: widget.registeredAllowanceNamesLoaded,
                  unavailable: widget.registeredAllowanceNamesUnavailable,
                  unit: widget.unit,
                  onOpenSettings: widget.onOpenCompanyCommonSettings,
                ),
              if (_registeredPayrollItems.isNotEmpty ||
                  (_previousPayrollItems.isEmpty &&
                      _value!.companyCommonResolution?.blocked == true))
                _commonPayrollCard(
                  _registeredPayrollItems,
                  title: _displayCurrentRegistration ? '会社共通手当の給与用条件' : null,
                ),
              if (_previousPayrollItems.isNotEmpty)
                _commonPayrollCard(
                  _previousPayrollItems,
                  title: '登録変更前の給与用手当',
                  readOnly: true,
                  message: '現在の会社登録から削除・変更された項目です。この月の給与計算用の記録は保持しています。会社の登録変更だけでは、この記録は変更しません。',
                  showResolution: _registeredPayrollItems.isEmpty,
                ),
              if (widget.registeredAllowanceNamesUnavailable &&
                  _showCurrentRegisteredNames)
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    SkoLanguageController.tr(
                      "会社共通の登録名を確認できません。登録済みの個別設定は保持しています。",
                    ),
                  ),
                ),
              if (_registrationMessage != null || _hasUncertainSave)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        tr(
                          _registrationMessage ??
                              '保存結果を確認できません。入力を保持し、再送を停止しています。',
                        ),
                      ),
                      if (_hasUncertainSave &&
                          widget.onIndividualSaveUncertain == null)
                        TextButton(
                          onPressed: _saving ? null : _confirmSavedStateReload,
                          child: Text(tr('保存済みの状態を確認')),
                        ),
                    ],
                  ),
                ),
              if (_basis88 != null &&
                  widget.section != PayrollItemSection.deduction)
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(
                          SkoLanguageController.isEnglish
                              ? 'Earnings included in basic pay'
                              : '基本給に含める支給',
                        ),
                        subtitle: Text(
                          SkoLanguageController.isEnglish
                              ? 'Company item names; personal amounts. Existing items are retained once.'
                              : '会社の項目名・個人ごとの金額。同じ項目を一度だけ支給します。',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _saving || _hasUncertainSave
                            ? null
                            : () async {
                                final draft = widget.editorController
                                    ?.captureDrafts();
                                if (draft != null &&
                                    (!samePayrollUnitItems([
                                          ..._visibleIndividualItems,
                                          ..._value!.items,
                                          ..._monthlyCarryDrafts,
                                        ], draft) ||
                                        (widget.individualAllowancesNeedSave
                                                ?.call(draft) ??
                                            false))) {
                                  final message =
                                      SkoLanguageController.isEnglish
                                      ? 'There are unsaved earnings. Save this month or reload saved settings before opening the other editor.'
                                      : '未登録の支給入力があります。先に対象月を登録するか、保存済み状態を再読み込みしてから開いてください。';
                                  setState(
                                    () => _registrationMessage = message,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(message)),
                                  );
                                  return;
                                }
                                await Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => WorkerBasisPage88(
                                      gateway: widget.basisGateway88!,
                                      workerId: widget.workerId,
                                      month: _monthKey,
                                      onOpenCompany:
                                          widget.onOpenBasisCompany88 == null
                                          ? null
                                          : () => widget.onOpenBasisCompany88!(
                                              _monthKey,
                                            ),
                                    ),
                                  ),
                                );
                                if (mounted) await _load();
                              },
                      ),
                      for (final item in _basis88!.items.where(
                        (i) =>
                            i.group == 'basic_pay' &&
                            (widget.unit == null || i.unit == widget.unit),
                      ))
                        ListTile(
                          dense: true,
                          title: Text(item.catalogName ?? item.name),
                          subtitle: Text('${item.rate}円'),
                          onTap: null,
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    tr(
                      widget.basisGateway88 == null
                          ? '個別手当（この社員だけ）'
                          : '別手当（この社員だけ）',
                    ),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ),
              Flexible(
                fit: widget.embedded ? FlexFit.loose : FlexFit.tight,
                child: PayrollUnitItemEditor(
                  embedded: widget.embedded,
                  controller: widget.editorController,
                  showFooter:
                      !widget.externalFooter &&
                      (widget.individualAllowanceItems == null ||
                          _value!.items.any(
                            (item) =>
                                item.section == widget.section &&
                                item.unit == widget.unit,
                          )),
                  section: widget.section,
                  unit: widget.unit,
                  onValidationSelection: widget.onValidationSelection,
                  key: ValueKey(
                    '${widget.companyId}/${widget.workerId}/${_value!.month}/${_value!.version}/$_monthlyCopyGeneration',
                  ),
                  initialItems: [
                    ..._visibleIndividualItems,
                    ..._value!.items,
                    ..._monthlyCarryDrafts,
                  ],
                  onDraftChanged: _showCurrentRegisteredNames
                      ? widget.onIndividualAllowanceDraftChanged
                      : null,
                  registeredNames: _referenceNames,
                  registeredNameHints: _registeredNameHints,
                  quantityExplanation: widget.individualAllowanceItems == null
                      ? null
                      : (item) =>
                            item.unit == PayrollItemUnit.day &&
                                item.section == PayrollItemSection.earning
                            ? individualAllowanceSlot(item.id) != null ||
                                      item.source == 'selected_allowance_days'
                                  ? '退勤で選択した日数に応じて支給します'
                                  : '出勤日数に応じて支給します'
                            : null,
                  canEdit:
                      _value!.canEdit &&
                      !_saving &&
                      !_hasUncertainSave &&
                      (widget.individualAllowanceItems == null ||
                          widget.canEditIndividualAllowances),
                  enableQuantitySources: true,
                  hiddenItemIds:
                      _basis88?.items
                          .where((i) => i.group == 'basic_pay')
                          .map((i) => i.id)
                          .toSet() ??
                      const {},
                  enableDayBasis:
                      widget.basisGateway88 == null && _value!.supportsDayBasis,
                  enableNightDailyBasis:
                      widget.basisGateway88 == null &&
                      _value!.supportsNightDailyBasis,
                  showDailyReportOption: false,
                  onRegister: _registerItems,
                  onRegisterPrepared: (items) =>
                      _registerItems(items, onlyChangedUnits: true),
                ),
              ),
            ],
          );
    // An empty past month is still a valid place to add a monthly condition.
    // Keep the month selector and editor visible instead of hiding the entry.
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('単位別の支給・控除')),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => showTaskPage<void>(
              context: context,
              builder: (context) => TaskPage(
                title: Text(tr('単位別の支給・控除')),
                content: SingleChildScrollView(
                  child: Text(
                    tr(
                      '支給・控除ごとに時間・日・月の単価を登録します。時間数は対象月に明示入力するか、登録済みの残業・早出・夜間時間を選びます。日単位は実出勤日数で、同じ日の複数現場は1日です。月単位は月1回で日割りしません。名称・単価は変更するまで翌月以降も継続し、毎月の再登録は不要です。追加した単位別条件は選択した月から有効です。元からある個別手当は今月の設定で編集し、翌月以降は継続中の手当として確認します。月別の時間数は翌月へ複製しません。元の保存先は保持し、同じ手当を重複計上しません。未入力の時間数は計算保留になります。確定済み給与は変更しません。会社共通手当は「現在の会社共通手当」、この社員だけの設定は「個別手当」で区別します。共通の変更は「共通設定」から行います。同名でも元のIDと保存先を保ち、共通項目を個別へコピーして重複加算しません。現在の会社共通手当は会社の最新登録名を表示し、給与用の適用条件とは別です。登録変更前の給与用手当は折りたたんで保持します。共通の時間単位手当は対象月の時間数を入力して保存すると給与を再計算します。会社で適用開始月を設定する前は共通項目を給与に加えません。適用対象の会社で適用月の履歴が未登録の場合は給与計算を保留します。会社の編集値と、適用月を登録した給与用の条件は別に管理されます。個別設定の社内共通手当に適用開始月の未登録や開始前の表示がある場合は、その対象月にはまだ加算・控除していません。社内共通手当で給与形態と適用月を確認します。',
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(tr('戻る')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: body,
    );
  }
}

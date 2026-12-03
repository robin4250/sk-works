import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import '../../widgets/duration_wheel134.dart';
import '../../widgets/choice_wheel135.dart';
import '../daily_reports/daily_report_company_allowance_selection.dart';
import 'attendance_management_company_allowances.dart';
import 'attendance_management_repository.dart';
import 'attendance_simple_models134.dart';
import '../people/worker_document_change_route_host.dart';

class SimpleAttendanceBatch134 extends StatefulWidget {
  const SimpleAttendanceBatch134({
    super.key,
    required this.repository,
    required this.workers,
    required this.sites,
    required this.onOpenDetails,
    this.initialDate,
  });
  final AttendanceManagementRepository repository;
  final List<AttendanceManagementOption> workers, sites;
  final void Function(String? workerId, DateTime date) onOpenDetails;
  final DateTime? initialDate;
  @override
  State<SimpleAttendanceBatch134> createState() =>
      _SimpleAttendanceBatch134State();
}

class _SimpleAttendanceBatch134State extends State<SimpleAttendanceBatch134>
    with WidgetsBindingObserver {
  late DateTime _date = DateUtils.dateOnly(
    widget.initialDate ?? DateTime.now(),
  );
  SimpleAttendanceSnapshot134? _snapshot;
  AttendanceManagementAllowanceOptions? _allowances;
  final _members = <String, SimpleAttendanceDraft134>{};
  String? _site, _error;
  bool _loading = true, _busy = false, _uncertain = false, _expired = false;
  int _generation = 0, _routeEpoch = 0;
  final _viewChanges = ValueNotifier<int>(0);
  void _update(VoidCallback change) {
    setState(change);
    _viewChanges.value++;
  }

  StreamSubscription<void>? _auth;
  String _workersKey(List<AttendanceManagementOption> list) => jsonEncode(
    list.map((row) => [row.id, row.name]).toList()
      ..sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b))),
  );
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _auth = widget.repository.simpleAuthChanges134.listen((_) {
      if (!mounted) return;
      _update(() {
        _generation++;
        _routeEpoch++;
        _expired = true;
        _snapshot = null;
        _allowances = null;
        _members.clear();
        _loading = false;
        _busy = false;
        _error = 'ログイン状態が変わりました。勤怠管理を開き直してください。';
      });
    });
    _load();
  }

  @override
  void didUpdateWidget(covariant SimpleAttendanceBatch134 old) {
    super.didUpdateWidget(old);
    if (old.repository != widget.repository ||
        _workersKey(old.workers) != _workersKey(widget.workers) ||
        _workersKey(old.sites) != _workersKey(widget.sites)) {
      _load();
    }
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_auth?.cancel());
    _viewChanges.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || _expired) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _update(() {
        _generation++;
        _routeEpoch++;
        _snapshot = null;
        _allowances = null;
        _members.clear();
        _site = null;
        _loading = false;
        _uncertain = _busy;
        _busy = false;
      });
    } else if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  Future<void> _load() async {
    if (_expired) return;
    final generation = ++_generation;
    _update(() {
      _loading = true;
      _snapshot = null;
      _allowances = null;
      _error = null;
      _site = null;
      _members.clear();
    });
    try {
      final results = await Future.wait<Object>([
        widget.repository.loadSimpleDay134(_date),
        widget.repository.loadCompanyAllowanceOptions(
          widget.workers.map((e) => e.id),
        ),
      ]);
      if (!mounted || generation != _generation || _expired) return;
      final data = results[0] as SimpleAttendanceSnapshot134;
      final allowances = results[1] as AttendanceManagementAllowanceOptions;
      if (data.companyId != allowances.labels.companyId ||
          widget.workers.any(
            (worker) => !allowances.workers.containsKey(worker.id),
          )) {
        throw StateError('共通手当の対象者を確認できません。');
      }
      _update(() {
        _snapshot = data;
        _allowances = allowances;
        _uncertain = false;
      });
    } catch (_) {
      if (mounted && generation == _generation && !_expired) {
        _update(() => _error = '登録済み出勤や手当を読み込めません。再読み込みするか、詳細入力を開いてください。');
      }
    } finally {
      if (mounted && generation == _generation) _update(() => _loading = false);
    }
  }

  bool get _ready =>
      !_loading &&
      !_busy &&
      !_uncertain &&
      !_expired &&
      _snapshot != null &&
      _allowances != null;
  Future<void> _chooseDate(BuildContext dialogOwner) async {
    if (_busy || _expired) return;
    final date = await showDatePicker(
      context: dialogOwner,
      useRootNavigator: false,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null ||
        !mounted ||
        _expired ||
        DateUtils.isSameDay(date, _date)) {
      return;
    }
    _date = DateUtils.dateOnly(date);
    await _load();
  }

  void _select(String id, bool selected) {
    if (!_ready || _snapshot!.existing.containsKey(id)) return;
    _update(() {
      if (selected) {
        _members.putIfAbsent(id, () => SimpleAttendanceDraft134(workerId: id));
      } else {
        _members.remove(id);
      }
    });
  }

  List<AttendanceManagementOption> get _availableWorkers135 => widget.workers
      .where(
        (worker) =>
            worker.id.isNotEmpty &&
            worker.name.trim().isNotEmpty &&
            !_members.containsKey(worker.id) &&
            _snapshot?.existing.containsKey(worker.id) == false &&
            _allowances?.workers.containsKey(worker.id) == true,
      )
      .fold(<AttendanceManagementOption>[], (result, worker) {
        if (!result.any((row) => row.id == worker.id)) result.add(worker);
        return result;
      });

  Future<void> _choose135(BuildContext owner, {required bool addWorker}) async {
    if (!_ready) return;
    final generation = _generation, snapshot = _snapshot, options = _allowances;
    final date = _date;
    final workersKey = _workersKey(widget.workers),
        sitesKey = _workersKey(widget.sites);
    final selectedKey = (_members.keys.toList()..sort()).join('|');
    final choices = addWorker
        ? _availableWorkers135
        : widget.sites
              .where(
                (site) => site.id.isNotEmpty && site.name.trim().isNotEmpty,
              )
              .fold(<AttendanceManagementOption>[], (result, site) {
                if (!result.any((row) => row.id == site.id)) result.add(site);
                return result;
              });
    if (choices.isEmpty) return;
    final result = await showChoiceWheel135(
      owner,
      title: SkoLanguageController.tr(addWorker ? '従業員を追加' : '現場を選ぶ'),
      initialId: !addWorker && choices.any((row) => row.id == _site)
          ? _site
          : null,
      confirmLabel: addWorker
          ? (SkoLanguageController.isEnglish ? 'Add' : '追加')
          : null,
      items: [
        for (final row in choices)
          ChoiceWheelItem135(id: row.id, label: row.name),
      ],
    );
    if (result == null ||
        !mounted ||
        !_ready ||
        generation != _generation ||
        !identical(snapshot, _snapshot) ||
        !identical(options, _allowances) ||
        date != _date ||
        workersKey != _workersKey(widget.workers) ||
        sitesKey != _workersKey(widget.sites) ||
        selectedKey != (_members.keys.toList()..sort()).join('|')) {
      return;
    }
    if (addWorker) {
      if (_availableWorkers135.any((worker) => worker.id == result)) {
        _select(result, true);
      }
    } else if (widget.sites.any((site) => site.id == result)) {
      _update(() => _site = result);
    }
  }

  Future<void> _edit(String worker, BuildContext dialogOwner) async {
    if (!_ready || !_members.containsKey(worker)) return;
    final before = _members[worker]!;
    final result = await showDialog<SimpleAttendanceDraft134>(
      context: dialogOwner,
      useRootNavigator: false,
      builder: (_) => _MemberAdjustment134(
        name: widget.workers.firstWhere((e) => e.id == worker).name,
        initial: before,
        options: _allowances!,
      ),
    );
    if (result != null && mounted && _ready && _members[worker] == before) {
      _update(() => _members[worker] = result);
    }
  }

  String _summary(SimpleAttendanceDraft134 row) {
    final parts = <String>[];
    if (row.overtimeHours > 0) {
      parts.add(
        '${SkoLanguageController.tr('残業')} ${attendanceDurationLabel134(row.overtimeHours)}',
      );
    }
    if (row.earlyHours > 0) {
      parts.add(
        '${SkoLanguageController.tr('早出')} ${attendanceDurationLabel134(row.earlyHours)}',
      );
    }
    parts.addAll(row.allowanceNames);
    return parts.isEmpty
        ? SkoLanguageController.tr('定時（1人工）')
        : parts.join(' / ');
  }

  String _existingSummary(SimpleAttendanceExisting134 value) {
    final parts = <String>[SkoLanguageController.tr(value.reason)];
    if (value.siteId != null) {
      final matches = widget.sites
          .where((site) => site.id == value.siteId)
          .toList();
      if (matches.length == 1) parts.add(matches.single.name);
    }
    if (value.manDays != null) {
      parts.add('${value.manDays} ${SkoLanguageController.tr('人工')}');
    }
    if (value.overtimeHours != null && value.overtimeHours! > 0) {
      parts.add(
        '${SkoLanguageController.tr('残業')} ${attendanceDurationLabel134(value.overtimeHours!)}',
      );
    }
    if (value.earlyHours != null && value.earlyHours! > 0) {
      parts.add(
        '${SkoLanguageController.tr('早出')} ${attendanceDurationLabel134(value.earlyHours!)}',
      );
    }
    if (value.nightHours != null && value.nightHours! > 0) {
      parts.add(
        '${SkoLanguageController.tr('夜間')} ${attendanceDurationLabel134(value.nightHours!)}',
      );
    }
    parts.addAll(value.allowanceNames);
    return parts.join(' / ');
  }

  Future<void> _save(BuildContext dialogOwner) async {
    final before = _snapshot, site = _site;
    if (!_ready ||
        before == null ||
        site == null ||
        _members.isEmpty ||
        before.protectedSites.contains(site)) {
      return;
    }
    final selected = List<SimpleAttendanceDraft134>.of(_members.values);
    final generation = _generation;
    final confirmed = await showDialog<bool>(
      context: dialogOwner,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: Text(SkoLanguageController.tr('この内容で登録しますか？')),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${_date.year}/${_date.month}/${_date.day} ${widget.sites.firstWhere((s) => s.id == site).name}',
                ),
                const SizedBox(height: 12),
                Text(
                  SkoLanguageController.tr('全員1人工です。変更していない人は定時・追加手当なしで登録します。'),
                ),
                const SizedBox(height: 12),
                for (final row in selected)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${widget.workers.firstWhere((w) => w.id == row.workerId).name}\n${_summary(row)}',
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(SkoLanguageController.tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(SkoLanguageController.tr('この内容で登録')),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        !_ready ||
        generation != _generation ||
        _snapshot != before) {
      return;
    }
    _update(() => _busy = true);
    try {
      final count = await widget.repository.applySimpleBatch134(
        before: before,
        siteId: site,
        members: selected,
      );
      if (!mounted || generation != _generation || _expired) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams('{value0}人の出勤を登録しました。', {
              'value0': count,
            }),
          ),
        ),
      );
      await _load();
    } catch (error) {
      if (mounted && generation == _generation && !_expired) {
        _update(() {
          _uncertain = true;
          _error =
              error.toString().contains('attendance_simple_protected_report')
              ? 'この現場にはサイン・確定済みの日報があります。詳細入力から確認してください。'
              : error.toString().contains('attendance_simple_sources_changed')
              ? '別の登録が入りました。再読み込みして登録済みの出勤を確認してください。'
              : '登録結果を確認できません。再読み込みして確認してください。';
        });
      }
    } finally {
      if (mounted && generation == _generation) _update(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ownerRoute = ModalRoute.of(context),
        ownerNavigator = Navigator.of(context);
    return WorkerDocumentChangeRouteHost(
      key: ValueKey(_routeEpoch),
      onClose: () {
        if (!mounted ||
            !ownerNavigator.mounted ||
            ownerRoute?.isCurrent != true ||
            !identical(ModalRoute.of(this.context), ownerRoute) ||
            !identical(Navigator.of(this.context), ownerNavigator) ||
            !ownerNavigator.canPop()) {
          return;
        }
        ownerNavigator.pop();
      },
      builder: (context) => ValueListenableBuilder<int>(
        valueListenable: _viewChanges,
        builder: (context, _, __) => _buildPanel(context),
      ),
    );
  }

  Widget _buildPanel(BuildContext context) {
    SkoLanguageController.watch(context);
    final data = _snapshot;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy || _expired
                          ? null
                          : () => _chooseDate(context),
                      icon: const Icon(Icons.calendar_month),
                      label: Text('${_date.year}/${_date.month}/${_date.day}'),
                    ),
                  ),
                  IconButton(
                    onPressed: _busy || _expired ? null : _load,
                    icon: const Icon(Icons.refresh),
                    tooltip: SkoLanguageController.tr('再読み込み'),
                  ),
                ],
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null) ...[
                Text(SkoLanguageController.tr(_error!)),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => widget.onOpenDetails(null, _date),
                  child: Text(SkoLanguageController.tr('詳細入力を開く')),
                ),
              ],
              if (data != null) ...[
                Text(
                  SkoLanguageController.tr('現場を選ぶ'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                OutlinedButton.icon(
                  key: const ValueKey('simple-site-choice135'),
                  onPressed: _ready
                      ? () => _choose135(context, addWorker: false)
                      : null,
                  icon: const Icon(Icons.location_on_outlined),
                  label: Text(
                    widget.sites
                            .where((site) => site.id == _site)
                            .firstOrNull
                            ?.name ??
                        SkoLanguageController.tr('現場を選ぶ'),
                  ),
                ),
                if (_site != null && data.protectedSites.contains(_site))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      SkoLanguageController.tr(
                        'この現場にはサイン・確定済みの日報があります。詳細入力から確認してください。',
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  SkoLanguageController.tr('出勤する人を選ぶ'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                OutlinedButton.icon(
                  key: const ValueKey('simple-add-worker135'),
                  onPressed: _ready && _availableWorkers135.isNotEmpty
                      ? () => _choose135(context, addWorker: true)
                      : null,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(SkoLanguageController.tr('従業員を追加')),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: !_ready
                          ? null
                          : () => _update(() {
                              for (final worker in _availableWorkers135) {
                                _members.putIfAbsent(
                                  worker.id,
                                  () => SimpleAttendanceDraft134(
                                    workerId: worker.id,
                                  ),
                                );
                              }
                            }),
                      child: Text(SkoLanguageController.tr('全員選択')),
                    ),
                    TextButton(
                      onPressed: !_ready
                          ? null
                          : () => _update(() => _members.clear()),
                      child: Text(SkoLanguageController.tr('解除')),
                    ),
                  ],
                ),
                Text(
                  SkoLanguageController.tr('変更がある人だけ、名前をタップしてください。'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                for (final worker in widget.workers)
                  if (_members.containsKey(worker.id) &&
                      !data.existing.containsKey(worker.id))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Checkbox(
                        value: _members.containsKey(worker.id),
                        onChanged: _ready
                            ? (value) => _select(worker.id, value == true)
                            : null,
                      ),
                      title: TextButton(
                        style: TextButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: !_ready
                            ? null
                            : () => _members.containsKey(worker.id)
                                  ? _edit(worker.id, context)
                                  : _select(worker.id, true),
                        child: Text(worker.name),
                      ),
                      subtitle: _members[worker.id] == null
                          ? null
                          : Text(_summary(_members[worker.id]!)),
                      trailing: IconButton(
                        onPressed: _ready
                            ? () => _edit(worker.id, context)
                            : null,
                        tooltip: SkoLanguageController.tr('残業・手当を編集'),
                        icon: const Icon(Icons.tune),
                      ),
                    ),
                if (data.existing.isNotEmpty) ...[
                  const Divider(),
                  Text(
                    SkoLanguageController.tr('登録済み（変更しません）'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  for (final worker in widget.workers.where(
                    (w) => data.existing.containsKey(w.id),
                  ))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(worker.name),
                      subtitle: Text(
                        _existingSummary(data.existing[worker.id]!),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _busy
                          ? null
                          : () => widget.onOpenDetails(worker.id, _date),
                    ),
                ],
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                    _ready &&
                        _site != null &&
                        _members.isNotEmpty &&
                        !data!.protectedSites.contains(_site)
                    ? () => _save(context)
                    : null,
                icon: const Icon(Icons.check),
                label: Text(
                  SkoLanguageController.trParams('{value0}人の内容を確認して登録', {
                    'value0': _members.length,
                  }),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String attendanceDurationLabel134(double hours) {
  final minutes = hours * 60;
  if ((minutes - minutes.round()).abs() > 0.000001) return '$hours h';
  final total = minutes.round(), h = total ~/ 60, m = total % 60;
  if (h == 0) return SkoLanguageController.trParams('{value0}分', {'value0': m});
  if (m == 0) {
    return SkoLanguageController.trParams('{value0}時間', {'value0': h});
  }
  return SkoLanguageController.trParams('{value0}時間{value1}分', {
    'value0': h,
    'value1': m,
  });
}

class _MemberAdjustment134 extends StatefulWidget {
  const _MemberAdjustment134({
    required this.name,
    required this.initial,
    required this.options,
  });
  final String name;
  final SimpleAttendanceDraft134 initial;
  final AttendanceManagementAllowanceOptions options;
  @override
  State<_MemberAdjustment134> createState() => _MemberAdjustment134State();
}

class _MemberAdjustment134State extends State<_MemberAdjustment134> {
  late SimpleAttendanceDraft134 _value = widget.initial;
  Future<void> _duration(bool early) async {
    final value = await showDurationWheel134(
      context,
      title: SkoLanguageController.trParams('{value0}さんの{value1}時間', {
        'value0': widget.name,
        'value1': SkoLanguageController.tr(early ? '早出' : '残業'),
      }),
      initialHours: early ? _value.earlyHours : _value.overtimeHours,
    );
    if (value != null && mounted) {
      setState(
        () => _value = early
            ? _value.copyWith(earlyHours: value)
            : _value.copyWith(overtimeHours: value),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final eligible =
        widget.options.workers[_value.workerId] ?? const <String>{};
    final items = widget.options.labels.items
        .where(
          (item) =>
              item.selectable &&
              const ['day', 'hour'].contains(item.unit) &&
              eligible.contains('${item.origin}/${item.id}'),
        )
        .toList();
    return AlertDialog(
      title: Text(widget.name),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(SkoLanguageController.tr('残業'))),
                  Flexible(
                    flex: 2,
                    child: TextButton(
                      onPressed: () => _duration(false),
                      child: Text(
                        attendanceDurationLabel134(_value.overtimeHours),
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(child: Text(SkoLanguageController.tr('早出'))),
                  Flexible(
                    flex: 2,
                    child: TextButton(
                      onPressed: () => _duration(true),
                      child: Text(
                        attendanceDurationLabel134(_value.earlyHours),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                SkoLanguageController.tr('手当'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              if (items.isEmpty)
                Text(SkoLanguageController.tr('選択できる手当はありません。'))
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final item in items)
                      FilterChip(
                        label: Text(item.name),
                        selected:
                            _value.allowances?.items.any(
                              (v) => v.key == '${item.origin}/${item.id}',
                            ) ==
                            true,
                        onSelected: (choose) => setState(
                          () => _value = _value.copyWith(
                            allowances: DailyReportCompanyAllowanceSelections([
                              ...?_value.allowances?.items.where(
                                (v) => v.key != '${item.origin}/${item.id}',
                              ),
                              if (choose)
                                DailyReportCompanyAllowanceSelection.registered(
                                  item,
                                ),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(SkoLanguageController.tr('キャンセル')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _value),
          child: Text(SkoLanguageController.tr('反映')),
        ),
      ],
    );
  }
}

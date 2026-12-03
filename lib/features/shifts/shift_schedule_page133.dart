import 'dart:async';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import '../../widgets/horizontal_swipe133.dart';
import 'shift_schedule_repository133.dart';
import 'shift_day_timeline133.dart';

class ShiftSchedulePage133 extends StatefulWidget {
  const ShiftSchedulePage133({
    super.key,
    this.companyId,
    this.initialMonth,
    this.notificationPlanId,
    this.repository,
  });
  final String? companyId, notificationPlanId;
  final DateTime? initialMonth;
  final ShiftScheduleGateway133? repository;
  @override
  State<ShiftSchedulePage133> createState() => _ShiftSchedulePage133State();
}

class _ShiftSchedulePage133State extends State<ShiftSchedulePage133> {
  late final ShiftScheduleGateway133? _repository =
      widget.repository ?? ShiftScheduleRepository133.maybeCreate();
  late DateTime _month = DateTime(
    (widget.initialMonth ?? DateTime.now()).year,
    (widget.initialMonth ?? DateTime.now()).month,
  );
  ShiftScheduleSnapshot133? _data;
  String? _error;
  bool _loading = true;
  int _generation = 0;
  StreamSubscription<void>? _auth;
  @override
  void initState() {
    super.initState();
    _auth = _repository?.authChanges.listen((_) {
      _generation++;
      if (mounted) {
        setState(() {
          _data = null;
          _loading = false;
          _error = 'ログイン状態が変わりました。画面を開き直してください。';
        });
      }
    });
    _load(notification: true);
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_auth?.cancel());
    if (widget.repository == null) _repository?.dispose();
    super.dispose();
  }

  Future<void> _load({bool notification = false}) async {
    final repo = _repository;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _data = null;
      _error = null;
    });
    try {
      if (repo == null) throw StateError('ログインを確認してください。');
      final result = notification && widget.notificationPlanId != null
          ? await repo.target(
              widget.notificationPlanId!,
              company: widget.companyId,
            )
          : await repo.load(_month, company: widget.companyId);
      if (!mounted || generation != _generation) return;
      setState(() {
        _data = result;
        _month = result.month;
        _loading = false;
      });
      if (notification && result.targetDate != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _data == result) _openDay(result.targetDate!);
        });
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _error = 'シフトを読み込めません。利用設定や所属を確認して再読み込みしてください。';
        });
      }
    }
  }

  void _changeMonth(int offset) {
    if (_loading) return;
    _month = DateTime(_month.year, _month.month + offset);
    _load();
  }

  Future<void> _openDay(DateTime day) async {
    final data = _data, repo = _repository;
    if (data == null || repo == null) return;
    final result = await Navigator.push<ShiftScheduleSnapshot133>(
      context,
      MaterialPageRoute(
        builder: (_) => _ShiftScheduleDay133Page(
          day: day,
          snapshot: data,
          repository: repo,
        ),
      ),
    );
    if (mounted &&
        result != null &&
        result.actorId == repo.actorId &&
        _data != null) {
      setState(() => _data = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final data = _data;
    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr('シフト表')),
        actions: [
          IconButton(
            onPressed: _loading ? null : () => _load(),
            icon: const Icon(Icons.refresh),
            tooltip: SkoLanguageController.tr('再読み込み'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _loading ? null : () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                  tooltip: SkoLanguageController.tr('前月'),
                ),
                Flexible(
                  child: Text(
                    SkoLanguageController.trParams('{value0}年{value1}月', {
                      'value0': _month.year,
                      'value1': _month.month,
                    }),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: _loading ? null : () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right),
                  tooltip: SkoLanguageController.tr('翌月'),
                ),
              ],
            ),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(SkoLanguageController.tr(_error!)),
                  ),
                ),
              )
            else if (data != null)
              Expanded(
                child: HorizontalSwipe133(
                  onPrevious: () => _changeMonth(-1),
                  onNext: () => _changeMonth(1),
                  child: ListView.builder(
                    key: ValueKey(shiftDate133(_month)),
                    padding: const EdgeInsets.all(16),
                    itemCount: DateTime(_month.year, _month.month + 1, 0).day,
                    itemBuilder: (context, index) {
                      final date = DateTime(
                        _month.year,
                        _month.month,
                        index + 1,
                      );
                      final plans = data.dayPlans(date);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: InkWell(
                            key: ValueKey('shift-day-${shiftDate133(date)}'),
                            onTap: () => _openDay(date),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${date.month}/${date.day}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right),
                                    ],
                                  ),
                                  if (plans.isEmpty)
                                    Text(
                                      SkoLanguageController.tr('予定なし'),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    )
                                  else
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 4,
                                      children: [
                                        for (final plan in plans)
                                          InkWell(
                                            onTap: plan.memo.trim().isEmpty
                                                ? null
                                                : () => showDialog<void>(
                                                    context: context,
                                                    builder: (context) => AlertDialog(
                                                      title: Text(
                                                        data.workers[plan
                                                            .workerId]!,
                                                      ),
                                                      content:
                                                          SingleChildScrollView(
                                                            child: Text(
                                                              plan.memo,
                                                            ),
                                                          ),
                                                      actions: [
                                                        TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                context,
                                                              ),
                                                          child: Text(
                                                            SkoLanguageController.tr(
                                                              '閉じる',
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 10,
                                                  ),
                                              child: Text(
                                                data.workers[plan.workerId]!,
                                                style: TextStyle(
                                                  color: Theme.of(
                                                    context,
                                                  ).colorScheme.primary,
                                                  decoration:
                                                      plan.memo.trim().isEmpty
                                                      ? null
                                                      : TextDecoration
                                                            .underline,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ShiftScheduleDay133Page extends StatefulWidget {
  const _ShiftScheduleDay133Page({
    required this.day,
    required this.snapshot,
    required this.repository,
  });
  final DateTime day;
  final ShiftScheduleSnapshot133 snapshot;
  final ShiftScheduleGateway133 repository;
  @override
  State<_ShiftScheduleDay133Page> createState() =>
      _ShiftScheduleDay133PageState();
}

class _ShiftScheduleDay133PageState extends State<_ShiftScheduleDay133Page> {
  late ShiftScheduleSnapshot133? _data = widget.snapshot;
  bool _busy = false, _uncertain = false;
  StreamSubscription<void>? _auth;
  String? _error;
  @override
  void initState() {
    super.initState();
    _auth = widget.repository.authChanges.listen((_) {
      if (mounted) setState(() => _data = null);
    });
  }

  @override
  void dispose() {
    unawaited(_auth?.cancel());
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _busy = true);
    try {
      final data = await widget.repository.load(
        widget.snapshot.month,
        company: widget.snapshot.companyId,
      );
      if (mounted) {
        setState(() {
          _data = data;
          _uncertain = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'シフトを読み込めません。利用設定や所属を確認して再読み込みしてください。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit([ShiftPlan133? plan]) async {
    final data = _data;
    if (data == null || !data.canEdit || _busy || _uncertain) return;
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _ShiftPlanEditor133(
        snapshot: data,
        day: widget.day,
        plan: plan,
        repository: widget.repository,
      ),
    );
    if (values == null || !mounted || _data != data) return;
    await _mutate(() => widget.repository.save(data, values));
  }

  Future<void> _remove(ShiftPlan133 plan) async {
    final data = _data;
    if (data == null || !data.canEdit || _busy || _uncertain) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(SkoLanguageController.tr('シフトを削除しますか？')),
        content: Text(data.workers[plan.workerId]!),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(SkoLanguageController.tr('キャンセル')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(SkoLanguageController.tr('削除')),
          ),
        ],
      ),
    );
    if (yes == true && mounted && _data == data) {
      await _mutate(() => widget.repository.remove(data, plan));
    }
  }

  Future<void> _mutate(
    Future<ShiftScheduleSnapshot133> Function() action,
  ) async {
    setState(() => _busy = true);
    try {
      final result = await action();
      if (mounted && _data != null) setState(() => _data = result);
    } catch (_) {
      if (mounted) {
        setState(() {
          _uncertain = true;
          _error = '保存結果を確認できません。再読み込みして確認してください。';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return PopScope<ShiftScheduleSnapshot133>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, _data);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            '${widget.day.month}/${widget.day.day} ${SkoLanguageController.tr('シフト表')}',
          ),
          leading: IconButton(
            onPressed: () => Navigator.pop(context, _data),
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            IconButton(
              onPressed: _busy ? null : _reload,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: data == null
              ? Center(
                  child: Text(
                    SkoLanguageController.tr('ログイン状態が変わりました。画面を開き直してください。'),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null)
                        Text(SkoLanguageController.tr(_error!)),
                      if (_busy) const LinearProgressIndicator(),
                      ShiftDayTimeline133(entries: data.timeline(widget.day)),
                      if (data.canEdit) ...[
                        FilledButton.icon(
                          onPressed: _busy || _uncertain ? null : () => _edit(),
                          icon: const Icon(Icons.add),
                          label: Text(SkoLanguageController.tr('シフトを追加')),
                        ),
                        for (final plan in data.dayPlans(widget.day))
                          ListTile(
                            title: Text(data.workers[plan.workerId]!),
                            subtitle: Text(
                              '${data.sites[plan.siteId]} ${shiftMinuteLabel133(plan.startMinute)}–${shiftMinuteLabel133(plan.endMinute < plan.startMinute ? plan.endMinute + 1440 : plan.endMinute)}',
                            ),
                            trailing: Wrap(
                              children: [
                                IconButton(
                                  onPressed: _busy || _uncertain
                                      ? null
                                      : () => _edit(plan),
                                  icon: const Icon(Icons.edit_outlined),
                                  tooltip: SkoLanguageController.tr('編集'),
                                ),
                                IconButton(
                                  onPressed: _busy || _uncertain
                                      ? null
                                      : () => _remove(plan),
                                  icon: const Icon(Icons.delete_outline),
                                  tooltip: SkoLanguageController.tr('削除'),
                                ),
                              ],
                            ),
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

class _ShiftPlanEditor133 extends StatefulWidget {
  const _ShiftPlanEditor133({
    required this.snapshot,
    required this.day,
    required this.repository,
    this.plan,
  });
  final ShiftScheduleSnapshot133 snapshot;
  final DateTime day;
  final ShiftPlan133? plan;
  final ShiftScheduleGateway133 repository;
  @override
  State<_ShiftPlanEditor133> createState() => _ShiftPlanEditor133State();
}

class _ShiftPlanEditor133State extends State<_ShiftPlanEditor133> {
  late String? _worker = widget.plan?.workerId, _site = widget.plan?.siteId;
  late TimeOfDay _start = TimeOfDay(
        hour: (widget.plan?.startMinute ?? 480) ~/ 60,
        minute: (widget.plan?.startMinute ?? 480) % 60,
      ),
      _end = TimeOfDay(
        hour: (widget.plan?.endMinute ?? 1020) ~/ 60,
        minute: (widget.plan?.endMinute ?? 1020) % 60,
      );
  late final _memo = TextEditingController(text: widget.plan?.memo ?? '');
  String? _error;
  bool _expired = false;
  StreamSubscription<void>? _auth;
  @override
  void initState() {
    super.initState();
    _auth = widget.repository.authChanges.listen((_) {
      if (mounted) setState(() => _expired = true);
    });
  }

  @override
  void dispose() {
    _memo.dispose();
    unawaited(_auth?.cancel());
    super.dispose();
  }

  Future<void> _time(bool start) async {
    final value = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
    );
    if (value != null && mounted && !_expired) {
      setState(() {
        if (start) {
          _start = value;
        } else {
          _end = value;
        }
      });
    }
  }

  void _submit() {
    final start = _start.hour * 60 + _start.minute,
        end = _end.hour * 60 + _end.minute;
    if (_worker == null ||
        _site == null ||
        start == end ||
        _memo.text.runes.length > 2000) {
      setState(() => _error = '従業員・現場・出退勤時間・メモを確認してください。');
      return;
    }
    Navigator.pop(context, {
      'id': widget.plan?.id,
      'revision': widget.plan?.revision ?? 0,
      'worker_id': _worker,
      'site_id': _site,
      'work_date': shiftDate133(widget.day),
      'start_minute': start,
      'end_minute': end,
      'memo': _memo.text,
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      SkoLanguageController.tr(widget.plan == null ? 'シフトを追加' : 'シフトを編集'),
    ),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: _expired
            ? Text(SkoLanguageController.tr('ログイン状態が変わりました。画面を開き直してください。'))
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _worker,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr('従業員'),
                    ),
                    isExpanded: true,
                    items: [
                      for (final entry in widget.snapshot.workers.entries)
                        if (widget.snapshot.activeWorkers.contains(entry.key) ||
                            entry.key == _worker)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                    ],
                    onChanged: (value) => setState(() => _worker = value),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _site,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr('現場'),
                    ),
                    isExpanded: true,
                    items: [
                      for (final entry in widget.snapshot.sites.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) => setState(() => _site = value),
                  ),
                  Wrap(
                    spacing: 12,
                    children: [
                      TextButton(
                        onPressed: () => _time(true),
                        child: Text(
                          '${SkoLanguageController.tr('出勤時間')} ${_start.format(context)}',
                        ),
                      ),
                      TextButton(
                        onPressed: () => _time(false),
                        child: Text(
                          '${SkoLanguageController.tr('退勤時間')} ${_end.format(context)}',
                        ),
                      ),
                    ],
                  ),
                  if (_end.hour * 60 + _end.minute <
                      _start.hour * 60 + _start.minute)
                    Text(SkoLanguageController.tr('退勤は翌日です。')),
                  TextField(
                    controller: _memo,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: 2000,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr('メモ'),
                    ),
                  ),
                  if (_error != null) Text(SkoLanguageController.tr(_error!)),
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
        onPressed: _expired ? null : _submit,
        child: Text(SkoLanguageController.tr('登録')),
      ),
    ],
  );
}

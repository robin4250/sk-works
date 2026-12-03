import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import '../attendance/paid_work_hours_input_card.dart';
import '../attendance/paid_work_hours_report_section.dart';
import '../attendance/paid_work_hours_repository.dart';

String _t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

/// Explicit correction only. Never derives hours, confirms another person's
/// facts, or bypasses the existing source-bound hours repository.
Future<bool> showDailyReportHoursFixup135(
  BuildContext context, {
  required PaidWorkHoursRepository repository,
  required String companyId,
  required String reportId,
  required Map<String, String> workerNames,
  required bool forSupervisor,
  required bool Function() isCurrent,
}) async {
  if (!context.mounted || !isCurrent()) return false;
  final owner = ModalRoute.of(context);
  final navigator = Navigator.of(context);
  final names = Map<String, String>.unmodifiable(workerNames);
  final session = SupabaseBackend.isInitialized
      ? SupabaseBackend.client.auth.currentSession
      : null;
  var invalidated = false;
  var finished = false;
  DialogRoute<bool>? route;
  bool current() =>
      !invalidated &&
      !finished &&
      context.mounted &&
      (owner == null || owner.isActive) &&
      isCurrent() &&
      (!SupabaseBackend.isInitialized ||
          (SupabaseBackend.client.auth.currentSession?.user.id ==
                  session?.user.id &&
              SupabaseBackend.client.auth.currentSession?.accessToken ==
                  session?.accessToken));
  void cancel() {
    invalidated = true;
    final owned = route;
    if (owned != null && owned.isActive && navigator.mounted) {
      // Remove our route only, even if another route is now above it.
      navigator.removeRoute(owned, false);
    }
  }

  final subscription = SupabaseBackend.isInitialized
      ? SupabaseBackend.client.auth.onAuthStateChange.listen((event) {
          if (event.session?.user.id != session?.user.id ||
              event.session?.accessToken != session?.accessToken) {
            cancel();
          }
        })
      : null;
  final timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
    if (!current()) cancel();
  });
  route = DialogRoute<bool>(
    context: context,
    barrierDismissible: false,
    settings: const RouteSettings(name: 'sko-report-hours-fixup135'),
    builder: (_) => _HoursFixup135(
      repository: repository,
      companyId: companyId,
      reportId: reportId,
      workerNames: names,
      forSupervisor: forSupervisor,
      isCurrent: current,
    ),
  );
  try {
    final result = await navigator.push<bool>(route);
    return current() && result == true;
  } finally {
    finished = true;
    timer.cancel();
    await subscription?.cancel();
  }
}

class _HoursFixup135 extends StatefulWidget {
  const _HoursFixup135({
    required this.repository,
    required this.companyId,
    required this.reportId,
    required this.workerNames,
    required this.forSupervisor,
    required this.isCurrent,
  });
  final PaidWorkHoursRepository repository;
  final String companyId, reportId;
  final Map<String, String> workerNames;
  final bool forSupervisor;
  final bool Function() isCurrent;
  @override
  State<_HoursFixup135> createState() => _HoursFixup135State();
}

class _HoursFixup135State extends State<_HoursFixup135> {
  List<PaidWorkHoursSnapshot>? _values;
  String? _error;
  String? _actor;
  DateTime? _date;
  int _generation = 0;
  bool _loading = true;

  bool get _current => mounted && widget.isCurrent();
  bool _problem(PaidWorkHoursSnapshot state) =>
      paidWorkHoursSignatureProblem([
        state,
      ], forSupervisor: widget.forSupervisor) !=
      null;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<List<PaidWorkHoursSnapshot>> _read() async {
    if (!_current) throw StateError('scope changed');
    if (widget.workerNames.isEmpty) throw StateError('empty roster');
    final values = await Future.wait([
      for (final worker in widget.workerNames.keys)
        widget.repository.load(
          companyId: widget.companyId,
          workerId: worker,
          reportId: widget.reportId,
        ),
    ]);
    if (!_current) throw StateError('scope changed');
    final actor = _actor ?? values.first.actorId;
    final date = _date ?? values.first.workDate;
    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      if (value.companyId != widget.companyId ||
          value.reportId != widget.reportId ||
          value.workerId != widget.workerNames.keys.elementAt(i) ||
          value.actorId != actor ||
          value.workDate != date) {
        throw StateError('scope changed');
      }
    }
    _actor = actor;
    _date = date;
    return values;
  }

  Future<void> _load({bool continueSigning = false}) async {
    if (!_current) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await _read();
      if (!mounted || !widget.isCurrent() || generation != _generation) return;
      if (continueSigning && values.every((state) => !_problem(state))) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() => _values = values);
    } catch (_) {
      if (_current && generation == _generation) {
        setState(() {
          _values = null;
          _error = _t(
            '保存状態を確認できません。再読込してください。',
            'Unable to verify saved hours. Reload to check.',
          );
        });
      }
    } finally {
      if (_current && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<PaidWorkHoursSnapshot> _save(
    PaidWorkHoursSnapshot before,
    String text,
  ) async {
    if (!_current || _loading) throw StateError('scope changed');
    final saved = await widget.repository.save(before, text);
    if (!_current ||
        saved.actorId != before.actorId ||
        saved.companyId != before.companyId ||
        saved.reportId != before.reportId ||
        saved.workerId != before.workerId) {
      throw StateError('scope changed');
    }
    return saved;
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final values = _values;
    final problems = values?.where(_problem).toList() ?? const [];
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      scrollable: true,
      title: Text(_t('実勤務時間を確認', 'Check actual working hours')),
      content: SizedBox(
        width: 360,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) Text(_error!),
            if (!_loading && values != null && problems.isEmpty)
              Text(_t('入力を確認できました。', 'The saved hours are ready.')),
            if (!_loading)
              for (final state in problems) ...[
                Text(
                  widget.workerNames[state.workerId]!,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (!state.editable || state.sourceBlocked)
                  Text(_t('本人の確認待ち', 'Waiting for this person to confirm')),
                PaidWorkHoursInputCard(
                  key: ValueKey('hours-fixup-${state.workerId}'),
                  snapshot: state,
                  onSave: (text) => _save(state, text),
                  onSaved: (_) => unawaited(_load()),
                  onReload: () => unawaited(_load()),
                ),
              ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(_t('閉じる', 'Close')),
        ),
        TextButton(
          onPressed: _loading ? null : () => _load(),
          child: Text(_t('再読込', 'Reload')),
        ),
        FilledButton(
          onPressed: !_loading && values != null && problems.isEmpty
              ? () => _load(continueSigning: true)
              : null,
          child: Text(_t('確認してサインへ', 'Confirm and sign')),
        ),
      ],
    );
  }
}

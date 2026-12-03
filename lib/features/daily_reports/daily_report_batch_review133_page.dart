import 'daily_report_batch_repository133.dart';
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session;
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import 'daily_report_month_repository.dart';
import 'daily_report_repository.dart';
import 'daily_report_page.dart';
import 'shared_daily_report_repository.dart';
import 'signature_capture_page.dart';

/// The server still authorizes each report for the current attendance member.
/// One live supervisor signature covers only the explicitly selected review.
bool sameBatchReview133(
  SharedDailyReportContext before,
  SharedDailyReportContext after,
) =>
    before.actorId == after.actorId &&
    before.companyId == after.companyId &&
    before.reportId == after.reportId &&
    before.workDate == after.workDate &&
    before.expectedUpdatedAt != null &&
    before.expectedUpdatedAt == after.expectedUpdatedAt &&
    before.signatureScopeFingerprint != null &&
    before.signatureScopeFingerprint == after.signatureScopeFingerprint &&
    before.canCollectSupervisor &&
    after.canCollectSupervisor;

String batchConfirmedHours133(
  SharedDailyReportContext? context,
  String workerId,
) {
  final matches =
      context?.hoursAnnexInputs
          .where((input) => input['worker_id'] == workerId)
          .toList() ??
      [];
  if (matches.length != 1 ||
      matches.single['confirmed'] != true ||
      matches.single['source_current'] != true)
    return SkoLanguageController.isEnglish ? 'Unconfirmed' : '未確認';
  final hours = matches.single['hours'];
  if (hours is! num || !hours.isFinite || hours < 0 || hours > 24)
    return SkoLanguageController.isEnglish ? 'Unconfirmed' : '未確認';
  return '${hours.toDouble()}h';
}

class _Review133 {
  const _Review133(this.entry, this.report, this.before);
  final DailyReportMonthEntry entry;
  final DailyReportRecord report;
  final SharedDailyReportContext? before;
  bool get ready => before?.canCollectSupervisor == true && !entry.isVisit;
}

class DailyReportBatchReview133Page extends StatefulWidget {
  const DailyReportBatchReview133Page({
    super.key,
    required this.entries,
    required this.repository,
    this.sharedRepository,
  });
  final List<DailyReportMonthEntry> entries;
  final DailyReportMonthRepository repository;
  final SharedDailyReportRepository? sharedRepository;
  @override
  State<DailyReportBatchReview133Page> createState() =>
      _DailyReportBatchReview133PageState();
}

class _DailyReportBatchReview133PageState
    extends State<DailyReportBatchReview133Page> {
  late final _shared =
      widget.sharedRepository ?? SharedDailyReportRepository.maybeCreate();
  late final String _actor = widget.repository.actor;
  late final Session? _session = widget.repository.client.auth.currentSession;
  StreamSubscription<AuthState>? _authChanges;
  bool _sessionInvalid = false;
  MaterialPageRoute<SignatureResult>? _captureRoute;
  late final _batch = DailyReportBatchRepository133(widget.repository.client);
  final _selected = <String>{};
  List<_Review133> _rows = [];
  String? _destination, _error;
  String _foreman = '';
  bool _loading = true, _saving = false;
  int _generation = 0;
  final _completed = <String>{};
  bool _current(int generation) {
    if (!mounted || generation != _generation || _sessionInvalid) return false;
    if (!identical(_session, widget.repository.client.auth.currentSession)) {
      _invalidateSession();
      return false;
    }
    widget.repository.checkActor(_actor);
    return true;
  }

  String _key(DailyReportMonthEntry entry) =>
      '${entry.siteId == null ? 'route' : 'site'}:${entry.siteId ?? entry.routeId}';
  String _date(DateTime date) => '${date.year}/${date.month}/${date.day}';
  String _t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void initState() {
    super.initState();
    final session = _session;
    _authChanges = widget.repository.client.auth.onAuthStateChange.listen((
      state,
    ) {
      if (!mounted || _sessionInvalid) return;
      if (!identical(session, widget.repository.client.auth.currentSession) ||
          state.session?.accessToken != session?.accessToken ||
          state.session?.user.id != _actor)
        _invalidateSession();
    });
    _load();
  }

  void _invalidateSession() {
    if (!mounted || _sessionInvalid) return;
    setState(() {
      _sessionInvalid = true;
      _generation++;
      _rows = [];
      _selected.clear();
      _foreman = '';
      _loading = false;
      _saving = false;
      _error = _t(
        'ログインが変更されました。画面を閉じて開き直してください。',
        'Your session changed. Close and reopen this page.',
      );
    });
    final capture = _captureRoute;
    if (capture?.isCurrent == true) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _generation++;
    _authChanges?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_sessionInvalid ||
        !identical(_session, widget.repository.client.auth.currentSession)) {
      _invalidateSession();
      return;
    }
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      _selected.clear();
    });
    try {
      widget.repository.checkActor(_actor);
      final groups = {
        for (final entry in widget.entries) _key(entry): entry.name,
      };
      _destination ??= groups.keys.firstOrNull;
      final entries =
          widget.entries.where((entry) => _key(entry) == _destination).toList()
            ..sort((a, b) => a.date.compareTo(b.date));
      if (entries
              .map((entry) => '${entry.isVisit}:${entry.id}')
              .toSet()
              .length !=
          entries.length)
        throw StateError('Duplicate report');
      final rows = <_Review133>[];
      String? company;
      for (final entry in entries) {
        if (entry.isVisit) continue;
        final snapshot = await _batch.load(
          reports: entries
              .where((entry) => !entry.isVisit)
              .map((entry) => entry.id)
              .toList(),
          target: entry.id,
          actor: _actor,
        );
        if (!_current(generation)) return;
        final report = snapshot.report, after = snapshot.context;
        if (report.id != entry.id ||
            report.siteId != entry.siteId ||
            report.routeAssignmentId != entry.routeId)
          throw StateError('Report scope changed');
        company ??= report.companyId;
        if (report.companyId != company) throw StateError('Company changed');
        rows.add(_Review133(entry, report, after));
      }
      String foreman = '';
      if (entries.isNotEmpty)
        foreman = await widget.repository.reports.loadResponsibleName(
          siteId: entries.first.siteId,
          routeAssignmentId: entries.first.routeId,
        );
      if (!_current(generation)) return;
      setState(() {
        _rows = rows;
        _foreman = foreman;
        _selected.addAll(
          rows
              .where((row) => row.ready && !_completed.contains(row.entry.id))
              .map((row) => row.entry.id),
        );
      });
    } catch (_) {
      if (mounted && generation == _generation)
        setState(() {
          _rows = [];
          _error = _t(
            '日報を確認できません。再読み込みしてください。',
            'Reports could not be verified. Reload to try again.',
          );
        });
    } finally {
      if (mounted && generation == _generation)
        setState(() => _loading = false);
    }
  }

  String _allowances(DailyReportWorkerDraft worker) => {
    ...?worker.companyAllowanceSelections?.items.map(
      (item) => item.nameSnapshot,
    ),
    ...worker.allowanceLabel
        .split('\n')
        .where((name) => name.trim().isNotEmpty),
  }.join('、');
  String _summary(_Review133 row) => [
    '${_date(row.entry.date)} ${row.entry.name}',
    row.report.workDescription,
    for (final worker in row.report.workers)
      '${worker.workerName} / ${_t('勤務時間', 'Work hours')} ${batchConfirmedHours133(row.before, worker.workerId)} / ${_t('早出', 'Early')} ${worker.earlyHours}h / ${_t('残業', 'Overtime')} ${worker.overtimeHours}h / ${_t('夜間', 'Night')} ${worker.nightHours}h / ${_allowances(worker)}',
  ].join('\n');
  Future<void> _sign() async {
    final shared = _shared;
    if (_saving || _loading || shared == null || _sessionInvalid) return;
    if (!_current(_generation)) return;
    final selected = _rows
        .where(
          (row) =>
              _selected.contains(row.entry.id) &&
              row.ready &&
              !_completed.contains(row.entry.id),
        )
        .toList();
    if (selected.isEmpty) return;
    if (!selected.any(
      (row) =>
          row.before?.sourceClockInId != null ||
          row.before?.canManageAttendance == true,
    )) {
      setState(
        () => _error = _t(
          '選んだ日付のうち、少なくとも1日に出勤しているメンバーがサインをもらってください。',
          'A member who attended at least one selected date must collect the signature.',
        ),
      );
      return;
    }
    final selectedIds = selected.map((row) => row.entry.id).toList();
    final generation = _generation;
    setState(() {
      _saving = true;
      _error = null;
    });
    final saved = <String>[];
    try {
      widget.repository.checkActor(_actor);
      final route = MaterialPageRoute<SignatureResult>(
        builder: (_) => SignatureCapturePage(
          title: _t('まとめて確認・サイン', 'Review and sign reports'),
          initialSignerName: _foreman,
          reviewText: selected.map(_summary).join('\n\n'),
          submitLabel: _t('選択した日報にサイン', 'Sign selected reports'),
        ),
      );
      _captureRoute = route;
      final signature = await Navigator.of(
        context,
      ).push<SignatureResult>(route);
      _captureRoute = null;
      if (!_current(generation) || signature == null) return;
      if (!signature.hasDrawableInk) throw StateError('Missing signature');
      final first = selected.first.entry;
      final foreman = await widget.repository.reports.loadResponsibleName(
        siteId: first.siteId,
        routeAssignmentId: first.routeId,
      );
      if (!_current(generation) || foreman != _foreman)
        throw StateError('Supervisor registration changed');
      // Preflight every selected report before the first write. Every write
      // separately retains the server's original scope/version/facts checks.
      for (final row in selected) {
        final fresh = (await _batch.load(
          reports: selectedIds,
          target: row.entry.id,
          actor: _actor,
        )).context;
        if (!_current(generation) || !sameBatchReview133(row.before!, fresh))
          throw StateError('Review changed');
      }
      for (final row in selected) {
        if (!_current(generation)) return;
        var after = (await _batch.sign(
          reports: selectedIds,
          target: row.entry.id,
          actor: _actor,
          before: row.before!,
          name: signature.signerName,
          signature: {'strokes': signature.toJson()},
        )).context;
        if (!_current(generation) || !after.supervisorSaved)
          throw StateError('Signature result unconfirmed');
        saved.add(row.entry.id);
        _completed.add(row.entry.id);
        if (after.canFinalize &&
            (after.sourceClockInId != null || after.canManageAttendance))
          after = await shared.finalize(before: after);
        if (!_current(generation)) return;
      }
      await _load();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                '${saved.length}件のサインを保存しました。',
                'Saved signatures for ${saved.length} reports.',
              ),
            ),
          ),
        );
    } catch (_) {
      if (mounted && !_sessionInvalid)
        setState(
          () => _error = _t(
            '保存確認済み ${saved.length}件。未確認の分は再読み込みして確認してください。同じサインを自動で再送しません。',
            '${saved.length} signatures confirmed. Reload to check remaining reports. No signature is retried automatically.',
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit(_Review133 row) async {
    if (_saving || _sessionInvalid || !_current(_generation)) return;
    widget.repository.checkActor(_actor);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DailyReportPage(
          initialDate: row.entry.date,
          initialSiteId: row.entry.siteId,
          initialRouteAssignmentId: row.entry.routeId,
          initialReportId: row.entry.id,
          routeVisitContext: row.entry.visitContext,
        ),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final groups = {
      for (final entry in widget.entries) _key(entry): entry.name,
    };
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_t('まとめて確認・サイン', 'Review and sign reports')),
          automaticallyImplyLeading: !_saving,
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: _loading || _saving || _selected.isEmpty
                  ? null
                  : _sign,
              icon: const Icon(Icons.draw_outlined),
              label: Text(
                _t(
                  '選択した${_selected.length}件を確認してサイン',
                  'Review and sign ${_selected.length} selected reports',
                ),
              ),
            ),
          ),
        ),
        body: _sessionInvalid
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_error ?? ''),
                ),
              )
            : _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (groups.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: _destination,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: _t('現場', 'Site')),
                      items: groups.entries
                          .map(
                            (entry) => DropdownMenuItem(
                              value: entry.key,
                              child: Text(entry.value),
                            ),
                          )
                          .toList(),
                      onChanged: _saving
                          ? null
                          : (value) {
                              setState(() => _destination = value);
                              _load();
                            },
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _t(
                        '日付ごとの出勤・早出・残業・手当と作業内容を確認し、職長本人にサインしてもらってください。保存条件がそろった日報は確定します。',
                        'Review attendance, hours, allowances and work for each date. The supervisor signs the selected reports. Reports finalize only when all required conditions are met.',
                      ),
                    ),
                  ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  if (_error != null)
                    TextButton(
                      onPressed: _saving ? null : _load,
                      child: Text(_t('再読み込み', 'Reload')),
                    ),
                  for (final row in _rows)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${_date(row.entry.date)} ${row.entry.name}',
                              ),
                              value: _selected.contains(row.entry.id),
                              onChanged:
                                  _saving ||
                                      !row.ready ||
                                      _completed.contains(row.entry.id)
                                  ? null
                                  : (value) => setState(() {
                                      if (value == true) {
                                        _selected.add(row.entry.id);
                                      } else {
                                        _selected.remove(row.entry.id);
                                      }
                                    }),
                            ),
                            Text(row.report.workDescription),
                            for (final worker in row.report.workers)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Text(
                                  '${worker.workerName}\n${_t('勤務時間', 'Work hours')} ${batchConfirmedHours133(row.before, worker.workerId)}\n${_t('早出', 'Early')} ${worker.earlyHours}h　${_t('残業', 'Overtime')} ${worker.overtimeHours}h　${_t('夜間', 'Night')} ${worker.nightHours}h\n${_t('手当', 'Allowances')}：${_allowances(worker).isEmpty ? _t('なし', 'None') : _allowances(worker)}',
                                ),
                              ),
                            if (!row.ready)
                              Text(
                                row.before?.supervisorSaved == true
                                    ? _t('サイン済み', 'Signed')
                                    : _t(
                                        '勤務実績・本人サインの確認が必要です。「確認・変更」から進めてください。',
                                        'Work details or the reporter signature need review. Open “Review / edit”.',
                                      ),
                              ),
                            TextButton(
                              onPressed: _saving ? null : () => _edit(row),
                              child: Text(_t('確認・変更', 'Review / edit')),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

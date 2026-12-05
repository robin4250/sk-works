import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';

enum WorkSessionReportFailureKind139 {
  sessionChanged,
  unavailable,
  invalidResponse,
  invalidSelection,
  conflict,
  confirmationPending,
  busy,
}

/// Fixed error codes only: never retains backend replies or credentials.
class WorkSessionReportFailure139 implements Exception {
  const WorkSessionReportFailure139(this.kind);
  final WorkSessionReportFailureKind139 kind;
  bool get legacyFallbackAllowed => false;
  @override
  String toString() => 'WorkSessionReportFailure139(${kind.name})';
}

class WorkSessionActor139 {
  const WorkSessionActor139(this.actorId, this.sessionId);
  final String actorId, sessionId;
  bool sameAs(WorkSessionActor139? other) =>
      other != null && actorId == other.actorId && sessionId == other.sessionId;
}

abstract interface class WorkSessionReportGateway139 {
  WorkSessionActor139? get identity;
  Stream<WorkSessionActor139?> get changes;
  Future<Object?> rpc(String name, Map<String, Object?> params);
}

class _SupabaseWorkSessionGateway139 implements WorkSessionReportGateway139 {
  _SupabaseWorkSessionGateway139(this.client);
  final SupabaseClient client;
  static WorkSessionActor139? _identity(Session? session) {
    if (session == null || session.isExpired || session.user.isAnonymous) {
      return null;
    }
    try {
      final parts = session.accessToken.split('.');
      if (parts.length != 3) return null;
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (claims is! Map ||
          claims['role'] != 'authenticated' ||
          claims['sub'] != session.user.id ||
          claims['is_anonymous'] == true ||
          !_uuid(claims['session_id'])) {
        return null;
      }
      return WorkSessionActor139(
        session.user.id,
        claims['session_id'] as String,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  WorkSessionActor139? get identity => _identity(client.auth.currentSession);
  @override
  Stream<WorkSessionActor139?> get changes => client.auth.onAuthStateChange.map(
    (event) => event.event == AuthChangeEvent.signedOut
        ? null
        : _identity(event.session),
  );
  @override
  Future<Object?> rpc(String name, Map<String, Object?> params) async =>
      await client.rpc(name, params: params);
}

class WorkSessionSource139 {
  const WorkSessionSource139._({
    required this.sourceClockInId,
    required this.clockOutId,
    required this.workerId,
    required this.workerName,
    required this.actualStart,
    required this.actualEnd,
    required this.occurrence,
    required this.reportId,
    required this.declaredWorkCategory,
    required this.inputKind,
  });
  final String sourceClockInId, workerId, workerName;
  final String? clockOutId;
  final DateTime actualStart;
  final DateTime? actualEnd;
  bool get isClosed => clockOutId != null && actualEnd != null;
  final int occurrence;
  final String? reportId;
  final String? declaredWorkCategory, inputKind;
  String get sourceId => sourceClockInId;
}

class WorkSessionCandidates139 {
  WorkSessionCandidates139._({
    required this.actorId,
    required this.companyId,
    required this.workerId,
    required this.anchorSourceId,
    required this.workDate,
    required this.workCategory,
    required this.siteId,
    required this.routeAssignmentId,
    required this.destinationName,
    required this.candidateScope,
    required this.currentReportId,
    required this.currentSessionId,
    required this.canEdit,
    required this.reportUpdatedAt,
    required this.expectedSignatureScope,
    required List<String> currentSourceIds,
    required List<WorkSessionSource139> sources,
    required this.isLegacy,
  }) : currentSourceIds = List.unmodifiable(currentSourceIds),
       sources = List.unmodifiable(sources);
  final String actorId, companyId, workerId, anchorSourceId;
  final DateTime workDate;
  final String workCategory, destinationName;
  final String? siteId, routeAssignmentId, currentReportId, currentSessionId;
  final String candidateScope;
  final List<String> currentSourceIds;
  final List<WorkSessionSource139> sources;
  final bool isLegacy, canEdit;
  final DateTime? reportUpdatedAt;
  final String? expectedSignatureScope;
  List<WorkSessionSource139> get candidates => sources;
}

class PreparedWorkSessionReport139 {
  PreparedWorkSessionReport139._({
    required this.reportId,
    required this.sessionId,
    required this.reportUpdatedAt,
    required this.signatureScope,
    required this.actorId,
    required this.companyId,
    required Map<String, String> sourceWorkers,
    required List<String> sourceIds,
  }) : sourceIds = List.unmodifiable(sourceIds),
       sourceWorkers = Map.unmodifiable(sourceWorkers);
  final String reportId, sessionId, signatureScope, actorId, companyId;
  final Map<String, String> sourceWorkers;
  final DateTime reportUpdatedAt;
  final List<String> sourceIds;
}

class _DraftIntent139 {
  _DraftIntent139(this.context, this.workDescription, this.workers)
    : requestId = _requestId();
  final PreparedWorkSessionReport139 context;
  final String workDescription, requestId;
  final List<Map<String, Object?>> workers;
}

class _PrepareIntent139 {
  _PrepareIntent139(this.candidates, this.ids) : requestId = _requestId();
  final String requestId;
  final WorkSessionCandidates139 candidates;
  final List<String> ids;
  bool sameAs(_PrepareIntent139 other) =>
      candidates.anchorSourceId == other.candidates.anchorSourceId &&
      candidates.companyId == other.candidates.companyId &&
      candidates.candidateScope == other.candidates.candidateScope &&
      candidates.currentReportId == other.candidates.currentReportId &&
      candidates.reportUpdatedAt == other.candidates.reportUpdatedAt &&
      candidates.expectedSignatureScope ==
          other.candidates.expectedSignatureScope &&
      jsonEncode(ids) == jsonEncode(other.ids);
}

/// Binds this picker/prepare flow to one SDK actor + SID for its entire lifetime.
/// The server remains authoritative for membership, source claims and signing.
class WorkSessionReportRepository139 {
  WorkSessionReportRepository139(this.gateway) : _identity = gateway.identity {
    _subscription = gateway.changes.listen(
      (value) {
        if (_identity?.sameAs(value) != true ||
            _identity?.sameAs(gateway.identity) != true) {
          _invalidated = true;
        }
      },
      onError: (Object _) => _invalidated = true,
      onDone: () => _invalidated = true,
    );
  }
  factory WorkSessionReportRepository139.fromClient(SupabaseClient client) =>
      WorkSessionReportRepository139(_SupabaseWorkSessionGateway139(client));
  static WorkSessionReportRepository139? maybeCreate() =>
      SupabaseBackend.isInitialized && SupabaseBackendConfig.isConfigured
      ? WorkSessionReportRepository139.fromClient(SupabaseBackend.client)
      : null;

  final WorkSessionReportGateway139 gateway;
  final WorkSessionActor139? _identity;
  late final StreamSubscription<WorkSessionActor139?> _subscription;
  bool _invalidated = false, _disposed = false, _busy = false;
  _PrepareIntent139? _pending;
  final _issued = <WorkSessionCandidates139>{};
  final _prepared = <PreparedWorkSessionReport139>{};
  final _rebindings =
      <PreparedWorkSessionReport139, PreparedWorkSessionReport139>{};
  _DraftIntent139? _pendingDraft;
  bool get draftConfirmationPending => _pendingDraft != null;
  bool get confirmationPending => _pending != null;
  bool get isCurrent139 =>
      !_disposed &&
      !_invalidated &&
      _identity?.sameAs(gateway.identity) == true;
  Future<void> ensureCurrent139() => _check();

  Future<void> _check() async {
    if (_disposed ||
        _invalidated ||
        _identity?.sameAs(gateway.identity) != true) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.sessionChanged,
      );
    }
    // SDK broadcasts can queue an A→B→A event; currentSession alone misses it.
    await Future<void>.delayed(Duration.zero);
    if (_disposed ||
        _invalidated ||
        _identity?.sameAs(gateway.identity) != true) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.sessionChanged,
      );
    }
  }

  Future<Object?> _call(String name, Map<String, Object?> params) async {
    await _check();
    final result = await gateway.rpc(name, params);
    await _check();
    return result;
  }

  Future<WorkSessionCandidates139> loadCandidates(String anchorSourceId) async {
    if (_busy) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.busy,
      );
    }
    _id(anchorSourceId);
    _busy = true;
    try {
      final raw = await _call('read_work_session_report_candidates139', {
        'p_source_clock_in_id': anchorSourceId,
      });
      final result = _parseCandidates(raw, anchorSourceId);
      _issued.add(result);
      return result;
    } on WorkSessionReportFailure139 {
      rethrow;
    } catch (_) {
      await _check();
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.unavailable,
      );
    } finally {
      _busy = false;
    }
  }

  Future<PreparedWorkSessionReport139> prepare(
    WorkSessionCandidates139 candidates, {
    required Iterable<String> selectedSourceIds,
  }) async {
    if (_busy) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.busy,
      );
    }
    await _check();
    if (_pendingDraft != null) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    }
    if (_busy) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.busy,
      );
    }
    final ids = selectedSourceIds.toList()..sort();
    final known = {
      for (final source in candidates.sources) source.sourceId: source,
    };
    final workers = <String>{};
    if (!_issued.contains(candidates) ||
        candidates.isLegacy ||
        candidates.actorId != _identity!.actorId ||
        ids.isEmpty ||
        ids.length > 100 ||
        ids.toSet().length != ids.length ||
        !ids.contains(candidates.anchorSourceId) ||
        (!candidates.canEdit &&
            jsonEncode(ids) !=
                jsonEncode([...candidates.currentSourceIds]..sort())) ||
        ids.any(
          (id) =>
              known[id]?.reportId != null &&
              known[id]?.reportId != candidates.currentReportId,
        ) ||
        ids.any(
          (id) => !known.containsKey(id) || !workers.add(known[id]!.workerId),
        )) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.invalidSelection,
      );
    }
    final intent = _PrepareIntent139(candidates, List.unmodifiable(ids));
    if (_pending != null && !_pending!.sameAs(intent)) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    }
    _pending ??= intent;
    _busy = true;
    try {
      final active = _pending!;
      final raw = await _call('prepare_work_session_report139', {
        'p_source_clock_in_id': candidates.anchorSourceId,
        'p_selected_source_ids': ids,
        'p_expected_candidate_scope': candidates.candidateScope,
        'p_expected_report_updated_at': candidates.reportUpdatedAt
            ?.toUtc()
            .toIso8601String(),
        'p_expected_signature_scope': candidates.expectedSignatureScope,
        'p_request_id': active.requestId,
      });
      final value = _parsePrepared(raw, active);
      _pending = null;
      _prepared.removeWhere((c) => c.reportId == value.reportId);
      _prepared.add(value);
      return value;
    } on WorkSessionReportFailure139 {
      rethrow;
    } on PostgrestException catch (error) {
      await _check();
      if (['PT409', 'P0001', '40001', '23505'].contains(error.code)) {
        _pending = null;
        throw const WorkSessionReportFailure139(
          WorkSessionReportFailureKind139.conflict,
        );
      }
      if ([
        '22023',
        '42501',
        '55000',
        'PGRST202',
        '42883',
      ].contains(error.code)) {
        _pending = null;
        throw WorkSessionReportFailure139(
          error.code == '22023'
              ? WorkSessionReportFailureKind139.invalidSelection
              : WorkSessionReportFailureKind139.unavailable,
        );
      }
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    } catch (_) {
      await _check();
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    } finally {
      _busy = false;
    }
  }

  /// Opens an already bound report without issuing another prepare write.
  Future<PreparedWorkSessionReport139> resumeExisting(
    WorkSessionCandidates139 c,
  ) async {
    await _check();
    if (!_issued.contains(c) ||
        c.isLegacy ||
        c.currentReportId == null ||
        c.currentSessionId == null ||
        c.reportUpdatedAt == null ||
        c.expectedSignatureScope == null ||
        c.currentSourceIds.isEmpty) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.invalidSelection,
      );
    }
    if (_pending != null || _pendingDraft != null) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    }
    final map = {
      for (final s in c.sources)
        if (c.currentSourceIds.contains(s.sourceId)) s.sourceId: s.workerId,
    };
    if (map.length != c.currentSourceIds.length ||
        map.values.toSet().length != map.length) {
      _bad();
    }
    final ids = [...c.currentSourceIds]..sort();
    final result = PreparedWorkSessionReport139._(
      reportId: c.currentReportId!,
      sessionId: c.currentSessionId!,
      reportUpdatedAt: c.reportUpdatedAt!,
      signatureScope: c.expectedSignatureScope!,
      actorId: c.actorId,
      companyId: c.companyId,
      sourceWorkers: map,
      sourceIds: ids,
    );
    _prepared.removeWhere((v) => v.reportId == result.reportId);
    _prepared.add(result);
    return result;
  }

  Future<PreparedWorkSessionReport139> retryPendingPrepare() {
    final pending = _pending;
    if (pending == null) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.invalidSelection,
      );
    }
    return prepare(pending.candidates, selectedSourceIds: pending.ids);
  }

  WorkSessionCandidates139 _parseCandidates(Object? raw, String anchor) {
    final row = _row(raw);
    if (row['schema'] != 1 ||
        row['actor_id'] != _identity?.actorId ||
        row['source_clock_in_id'] != anchor) {
      _bad();
    }
    final mode = row['mode'];
    if (mode != 'session' && mode != 'legacy') {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.unavailable,
      );
    }
    final company = _id(row['company_id']);
    final worker = _id(row['worker_id']);
    final day = _day(row['work_date']);
    final category = _category(row['work_category']);
    final site = _optionalId(row['site_id']),
        route = _optionalId(row['route_assignment_id']);
    if ((site == null) == (route == null)) _bad();
    final scope = row['candidate_scope'];
    if (scope is! String || !RegExp(r'^[0-9a-f]{64}$').hasMatch(scope)) _bad();
    final current = _optionalId(row['current_report_id']);
    final currentSession = _optionalId(row['current_session_id']);
    if (mode == 'session' && ((current == null) != (currentSession == null))) {
      _bad();
    }
    final existing = _ids(row['current_source_ids']);
    if (current == null && existing.isNotEmpty ||
        current != null && !existing.contains(anchor)) {
      _bad();
    }
    final list = row['candidates'];
    if (list is! List || list.isEmpty || list.length > 100) _bad();
    final ids = <String>{}, ends = <String>{};
    final sources = <WorkSessionSource139>[];
    for (final item in list) {
      final s = _row(item);
      if (_id(s['company_id']) != company ||
          _day(s['work_date']) != day ||
          _category(s['work_category']) != category ||
          _optionalId(s['site_id']) != site ||
          _optionalId(s['route_assignment_id']) != route) {
        _bad();
      }
      final id = _id(s['source_clock_in_id']),
          end = _optionalId(s['clock_out_id']);
      if (id == end || !ids.add(id) || (end != null && !ends.add(end))) _bad();
      final startAt = _instant(s['confirmed_at']);
      final endAt = s['clock_out_at'] == null
          ? null
          : _instant(s['clock_out_at']);
      if ((end == null) != (endAt == null) ||
          (endAt != null && !endAt.isAfter(startAt))) {
        _bad();
      }
      final declared = s['declared_work_category'];
      final inputKind = s['input_kind'];
      if (declared != null &&
          (!const [
                'day',
                'night',
                'holiday',
                'holiday_night',
              ].contains(declared) ||
              (const ['night', 'holiday_night'].contains(declared)
                      ? 'night'
                      : 'day') !=
                  category)) {
        _bad();
      }
      if (inputKind != null &&
          !const ['self_declared', 'realtime_capture'].contains(inputKind)) {
        _bad();
      }
      if (inputKind == 'self_declared' && declared == null ||
          inputKind == 'realtime_capture' && declared != null) {
        _bad();
      }
      final occurrence = s['shift_occurrence'];
      final name = s['worker_name'];
      if (occurrence is! int ||
          occurrence < 1 ||
          name is! String ||
          name.trim().isEmpty) {
        _bad();
      }
      sources.add(
        WorkSessionSource139._(
          sourceClockInId: id,
          clockOutId: end,
          workerId: _id(s['worker_id']),
          workerName: name,
          actualStart: startAt,
          actualEnd: endAt,
          occurrence: occurrence,
          reportId: _optionalId(s['report_id']),
          declaredWorkCategory: declared as String?,
          inputKind: inputKind as String?,
        ),
      );
    }
    if (ids.intersection(ends).isNotEmpty ||
        !ids.contains(anchor) ||
        sources.singleWhere((s) => s.sourceId == anchor).workerId != worker ||
        !sources.singleWhere((s) => s.sourceId == anchor).isClosed ||
        existing.any((id) => !ids.contains(id))) {
      _bad();
    }
    if (row['can_edit'] is! bool) _bad();
    final stamp = row['report_updated_at'] == null
        ? null
        : _instant(row['report_updated_at']);
    final signatureScope = row['expected_signature_scope'];
    if (signatureScope != null &&
        (signatureScope is! String ||
            !RegExp(r'^[0-9a-f]{64}$').hasMatch(signatureScope))) {
      _bad();
    }
    if (mode == 'session' &&
        current != null &&
        (stamp == null || signatureScope == null)) {
      _bad();
    }
    return WorkSessionCandidates139._(
      actorId: _identity!.actorId,
      companyId: company,
      workerId: worker,
      anchorSourceId: anchor,
      workDate: day,
      workCategory: category,
      siteId: site,
      routeAssignmentId: route,
      destinationName: row['destination_name'] is String
          ? row['destination_name'] as String
          : '',
      candidateScope: scope,
      currentReportId: current,
      currentSessionId: currentSession,
      currentSourceIds: existing,
      sources: sources,
      isLegacy: mode == 'legacy',
      canEdit: row['can_edit'] as bool,
      reportUpdatedAt: stamp,
      expectedSignatureScope: signatureScope as String?,
    );
  }

  PreparedWorkSessionReport139 _parsePrepared(
    Object? raw,
    _PrepareIntent139 intent,
  ) {
    final r = _row(raw), c = intent.candidates;
    if (r['request_id'] != intent.requestId ||
        r['schema'] != 1 ||
        r['prepared'] != true ||
        r['actor_id'] != _identity?.actorId ||
        r['company_id'] != c.companyId ||
        r['worker_id'] != c.workerId ||
        r['source_clock_in_id'] != c.anchorSourceId ||
        _day(r['work_date']) != c.workDate ||
        _category(r['work_category']) != c.workCategory ||
        _optionalId(r['site_id']) != c.siteId ||
        _optionalId(r['route_assignment_id']) != c.routeAssignmentId ||
        r['candidate_scope'] != c.candidateScope) {
      _bad();
    }
    final ids = _ids(r['selected_source_ids'])..sort();
    if (jsonEncode(ids) != jsonEncode(intent.ids)) _bad();
    final report = _id(r['report_id']);
    if (c.currentReportId != null && report != c.currentReportId) _bad();
    return PreparedWorkSessionReport139._(
      reportId: report,
      sessionId: _id(r['session_id']),
      reportUpdatedAt: _instant(r['report_updated_at']),
      signatureScope: _hash(r['signature_scope']),
      actorId: c.actorId,
      companyId: c.companyId,
      sourceWorkers: {
        for (final source in c.sources)
          if (ids.contains(source.sourceId)) source.sourceId: source.workerId,
      },
      sourceIds: ids,
    );
  }

  /// Rebinds only CAS metadata from an already read server report context.
  /// Source membership stays immutable; the write RPC rechecks both values.
  Future<PreparedWorkSessionReport139> rebindCas139(
    PreparedWorkSessionReport139 context, {
    required DateTime reportUpdatedAt,
    required String signatureScope,
  }) async {
    await _check();
    final original = context;
    while (_rebindings.containsKey(context)) {
      context = _rebindings[context]!;
    }
    if (_busy) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.busy,
      );
    }
    if (!_prepared.contains(context) || context.actorId != _identity!.actorId) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.invalidSelection,
      );
    }
    _hash(signatureScope);
    if (_pending != null || _pendingDraft != null) {
      if (_pending == null &&
          identical(_pendingDraft?.context, context) &&
          reportUpdatedAt == context.reportUpdatedAt &&
          signatureScope == context.signatureScope) {
        return context;
      }
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    }
    if (reportUpdatedAt == context.reportUpdatedAt &&
        signatureScope == context.signatureScope) {
      return context;
    }
    final updated = PreparedWorkSessionReport139._(
      reportId: context.reportId,
      sessionId: context.sessionId,
      reportUpdatedAt: reportUpdatedAt.toUtc(),
      signatureScope: signatureScope,
      actorId: context.actorId,
      companyId: context.companyId,
      sourceWorkers: context.sourceWorkers,
      sourceIds: context.sourceIds,
    );
    _rebindings[original] = updated;
    if (!identical(original, context)) _rebindings[context] = updated;
    _prepared.remove(context);
    _prepared.add(updated);
    return updated;
  }

  Future<PreparedWorkSessionReport139> saveDraft139(
    PreparedWorkSessionReport139 context, {
    required String workDescription,
    required List<Map<String, Object?>> workers,
  }) async {
    if (_busy) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.busy,
      );
    }
    await _check();
    if (_busy) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.busy,
      );
    }
    if (_pending != null) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    }
    if (!_prepared.contains(context) || context.actorId != _identity!.actorId) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.invalidSelection,
      );
    }
    late final List<Map<String, Object?>> payload;
    try {
      payload = (jsonDecode(jsonEncode(workers)) as List)
          .map((v) => Map<String, Object?>.from(v as Map))
          .toList();
    } catch (_) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.invalidSelection,
      );
    }
    final workerIds = payload.map((w) => w['worker_id']).toList();
    final expected = context.sourceWorkers.values.toSet();
    if (workerIds.length != expected.length ||
        workerIds.toSet().length != workerIds.length ||
        workerIds.any((id) => !expected.contains(id))) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.invalidSelection,
      );
    }
    payload.sort(
      (a, b) => (a['worker_id'] as String).compareTo(b['worker_id'] as String),
    );
    final previous = _pendingDraft;
    if (previous != null &&
        (!identical(previous.context, context) ||
            previous.workDescription != workDescription ||
            jsonEncode(previous.workers) != jsonEncode(payload))) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    }
    _pendingDraft ??= _DraftIntent139(context, workDescription, payload);
    return _saveDraft(_pendingDraft!);
  }

  Future<PreparedWorkSessionReport139> retryPendingSaveDraft() {
    final intent = _pendingDraft;
    if (intent == null) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.invalidSelection,
      );
    }
    if (_busy) {
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.busy,
      );
    }
    return _saveDraft(intent);
  }

  Future<PreparedWorkSessionReport139> _saveDraft(
    _DraftIntent139 intent,
  ) async {
    _busy = true;
    final c = intent.context;
    try {
      final raw = await _call('save_work_session_report_draft139', {
        'p_request_id': intent.requestId,
        'p_report_id': c.reportId,
        'p_source_clock_in_ids': c.sourceIds,
        'p_expected_updated_at': c.reportUpdatedAt.toUtc().toIso8601String(),
        'p_expected_signature_scope': c.signatureScope,
        'p_work_description': intent.workDescription,
        'p_workers': intent.workers,
      });
      final r = _row(raw);
      final ids = _ids(r['selected_source_ids'])..sort();
      if (r['schema'] != 1 ||
          r['saved'] != true ||
          r['request_id'] != intent.requestId ||
          r['actor_id'] != c.actorId ||
          r['company_id'] != c.companyId ||
          r['report_id'] != c.reportId ||
          jsonEncode(ids) != jsonEncode(c.sourceIds)) {
        _bad();
      }
      final stamp = _instant(r['report_updated_at']);

      final updated = PreparedWorkSessionReport139._(
        reportId: c.reportId,
        sessionId: c.sessionId,
        reportUpdatedAt: stamp,
        signatureScope: _hash(r['signature_scope']),
        actorId: c.actorId,
        companyId: c.companyId,
        sourceWorkers: c.sourceWorkers,
        sourceIds: ids,
      );
      _pendingDraft = null;
      _prepared.remove(c);
      _prepared.add(updated);
      return updated;
    } on WorkSessionReportFailure139 {
      rethrow;
    } on PostgrestException catch (error) {
      await _check();
      if (['PT409', 'P0001', '40001', '23505'].contains(error.code)) {
        _pendingDraft = null;
        throw const WorkSessionReportFailure139(
          WorkSessionReportFailureKind139.conflict,
        );
      }
      if ([
        '22023',
        '42501',
        '55000',
        'PGRST202',
        '42883',
      ].contains(error.code)) {
        _pendingDraft = null;
        throw WorkSessionReportFailure139(
          error.code == '22023'
              ? WorkSessionReportFailureKind139.invalidSelection
              : WorkSessionReportFailureKind139.unavailable,
        );
      }
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    } catch (_) {
      await _check();
      throw const WorkSessionReportFailure139(
        WorkSessionReportFailureKind139.confirmationPending,
      );
    } finally {
      _busy = false;
    }
  }

  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
  }
}

Never _bad() => throw const WorkSessionReportFailure139(
  WorkSessionReportFailureKind139.invalidResponse,
);
Map<String, dynamic> _row(Object? value) {
  if (value is! Map || value.keys.any((k) => k is! String)) _bad();
  return Map<String, dynamic>.from(value);
}

bool _uuid(Object? v) =>
    v is String &&
    RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    ).hasMatch(v);
String _id(Object? value) {
  if (!_uuid(value)) _bad();
  return value as String;
}

String? _optionalId(Object? value) => value == null ? null : _id(value);
List<String> _ids(Object? value) {
  if (value is! List || value.length > 100) _bad();
  final result = value.map(_id).toList();
  if (result.toSet().length != result.length) _bad();
  return result;
}

String _category(Object? value) {
  if (value != 'day' && value != 'night') _bad();
  return value as String;
}

DateTime _day(Object? value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    _bad();
  }
  final d = DateTime.tryParse(value);
  if (d == null || d.toIso8601String().substring(0, 10) != value) _bad();
  return d;
}

DateTime _instant(Object? value) {
  if (value is! String || !RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(value)) {
    _bad();
  }
  final d = DateTime.tryParse(value);
  if (d == null) _bad();
  return d.toUtc();
}

String _requestId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

String _hash(Object? value) {
  if (value is! String || !RegExp(r'^[0-9a-f]{64}$').hasMatch(value)) _bad();
  return value;
}

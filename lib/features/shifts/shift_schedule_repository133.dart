import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import 'shift_day_timeline133.dart';

String shiftDate133(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class ShiftPlan133 {
  const ShiftPlan133({
    required this.id,
    required this.workerId,
    required this.siteId,
    required this.day,
    required this.startMinute,
    required this.endMinute,
    required this.memo,
    required this.revision,
  });
  final String id, workerId, siteId, memo;
  final DateTime day;
  final int startMinute, endMinute, revision;
  Map<String, Object?> toJson() => {
    'id': id,
    'worker_id': workerId,
    'site_id': siteId,
    'work_date': shiftDate133(day),
    'start_minute': startMinute,
    'end_minute': endMinute,
    'memo': memo,
    'revision': revision,
  };
}

class ShiftScheduleSnapshot133 {
  const ShiftScheduleSnapshot133({
    required this.companyId,
    required this.actorId,
    required this.month,
    required this.canEdit,
    required this.workers,
    required this.activeWorkers,
    required this.sites,
    required this.plans,
    required this.ownWorkers,
    required this.actualDays,
    this.targetDate,
  });
  final String companyId, actorId;
  final DateTime month;
  final bool canEdit;
  final Map<String, String> workers, sites;
  final Set<String> activeWorkers, ownWorkers, actualDays;
  final List<ShiftPlan133> plans;
  final DateTime? targetDate;
  List<ShiftPlan133> dayPlans(DateTime date) =>
      plans.where((e) => shiftDate133(e.day) == shiftDate133(date)).toList();
  bool hasActual(ShiftPlan133 plan) =>
      actualDays.contains('${plan.workerId}/${shiftDate133(plan.day)}');
  List<ShiftDayTimelineEntry133> timeline(DateTime date) => dayPlans(date)
      .map(
        (p) => ShiftDayTimelineEntry133(
          workerId: p.workerId,
          workerName: workers[p.workerId]!,
          siteId: p.siteId,
          siteName: sites[p.siteId]!,
          startMinute: p.startMinute,
          endMinute: p.endMinute,
          memo: p.memo,
        ),
      )
      .toList();

  static ShiftScheduleSnapshot133 parse(
    Object? raw, {
    required String actor,
    DateTime? expectedMonth,
    String? company,
  }) {
    if (raw is! Map ||
        raw['version'] != 133 ||
        raw['actor_id'] != actor ||
        raw['can_edit'] is! bool ||
        raw['company_id'] is! String ||
        company != null && raw['company_id'] != company) {
      throw const FormatException('Invalid shift scope');
    }
    DateTime date(Object? value) {
      if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
        throw const FormatException('Invalid shift date');
      }
      final d = DateTime.tryParse(value);
      if (d == null || shiftDate133(d) != value) {
        throw const FormatException('Invalid shift date');
      }
      return d;
    }

    final month = date(raw['month']);
    if (month.day != 1 ||
        expectedMonth != null &&
            (month.year != expectedMonth.year ||
                month.month != expectedMonth.month)) {
      throw const FormatException('Shift month changed');
    }
    final active = <String>{};
    Map<String, String> options(String key) {
      if (raw[key] is! List) {
        throw const FormatException('Missing shift options');
      }
      final result = <String, String>{};
      for (final row in raw[key] as List) {
        if (row is! Map ||
            row['id'] is! String ||
            row['name'] is! String ||
            result.containsKey(row['id'])) {
          throw const FormatException('Invalid shift options');
        }
        result[row['id']] = row['name'];
        if (key == 'workers' && row['active'] == true) active.add(row['id']);
      }
      return Map.unmodifiable(result);
    }

    final workers = options('workers'), sites = options('sites');
    if (raw['plans'] is! List ||
        raw['actual_days'] is! List ||
        raw['own_worker_ids'] is! List) {
      throw const FormatException('Missing shift rows');
    }
    final own = <String>{};
    for (final id in raw['own_worker_ids'] as List) {
      if (id is! String || !workers.containsKey(id)) {
        throw const FormatException('Invalid own worker');
      }
      own.add(id);
    }
    final ids = <String>{}, plans = <ShiftPlan133>[];
    for (final row in raw['plans'] as List) {
      if (row is! Map ||
          row['id'] is! String ||
          !ids.add(row['id']) ||
          !workers.containsKey(row['worker_id']) ||
          !sites.containsKey(row['site_id']) ||
          row['memo'] is! String ||
          row['revision'] is! int ||
          row['revision'] < 1 ||
          row['start_minute'] is! int ||
          row['end_minute'] is! int) {
        throw const FormatException('Invalid shift row');
      }
      final day = date(row['work_date']);
      final start = row['start_minute'] as int, end = row['end_minute'] as int;
      if (day.year != month.year ||
          day.month != month.month ||
          start < 0 ||
          start >= 1440 ||
          end < 0 ||
          end >= 1440 ||
          start == end) {
        throw const FormatException('Invalid shift time');
      }
      plans.add(
        ShiftPlan133(
          id: row['id'],
          workerId: row['worker_id'],
          siteId: row['site_id'],
          day: day,
          startMinute: start,
          endMinute: end,
          memo: row['memo'],
          revision: row['revision'],
        ),
      );
    }
    final actual = <String>{};
    for (final row in raw['actual_days'] as List) {
      if (row is! Map || row['worker_id'] is! String) {
        throw const FormatException('Invalid actual day');
      }
      final day = date(row['work_date']);
      if (day.year != month.year || day.month != month.month) {
        throw const FormatException('Invalid actual month');
      }
      actual.add('${row['worker_id']}/${shiftDate133(day)}');
    }
    return ShiftScheduleSnapshot133(
      companyId: raw['company_id'],
      actorId: actor,
      month: month,
      canEdit: raw['can_edit'],
      workers: workers,
      activeWorkers: Set.unmodifiable(active),
      sites: sites,
      plans: List.unmodifiable(plans),
      ownWorkers: Set.unmodifiable(own),
      actualDays: Set.unmodifiable(actual),
      targetDate: raw['target_date'] == null ? null : date(raw['target_date']),
    );
  }
}

abstract class ShiftScheduleGateway133 {
  String? get actorId;
  Stream<void> get authChanges;
  Future<ShiftScheduleSnapshot133> load(DateTime month, {String? company});
  Future<ShiftScheduleSnapshot133> target(String id, {String? company});
  Future<ShiftScheduleSnapshot133> save(
    ShiftScheduleSnapshot133 before,
    Map<String, Object?> values,
  );
  Future<ShiftScheduleSnapshot133> remove(
    ShiftScheduleSnapshot133 before,
    ShiftPlan133 plan,
  );
  void dispose();
}

class ShiftScheduleRepository133 implements ShiftScheduleGateway133 {
  ShiftScheduleRepository133(this.client) {
    final initial = client.auth.currentSession;
    var initialReplayPending = true;
    _auth = client.auth.onAuthStateChange.listen(
      (event) {
        final sameInitialReplay =
            initialReplayPending &&
            event.event == AuthChangeEvent.initialSession &&
            initial != null &&
            event.session?.accessToken == initial.accessToken &&
            event.session?.user.id == initial.user.id &&
            client.auth.currentSession?.accessToken == initial.accessToken;
        initialReplayPending = false;
        if (sameInitialReplay) return;
        _generation++;
        _changes.add(null);
      },
      onError: (Object error) {
        _authUnavailable = true;
        _generation++;
        _changes.add(null);
      },
      onDone: () {
        _authUnavailable = true;
        _generation++;
        if (!_disposed) _changes.add(null);
      },
    );
  }
  final SupabaseClient client;
  final _changes = StreamController<void>.broadcast();
  late final StreamSubscription<AuthState> _auth;
  int _generation = 0;
  bool _disposed = false;
  bool _authUnavailable = false;
  static ShiftScheduleRepository133? maybeCreate() =>
      SupabaseBackend.isInitialized
      ? ShiftScheduleRepository133(SupabaseBackend.client)
      : null;
  @override
  String? get actorId => client.auth.currentSession?.user.id;
  @override
  Stream<void> get authChanges => _changes.stream;
  @override
  void dispose() {
    _disposed = true;
    _generation++;
    unawaited(_auth.cancel());
    unawaited(_changes.close());
  }

  Future<ShiftScheduleSnapshot133> _call(
    String action,
    DateTime? month,
    String? company,
    Map<String, Object?> data,
  ) async {
    final session = client.auth.currentSession;
    final generation = _generation;
    if (_disposed ||
        _authUnavailable ||
        session == null ||
        session.isExpired ||
        session.user.isAnonymous) {
      throw StateError('ログインを確認してください。');
    }
    final result = await client
        .rpc(
          'shift_schedule133',
          params: {
            'p_action': action,
            'p_company': company,
            'p_month': month == null
                ? null
                : shiftDate133(DateTime(month.year, month.month)),
            'p_data': data,
          },
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_disposed ||
        _generation != generation ||
        !identical(session, client.auth.currentSession)) {
      throw StateError('ログイン状態が変わりました。画面を開き直してください。');
    }
    return ShiftScheduleSnapshot133.parse(
      result,
      actor: session.user.id,
      expectedMonth: action == 'target' ? null : month,
      company: company,
    );
  }

  @override
  Future<ShiftScheduleSnapshot133> load(DateTime month, {String? company}) =>
      _call('month', month, company, const {});
  @override
  Future<ShiftScheduleSnapshot133> target(String id, {String? company}) =>
      _call('target', null, company, {'id': id});
  @override
  Future<ShiftScheduleSnapshot133> save(
    ShiftScheduleSnapshot133 before,
    Map<String, Object?> values,
  ) {
    if (!before.canEdit || before.actorId != actorId) {
      throw StateError('シフトを編集できません。');
    }
    return _call('save', before.month, before.companyId, values);
  }

  @override
  Future<ShiftScheduleSnapshot133> remove(
    ShiftScheduleSnapshot133 before,
    ShiftPlan133 plan,
  ) {
    if (!before.canEdit || before.actorId != actorId) {
      throw StateError('シフトを編集できません。');
    }
    return _call('delete', before.month, before.companyId, {
      'id': plan.id,
      'revision': plan.revision,
    });
  }
}

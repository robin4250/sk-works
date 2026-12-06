import '../auth/secondary_reset_session_guard.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';

class TodayAttendanceRecord {
  const TodayAttendanceRecord({
    required this.workerId,
    required this.workerName,
    required this.affiliation,
    required this.partnerCompanyName,
    required this.siteName,
    required this.lastEventType,
    required this.lastConfirmedAt,
    required this.clockInAt,
    required this.clockOutAt,
    this.workDetails = const [],
  });

  final String workerId;
  final String workerName;
  final String affiliation;
  final String? partnerCompanyName;
  final String? siteName;
  final String? lastEventType;
  final DateTime? lastConfirmedAt;
  final DateTime? clockInAt;
  final DateTime? clockOutAt;
  final List<Map<String, dynamic>> workDetails;

  bool get isPartner => affiliation == 'partner_company';
  bool get isWorking => lastEventType == 'clock_in';

  String get companyLabel =>
      isPartner && partnerCompanyName?.trim().isNotEmpty == true
      ? partnerCompanyName!.trim()
      : (isPartner ? '下請け' : '自社');
}

class TodayAttendanceHistoryDay {
  const TodayAttendanceHistoryDay({required this.date, required this.records});

  final DateTime date;
  final List<TodayAttendanceRecord> records;

  List<TodayAttendanceRecord> get ownCompany =>
      records.where((record) => !record.isPartner).toList(growable: false);

  List<TodayAttendanceRecord> get subcontractors =>
      records.where((record) => record.isPartner).toList(growable: false);
}

class TodayAttendanceSnapshot {
  const TodayAttendanceSnapshot({
    required this.records,
    required this.history,
    required this.loadedAt,
  });

  final List<TodayAttendanceRecord> records;
  final List<TodayAttendanceHistoryDay> history;
  final DateTime loadedAt;

  List<TodayAttendanceRecord> get ownCompany =>
      records.where((record) => !record.isPartner).toList(growable: false);

  List<TodayAttendanceRecord> get subcontractors =>
      records.where((record) => record.isPartner).toList(growable: false);
}

class TodayAttendanceRepository {
  TodayAttendanceRepository._(this._client);
  TodayAttendanceRepository.forTesting(this._client);

  final SupabaseClient _client;

  static TodayAttendanceRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return TodayAttendanceRepository._(client);
  }

  Future<String> _companyId() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('SKOへのログインが必要です。');
    final rows = await _client
        .from('company_members')
        .select('company_id')
        .eq('user_id', user.id)
        .isFilter('employment_ended_at', null)
        .limit(2);
    if (rows.length != 1) throw StateError('現在の所属会社を確認してください。');
    return rows.first['company_id'] as String;
  }

  Future<List<Map<String, dynamic>>> loadWorkDetails(
    String workerId,
    DateTime day,
  ) async {
    final guard = SecondaryResetSessionGuard(
      currentSession: () => _client.auth.currentSession,
      changes: _client.auth.onAuthStateChange,
    );
    try {
      await guard.checkAfterQueuedEvents();
      final company = await _companyId();
      final date =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      final rows = await _client
          .from('attendance_entries')
          .select(
            'id,work_date,work_category,base_man_days,regular_hours,overtime_hours,early_hours,night_hours,allowance_names,allowance_amount,sites(name)',
          )
          .eq('company_id', company)
          .eq('worker_id', workerId)
          .eq('work_date', date)
          .order('id');
      await guard.checkAfterQueuedEvents();
      return rows.map((x) => Map<String, dynamic>.from(x)).toList();
    } finally {
      await guard.close();
    }
  }

  Future<TodayAttendanceSnapshot> loadViewerToday142(String companyId) async {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) throw StateError('ログインが必要です');
    final raw = await _client
        .rpc('viewer_today_attendance142', params: {'p_company_id': companyId})
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (_client.auth.currentSession?.accessToken != session.accessToken ||
        raw is! Map ||
        raw['contract_version'] != 142 ||
        raw['company_id'] != companyId ||
        raw['actor_id'] != session.user.id ||
        raw['records'] is! List) {
      throw StateError('本日の出勤を確認できません。再読み込みしてください。');
    }
    DateTime? stamp(Object? value) =>
        value == null ? null : DateTime.parse(value as String).toLocal();
    final records = (raw['records'] as List)
        .map((value) {
          final row = Map<String, dynamic>.from(value as Map);
          return TodayAttendanceRecord(
            workerId: row['worker_id'] as String,
            workerName: row['worker_name'] as String,
            affiliation: row['affiliation'] as String,
            partnerCompanyName: row['partner_company_name'] as String?,
            siteName: row['site_name'] as String?,
            lastEventType: row['last_event_type'] as String?,
            lastConfirmedAt: stamp(row['last_confirmed_at']),
            clockInAt: stamp(row['clock_in_at']),
            clockOutAt: stamp(row['clock_out_at']),
          );
        })
        .toList(growable: false);
    return TodayAttendanceSnapshot(
      records: records,
      history: const [],
      loadedAt: DateTime.now(),
    );
  }

  Future<TodayAttendanceSnapshot> loadToday() async {
    final guard = SecondaryResetSessionGuard(
      currentSession: () => _client.auth.currentSession,
      changes: _client.auth.onAuthStateChange,
    );
    try {
      await guard.checkAfterQueuedEvents();
      final companyId = await _companyId();
      final now = DateTime.now();
      final localStart = DateTime(now.year, now.month, now.day);
      final localEnd = localStart.add(const Duration(days: 1));

      final rows = await _client
          .from('attendance_verifications')
          .select(
            'id, worker_id, site_id, event_type, confirmed_at, '
            'workers!attendance_verifications_worker_id_fkey('
            'id, name, affiliation, partner_company_id, '
            'partner_companies!workers_partner_company_id_fkey(name)), '
            'sites!attendance_verifications_site_id_fkey(id, name)',
          )
          .eq('company_id', companyId)
          .gte('confirmed_at', localStart.toUtc().toIso8601String())
          .lt('confirmed_at', localEnd.toUtc().toIso8601String())
          .order('confirmed_at');

      final byWorker = <String, _TodayDraft>{};

      for (final raw in rows) {
        final row = Map<String, dynamic>.from(raw);
        final worker = row['workers'];
        if (worker is! Map) continue;

        final workerId = row['worker_id']?.toString() ?? '';
        if (workerId.isEmpty) continue;

        final draft = byWorker.putIfAbsent(
          workerId,
          () => _TodayDraft(
            workerId: workerId,
            workerName: worker['name']?.toString().trim().isNotEmpty == true
                ? worker['name'].toString().trim()
                : '名前未登録',
            affiliation: worker['affiliation']?.toString() ?? 'employee',
            partnerCompanyName: _partnerName(worker['partner_companies']),
          ),
        );

        final site = row['sites'];
        if (site is Map && site['name']?.toString().trim().isNotEmpty == true) {
          draft.siteName = site['name'].toString().trim();
        }

        final confirmed = DateTime.tryParse(
          row['confirmed_at']?.toString() ?? '',
        )?.toLocal();
        if (confirmed == null) continue;

        final eventType = row['event_type']?.toString();
        if (eventType == 'clock_in') {
          draft.clockInAt ??= confirmed;
        } else if (eventType == 'clock_out') {
          draft.clockOutAt = confirmed;
        }

        if (draft.lastConfirmedAt == null ||
            confirmed.isAfter(draft.lastConfirmedAt!)) {
          draft.lastConfirmedAt = confirmed;
          draft.lastEventType = eventType;
        }
      }

      final records = byWorker.values.map((draft) => draft.toRecord()).toList()
        ..sort((a, b) {
          final at =
              a.lastConfirmedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bt =
              b.lastConfirmedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bt.compareTo(at);
        });

      final history = await _loadHistory(companyId, localStart, guard);
      await guard.checkAfterQueuedEvents();
      return TodayAttendanceSnapshot(
        records: records,
        history: history,
        loadedAt: DateTime.now(),
      );
    } finally {
      await guard.close();
    }
  }

  Future<List<TodayAttendanceHistoryDay>> _loadHistory(
    String companyId,
    DateTime todayStart,
    SecondaryResetSessionGuard guard,
  ) async {
    final historyStart = DateTime(todayStart.year, todayStart.month - 2, 1);
    String dateKey(DateTime date) =>
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final historyReadAt = DateTime.now().toUtc();
    final rows = <Map<String, dynamic>>[];
    for (var from = 0; ; from += 500) {
      await guard.checkAfterQueuedEvents();
      final page = await _client
          .from('attendance_verifications')
          .select(
            'id, worker_id, site_id, event_type, confirmed_at, work_date, source_clock_in_id, '
            'workers!attendance_verifications_worker_id_fkey('
            'id, name, affiliation, partner_company_id, '
            'partner_companies!workers_partner_company_id_fkey(name)), '
            'sites!attendance_verifications_site_id_fkey(id, name)',
          )
          .eq('company_id', companyId)
          .gte('work_date', dateKey(historyStart))
          .lt('work_date', dateKey(todayStart))
          .lte('confirmed_at', historyReadAt.toIso8601String())
          .order('confirmed_at', ascending: true)
          .order('id', ascending: true)
          .range(from, from + 499);
      await guard.checkAfterQueuedEvents();
      rows.addAll(page.map((row) => Map<String, dynamic>.from(row)));
      if (page.length < 500) break;
    }

    final draftsByDay = <DateTime, Map<String, _TodayDraft>>{};
    for (final raw in rows) {
      final row = Map<String, dynamic>.from(raw);
      final worker = row['workers'];
      if (worker is! Map) continue;

      final workerId = row['worker_id']?.toString() ?? '';
      if (workerId.isEmpty) continue;

      final confirmed = DateTime.tryParse(
        row['confirmed_at']?.toString() ?? '',
      )?.toLocal();
      if (confirmed == null) continue;

      // A night checkout can be recorded today for yesterday's work date.
      // Do not infer a different work day from the event's wall-clock date.
      final savedDate = row['work_date'];
      final parsedDate = savedDate is String
          ? DateTime.tryParse(savedDate)
          : null;
      if (parsedDate == null || savedDate != dateKey(parsedDate)) continue;
      final day = DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
      final byWorker = draftsByDay.putIfAbsent(
        day,
        () => <String, _TodayDraft>{},
      );
      final draft = byWorker.putIfAbsent(
        workerId,
        () => _TodayDraft(
          workerId: workerId,
          workerName: worker['name']?.toString().trim().isNotEmpty == true
              ? worker['name'].toString().trim()
              : '名前未登録',
          affiliation: worker['affiliation']?.toString() ?? 'employee',
          partnerCompanyName: _partnerName(worker['partner_companies']),
        ),
      );

      final site = row['sites'];
      if (site is Map && site['name']?.toString().trim().isNotEmpty == true) {
        draft.siteName = site['name'].toString().trim();
      }

      final eventType = row['event_type']?.toString();
      if (eventType == 'clock_in') {
        if (draft.clockInAt == null || confirmed.isBefore(draft.clockInAt!)) {
          draft.clockInAt = confirmed;
        }
      } else if (eventType == 'clock_out') {
        if (draft.clockOutAt == null || confirmed.isAfter(draft.clockOutAt!)) {
          draft.clockOutAt = confirmed;
        }
      }

      if (draft.lastConfirmedAt == null ||
          confirmed.isAfter(draft.lastConfirmedAt!)) {
        draft.lastConfirmedAt = confirmed;
        draft.lastEventType = eventType;
      }
    }

    // Older imports and confirmed reports may have no phone punch events.
    // Project those saved entries directly; never synthesize punch records.
    final entryRows = <Map<String, dynamic>>[];
    for (var from = 0; ; from += 500) {
      await guard.checkAfterQueuedEvents();
      final page = await _client
          .from('attendance_entries')
          .select(
            'id,worker_id,work_date,work_category,base_man_days,regular_hours,'
            'overtime_hours,early_hours,night_hours,allowance_names,allowance_amount,'
            'workers!attendance_entries_worker_id_fkey(id,name,affiliation,'
            'partner_companies!workers_partner_company_id_fkey(name)),'
            'sites!attendance_entries_site_id_fkey(name)',
          )
          .eq('company_id', companyId)
          .gte('work_date', dateKey(historyStart))
          .lt('work_date', dateKey(todayStart))
          .order('work_date')
          .order('id')
          .range(from, from + 499);
      await guard.checkAfterQueuedEvents();
      entryRows.addAll(page.map((row) => Map<String, dynamic>.from(row)));
      if (page.length < 500) break;
    }
    for (final row in entryRows) {
      final worker = row['workers'];
      final date = DateTime.tryParse(row['work_date']?.toString() ?? '');
      if (worker is! Map || date == null) continue;
      final workerId = row['worker_id']?.toString() ?? '';
      if (workerId.isEmpty) continue;
      final byWorker = draftsByDay.putIfAbsent(date, () => {});
      final draft = byWorker.putIfAbsent(
        workerId,
        () => _TodayDraft(
          workerId: workerId,
          workerName: worker['name']?.toString() ?? '名前未登録',
          affiliation: worker['affiliation']?.toString() ?? 'employee',
          partnerCompanyName: _partnerName(worker['partner_companies']),
        ),
      );
      final site = row['sites'];
      if (site is Map && site['name'] is String) {
        final name = site['name'] as String;
        if (draft.siteName == null) {
          draft.siteName = name;
        } else if (!draft.siteName!.split('／').contains(name)) {
          draft.siteName = '${draft.siteName}／$name';
        }
      }
      draft.workDetails.add(row);
    }

    return [
      for (
        var offset = 1;
        offset <= todayStart.difference(historyStart).inDays;
        offset++
      )
        () {
          final date = todayStart.subtract(Duration(days: offset));
          final key = DateTime(date.year, date.month, date.day);
          final records =
              (draftsByDay[key]?.values
                          .map((draft) => draft.toRecord())
                          .toList(growable: false) ??
                      const <TodayAttendanceRecord>[])
                  .toList()
                ..sort((a, b) {
                  final at =
                      a.lastConfirmedAt ??
                      DateTime.fromMillisecondsSinceEpoch(0);
                  final bt =
                      b.lastConfirmedAt ??
                      DateTime.fromMillisecondsSinceEpoch(0);
                  return bt.compareTo(at);
                });
          return TodayAttendanceHistoryDay(date: key, records: records);
        }(),
    ];
  }

  String? _partnerName(Object? value) {
    if (value is Map) {
      final text = value['name']?.toString().trim() ?? '';
      return text.isEmpty ? null : text;
    }
    return null;
  }
}

class _TodayDraft {
  _TodayDraft({
    required this.workerId,
    required this.workerName,
    required this.affiliation,
    required this.partnerCompanyName,
  });

  final String workerId;
  final String workerName;
  final String affiliation;
  final String? partnerCompanyName;
  String? siteName;
  String? lastEventType;
  DateTime? lastConfirmedAt;
  DateTime? clockInAt;
  DateTime? clockOutAt;
  final List<Map<String, dynamic>> workDetails = [];

  TodayAttendanceRecord toRecord() => TodayAttendanceRecord(
    workerId: workerId,
    workerName: workerName,
    affiliation: affiliation,
    partnerCompanyName: partnerCompanyName,
    siteName: siteName,
    lastEventType: lastEventType,
    lastConfirmedAt: lastConfirmedAt,
    clockInAt: clockInAt,
    clockOutAt: clockOutAt,
    workDetails: List.unmodifiable(workDetails),
  );
}

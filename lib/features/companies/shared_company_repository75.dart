import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import '../auth/secondary_reset_session_guard.dart';

typedef SharedCompanyJson = Map<String, dynamic>;
const sharedSettingsKeys75 = {
  'enabled',
  'send_attendance',
  'receive_attendance',
  'send_workers',
  'receive_workers',
  'worker_ids',
  'site_ids',
};
SharedCompanyJson _map(Object? v, Set<String> keys) {
  if (v is! Map || v.keys.any((k) => k is! String || !keys.contains(k))) {
    throw StateError('共有データの形式を確認できません。');
  }
  return Map<String, dynamic>.from(v);
}

String _text(Object? v) {
  if (v is! String || v.length > 500) throw StateError('共有データを確認できません。');
  return v;
}

bool _bool(Object? v) {
  if (v is! bool) throw StateError('共有設定を確認できません。');
  return v;
}

List<String> _ids(Object? v) {
  if (v is! List ||
      v.any((x) => x is! String || x.isEmpty) ||
      v.toSet().length != v.length) {
    throw StateError('共有対象を確認できません。');
  }
  return List<String>.unmodifiable(v.cast<String>());
}

List<SharedCompanyJson> _rows(Object? v, Set<String> keys) {
  if (v is! List) throw StateError('共有一覧を確認できません。');
  return [for (final r in v) _map(r, keys)];
}

class SharedCompanySettings75 {
  const SharedCompanySettings75({
    this.enabled = false,
    this.sendAttendance = false,
    this.receiveAttendance = false,
    this.sendWorkers = false,
    this.receiveWorkers = false,
    this.workerIds = const [],
    this.siteIds = const [],
  });
  final bool enabled,
      sendAttendance,
      receiveAttendance,
      sendWorkers,
      receiveWorkers;
  final List<String> workerIds, siteIds;
  factory SharedCompanySettings75.parse(Object? raw) {
    final m = _map(raw, sharedSettingsKeys75);
    return SharedCompanySettings75(
      enabled: _bool(m['enabled']),
      sendAttendance: _bool(m['send_attendance']),
      receiveAttendance: _bool(m['receive_attendance']),
      sendWorkers: _bool(m['send_workers']),
      receiveWorkers: _bool(m['receive_workers']),
      workerIds: _ids(m['worker_ids']),
      siteIds: _ids(m['site_ids']),
    );
  }
  SharedCompanyJson get json => {
    'enabled': enabled,
    'send_attendance': sendAttendance,
    'receive_attendance': receiveAttendance,
    'send_workers': sendWorkers,
    'receive_workers': receiveWorkers,
    'worker_ids': workerIds,
    'site_ids': siteIds,
  };
}

class SharedCompanyLink75 {
  SharedCompanyLink75(SharedCompanyJson m)
    : id = _text(m['id']),
      otherCompanyId = _text(m['other_company_id']),
      name = _text(m['company_name']),
      status = _text(m['status']),
      incoming = _bool(m['incoming']),
      startDate = _text(m['start_date']),
      localTradeId = m['local_trade_company_id'] == null
          ? null
          : _text(m['local_trade_company_id']),
      effectiveStartDate = m['effective_start_date'] == null
          ? null
          : _text(m['effective_start_date']),
      revision = m['revision'] is int
          ? m['revision'] as int
          : throw StateError('版を確認できません。'),
      settings = SharedCompanySettings75.parse(m['local_settings']),
      remoteEnabled = _bool(m['remote_enabled']) {
    if (!{
          'pending',
          'accepted',
          'rejected',
          'cancelled',
          'disconnected',
        }.contains(status) ||
        revision < 1 ||
        DateTime.tryParse(startDate) == null) {
      throw StateError('共有状態を確認できません。');
    }
  }
  final String id, otherCompanyId, name, status, startDate;
  final String? effectiveStartDate, localTradeId;
  bool matchesContact(String contactId, String linkedCompanyId) =>
      linkedCompanyId.isNotEmpty
      ? linkedCompanyId == otherCompanyId
      : localTradeId != null && localTradeId == contactId;
  final bool incoming, remoteEnabled;
  final int revision;
  final SharedCompanySettings75 settings;
}

class SharedCompanyWorkspace75 {
  SharedCompanyWorkspace75(
    this.companyId,
    this.actorId,
    this.canManage,
    this.directoryEnabled,
    this.links,
    this.workers,
    this.sites,
  );
  final String companyId, actorId;
  final bool canManage, directoryEnabled;
  final List<SharedCompanyLink75> links;
  final List<SharedCompanyJson> workers, sites;
  int get connectedCount => links.where((x) => x.status == 'accepted').length;
}

class SharedCompanyView75 {
  SharedCompanyView75(
    this.enabled,
    this.attendanceAllowed,
    this.workersAllowed,
    this.attendance,
    this.workers,
    this.sourceName,
    this.month,
    this.truncated,
  );
  final bool enabled, attendanceAllowed, workersAllowed, truncated;
  final List<SharedCompanyJson> attendance, workers;
  final String sourceName, month;
}

/// Separate from TradeCompanyRecord: shared company IDs never enter financial lists.
class SharedCompanyRepository75 {
  SharedCompanyRepository75(this.client, {String? companyId})
    : _companyId = companyId,
      _identity = SecondaryResetSessionGuard.identityOf(
        client.auth.currentSession,
      );
  final SupabaseClient client;
  String? _companyId;
  final String? _identity;
  SharedCompanyWorkspace75? _last;
  Set<String> _searchIds = {};
  static SharedCompanyRepository75? maybeCreate({String? companyId}) =>
      !SupabaseBackend.isInitialized ||
          SupabaseBackend.client.auth.currentUser == null
      ? null
      : SharedCompanyRepository75(SupabaseBackend.client, companyId: companyId);
  void _current() {
    if (_identity == null ||
        SecondaryResetSessionGuard.identityOf(client.auth.currentSession) !=
            _identity) {
      throw StateError('ログイン状態が変わりました。開き直してください。');
    }
  }

  Future<T> _scoped<T>(Future<T> Function(String) action) async {
    _current();
    final guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
    );
    try {
      await guard.checkAfterQueuedEvents();
      if (_companyId == null) {
        final rows = await client
            .from('company_members')
            .select('company_id,role')
            .eq('user_id', client.auth.currentUser!.id)
            .isFilter('employment_ended_at', null);
        await guard.checkAfterQueuedEvents();
        if (rows.length != 1 ||
            !{'owner', 'admin'}.contains(rows.single['role'])) {
          throw StateError('共有会社は自社の管理者だけが開けます。');
        }
        _companyId = _text(rows.single['company_id']);
      }
      final value = await action(_companyId!);
      await guard.checkAfterQueuedEvents();
      _current();
      return value;
    } finally {
      await guard.close();
    }
  }

  Future<dynamic> _rpc(String name, SharedCompanyJson params) => client
      .rpc(name, params: params)
      .setHeader(
        'Authorization',
        'Bearer ${client.auth.currentSession!.accessToken}',
      )
      .timeout(const Duration(seconds: 20));
  Future<SharedCompanyWorkspace75> workspace() => _scoped((cid) async {
    final m =
        _map(await _rpc('shared_company_workspace75', {'p_company_id': cid}), {
          'company_id',
          'actor_id',
          'can_manage',
          'directory_enabled',
          'links',
          'workers',
          'sites',
          'contract_version',
        });
    if (m['company_id'] != cid ||
        m['actor_id'] != client.auth.currentUser!.id) {
      throw StateError('共有会社の対象が変わりました。');
    }
    final links = _rows(m['links'], {
      'id',
      'other_company_id',
      'company_name',
      'status',
      'incoming',
      'start_date',
      'revision',
      'local_settings',
      'remote_enabled',
      'local_trade_company_id',
      'effective_start_date',
    }).map(SharedCompanyLink75.new).toList();
    final workers = _rows(m['workers'], {'id', 'name'}),
        sites = _rows(m['sites'], {'id', 'name'});
    for (final row in [...workers, ...sites]) {
      _text(row['id']);
      _text(row['name']);
    }
    if (links.map((x) => x.id).toSet().length != links.length ||
        links.any((x) => x.otherCompanyId == cid)) {
      throw StateError('共有会社の一覧を確認できません。');
    }
    return _last = SharedCompanyWorkspace75(
      cid,
      _text(m['actor_id']),
      _bool(m['can_manage']),
      _bool(m['directory_enabled']),
      links,
      workers,
      sites,
    );
  });
  Future<List<SharedCompanyJson>> search(String query) => _scoped((cid) async {
    if (_last?.directoryEnabled != true || query.trim().length < 2) {
      throw StateError('会社検索をONにし、2文字以上で検索してください。');
    }
    final rows = _rows(
      await _rpc('shared_company_search75', {
        'p_company_id': cid,
        'p_query': query.trim(),
      }),
      {'company_id', 'company_name', 'corporate_number'},
    );
    for (final row in rows) {
      _text(row['company_id']);
      _text(row['company_name']);
      if (row['company_id'] == cid) throw StateError('自社は選べません。');
    }
    _searchIds = rows.map((x) => x['company_id'] as String).toSet();
    return rows;
  });
  void _manage() {
    if (_last?.canManage != true) throw StateError('共有設定の管理権限がありません。');
  }

  Future<void> setDirectoryEnabled(bool value) => _scoped((cid) async {
    _manage();
    await _rpc('set_shared_company_directory_enabled75', {
      'p_company_id': cid,
      'p_enabled': value,
    });
  });
  Future<void> request(
    String other,
    DateTime start, {
    String? localTradeCompanyId,
  }) => _scoped((cid) async {
    _manage();
    if (_last?.directoryEnabled != true ||
        other == cid ||
        !_searchIds.contains(other)) {
      throw StateError('共有先を確認してください。');
    }
    final now = DateTime.now().toUtc().add(const Duration(hours: 9));
    if (DateTime(
      start.year,
      start.month,
      start.day,
    ).isBefore(DateTime(now.year, now.month, now.day))) {
      throw StateError('過去の出勤は共有しません。開始日は今日以降を選択してください。');
    }
    final result = _map(
      await _rpc('request_shared_company75', {
        'p_company_id': cid,
        'p_target_company_id': other,
        'p_start_date': _date(start),
        if (localTradeCompanyId != null)
          'p_local_trade_company_id': localTradeCompanyId,
      }),
      {'id', 'revision', 'status'},
    );
    if (!{'pending', 'accepted'}.contains(result['status'])) {
      throw StateError('申請結果を確認できません。');
    }
    _mutation(result, result['status'] as String);
  });
  void _mutation(Object? value, String status, {String? id, int? previous}) {
    final r = _map(value, {'id', 'revision', 'status'});
    if (r['id'] is! String ||
        (id != null && r['id'] != id) ||
        r['status'] != status ||
        r['revision'] is! int ||
        (previous != null && (r['revision'] as int) <= previous)) {
      throw StateError('変更結果を確認できません。一覧を読み直してください。');
    }
  }

  Future<void> respond(SharedCompanyLink75 link, String action) =>
      _scoped((cid) async {
        _manage();
        final expected = {
          'accept': 'accepted',
          'reject': 'rejected',
          'cancel': 'cancelled',
          'disconnect': 'disconnected',
        }[action];
        if (expected == null ||
            link.status == 'pending' &&
                ((action == 'accept' || action == 'reject') != link.incoming) ||
            link.status != 'pending' && action != 'disconnect') {
          throw StateError('現在の状態では操作できません。');
        }
        _mutation(
          await _rpc('respond_shared_company75', {
            'p_company_id': cid,
            'p_link_id': link.id,
            'p_expected_revision': link.revision,
            'p_action': action,
          }),
          expected,
          id: link.id,
          previous: link.revision,
        );
      });
  Future<void> bindContact(SharedCompanyLink75 link, String contactId) =>
      _scoped((cid) async {
        _manage();
        if (contactId.isEmpty ||
            !{'pending', 'accepted'}.contains(link.status)) {
          throw StateError('対応する自社の登録会社を確認してください。');
        }
        _mutation(
          await _rpc('bind_shared_company_contact75', {
            'p_company_id': cid,
            'p_link_id': link.id,
            'p_expected_revision': link.revision,
            'p_trade_company_id': contactId,
          }),
          link.status,
          id: link.id,
          previous: link.revision,
        );
      });
  Future<void> save(
    SharedCompanyLink75 link,
    SharedCompanySettings75 settings,
  ) => _scoped((cid) async {
    _manage();
    if (link.status != 'accepted' ||
        settings.workerIds.any(
          (id) => !_last!.workers.any((x) => x['id'] == id),
        ) ||
        settings.siteIds.any((id) => !_last!.sites.any((x) => x['id'] == id))) {
      throw StateError('共有対象が変わりました。読み直してください。');
    }
    _mutation(
      await _rpc('save_shared_company_settings75', {
        'p_company_id': cid,
        'p_link_id': link.id,
        'p_expected_revision': link.revision,
        'p_settings': settings.json,
      }),
      'accepted',
      id: link.id,
      previous: link.revision,
    );
  });
  Future<SharedCompanyView75> read(SharedCompanyLink75 link, DateTime month) =>
      _scoped((cid) async {
        if (link.status != 'accepted' || month.day != 1) {
          throw StateError('連携済みの会社と対象月を確認してください。');
        }
        final r = _map(
          await _rpc('read_shared_company75', {
            'p_company_id': cid,
            'p_link_id': link.id,
            'p_month': _date(month),
          }),
          {
            'enabled',
            'attendance_allowed',
            'workers_allowed',
            'attendance',
            'workers',
            'source_company_name',
            'effective_start_date',
            'month',
            'company_id',
            'actor_id',
            'link_id',
            'truncated',
          },
        );
        final enabled = _bool(r['enabled']),
            a = _bool(r['attendance_allowed']),
            w = _bool(r['workers_allowed']);
        final attendance = _rows(r['attendance'], {
              'id',
              'site_id',
              'work_date',
              'worker_name',
              'site_name',
              'work_category',
              'base_man_days',
              'regular_hours',
              'overtime_hours',
              'early_hours',
            }),
            workers = _rows(r['workers'], {'id', 'name'});
        if (r['company_id'] != cid ||
            r['actor_id'] != client.auth.currentUser!.id ||
            r['link_id'] != link.id) {
          throw StateError('共有対象が変わりました。');
        }
        if ((!enabled || !a) && attendance.isNotEmpty ||
            (!enabled || !w) && workers.isNotEmpty ||
            r['month'] != _date(month)) {
          throw StateError('共有範囲の応答を確認できません。');
        }
        for (final row in attendance) {
          for (final k in [
            'id',
            'work_date',
            'worker_name',
            'site_name',
            'work_category',
          ]) {
            _text(row[k]);
          }
          for (final k in [
            'base_man_days',
            'regular_hours',
            'overtime_hours',
            'early_hours',
          ]) {
            if (row[k] is! num) throw StateError('勤務数量を確認できません。');
          }
        }
        for (final row in workers) {
          _text(row['id']);
          _text(row['name']);
        }
        return SharedCompanyView75(
          enabled,
          a,
          w,
          attendance,
          workers,
          _text(r['source_company_name']),
          _text(r['month']),
          r['truncated'] == null ? false : _bool(r['truncated']),
        );
      });
  Future<SharedCompanyToday75> today(DateTime day) => _scoped((cid) async {
    final r = _map(
      await _rpc('shared_company_today75', {
        'p_company_id': cid,
        'p_work_date': _date(day),
      }),
      {'company_id', 'actor_id', 'work_date', 'groups', 'truncated'},
    );
    if (r['company_id'] != cid ||
        r['actor_id'] != client.auth.currentUser!.id ||
        r['work_date'] != _date(day)) {
      throw StateError('共有出勤の対象を確認できません。');
    }
    final groups = _rows(r['groups'], {
      'link_id',
      'company_id',
      'company_name',
      'effective_start_date',
      'attendance',
      'current_attendance',
    });
    for (final g in groups) {
      _text(g['link_id']);
      _text(g['company_id']);
      _text(g['company_name']);
      if (g['company_id'] == cid) throw StateError('自社と共有会社を分けて確認してください。');
      final rows = _rows(g['attendance'], {
        'id',
        'site_id',
        'worker_name',
        'site_name',
        'work_category',
        'base_man_days',
        'regular_hours',
        'overtime_hours',
        'early_hours',
      });
      for (final a in rows) {
        for (final key in [
          'id',
          'site_id',
          'worker_name',
          'site_name',
          'work_category',
        ]) {
          _text(a[key]);
        }
        for (final key in [
          'base_man_days',
          'regular_hours',
          'overtime_hours',
          'early_hours',
        ]) {
          if (a[key] is! num) throw StateError('共有出勤の数量を確認できません。');
        }
      }
      final clocks = _rows(g['current_attendance'] ?? [], {
        'id',
        'site_id',
        'worker_name',
        'site_name',
        'work_category',
        'clock_in_at',
        'clock_out_at',
        'event_type',
        'base_man_days',
        'overtime_hours',
        'early_hours',
      });
      for (final c in clocks) {
        for (final key in [
          'id',
          'site_id',
          'worker_name',
          'site_name',
          'clock_in_at',
        ]) {
          _text(c[key]);
        }
        if (c['work_category'] != null) _text(c['work_category']);
        if (!{'clock_in', 'clock_out'}.contains(c['event_type']) ||
            DateTime.tryParse(c['clock_in_at'] as String) == null ||
            (c['clock_out_at'] != null &&
                DateTime.tryParse(_text(c['clock_out_at'])) == null) ||
            c['base_man_days'] != null ||
            c['overtime_hours'] != null ||
            c['early_hours'] != null) {
          throw StateError('打刻状況の応答を確認できません。');
        }
      }
      g['current_attendance'] = clocks;
      g['attendance'] = rows;
    }
    return SharedCompanyToday75(
      _text(r['work_date']),
      groups,
      _bool(r['truncated']),
    );
  });
  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

class SharedCompanyToday75 {
  SharedCompanyToday75(this.workDate, this.groups, this.truncated);
  final String workDate;
  final List<SharedCompanyJson> groups;
  final bool truncated;
}

import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import '../../widgets/choice_wheel135.dart';
import '../companies/shared_company_repository75.dart';
import 'package:flutter/material.dart';

import '../notifications/notification_bell.dart';
import '../../international/language_controller.dart';
import 'today_attendance_repository.dart';

class TodayAttendancePage extends StatefulWidget {
  const TodayAttendancePage({
    super.key,
    this.companyId,
    this.companyName,
    this.allowShared = false,
    this.viewerTodayOnly142 = false,
    this.repository,
    this.sharedRepository,
    this.onOpenMonth,
  });
  final String? companyId, companyName;
  final bool allowShared;
  final bool viewerTodayOnly142;
  final Future<void> Function(DateTime month)? onOpenMonth;
  final TodayAttendanceRepository? repository;
  final SharedCompanyRepository75? sharedRepository;

  @override
  State<TodayAttendancePage> createState() => _TodayAttendancePageState();
}

class _TodayAttendancePageState extends State<TodayAttendancePage>
    with WidgetsBindingObserver {
  int _sharedReadEpoch = 0;
  late final _repository =
      widget.repository ?? TodayAttendanceRepository.maybeCreate();
  late final _sharing = widget.allowShared
      ? (widget.sharedRepository ??
            SharedCompanyRepository75.maybeCreate(companyId: widget.companyId))
      : null;
  SharedCompanyToday75? _sharedToday;
  String? _sharedError;
  bool _sharedLoading = false;
  Future<void> _loadShared() async {
    if (!widget.allowShared || _sharing == null) return;
    setState(() {
      _sharedLoading = true;
      _sharedToday = null;
      _sharedError = null;
    });
    final epoch = ++_sharedReadEpoch;
    try {
      final now = DateTime.now().toUtc().add(const Duration(hours: 9));
      final value = await _sharing.today(
        DateTime(now.year, now.month, now.day),
      );
      if (mounted && epoch == _sharedReadEpoch) {
        setState(() => _sharedToday = value);
      }
    } catch (error) {
      if (mounted && epoch == _sharedReadEpoch) {
        setState(
          () => _sharedError = SkoLanguageController.isEnglish
              ? 'Shared attendance could not be verified. Check sharing settings or permissions and reload.'
              : '共有会社の出勤を確認できません。共有設定・権限を確認して再読み込みしてください。',
        );
      }
    } finally {
      if (mounted && epoch == _sharedReadEpoch) {
        setState(() => _sharedLoading = false);
      }
    }
  }

  TodayAttendanceSnapshot? _snapshot;
  bool _loading = true;
  String? _error;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _loadShared();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _sharedReadEpoch++;
    if (mounted) setState(() => _sharedToday = null);
    if (state == AppLifecycleState.resumed && widget.allowShared) _loadShared();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = SkoLanguageController.isEnglish
            ? 'Could not verify cloud connection.'
            : 'クラウド接続を確認できません。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final snapshot = widget.viewerTodayOnly142
          ? await repository.loadViewerToday142(widget.companyId!)
          : await repository.loadToday();
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  String _time(DateTime? time) => time == null
      ? (SkoLanguageController.isEnglish ? 'Not recorded' : '未記録')
      : '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Future<void> _openMonth() async {
    if (widget.onOpenMonth == null) return;
    final now = DateTime.now();
    final months = List.generate(
      (now.year - 2000) * 12 + now.month,
      (offset) => DateTime(now.year, now.month - offset),
    );
    String id(DateTime date) => '${date.year}-${date.month}';
    final selected = await showChoiceWheel135(
      context,
      title: SkoLanguageController.isEnglish ? 'Select month' : '表示する月',
      initialId: id(DateTime(now.year, now.month - 1)),
      confirmLabel: SkoLanguageController.isEnglish ? 'Open' : '表示する',
      items: [
        for (final month in months)
          ChoiceWheelItem135(
            id: id(month),
            label: SkoLanguageController.isEnglish
                ? '${month.year}/${month.month.toString().padLeft(2, '0')}'
                : '${month.year}年${month.month}月',
          ),
      ],
    );
    if (!mounted || selected == null || widget.onOpenMonth == null) return;
    await widget.onOpenMonth!(
      months.firstWhere((month) => id(month) == selected),
    );
  }

  String _category(String? v) => switch (v) {
    'day' => SkoLanguageController.isEnglish ? 'Day' : '日勤',
    'night' => SkoLanguageController.isEnglish ? 'Night' : '夜勤',
    'holiday' => SkoLanguageController.isEnglish ? 'Holiday' : '休日',
    'holiday_night' =>
      SkoLanguageController.isEnglish ? 'Holiday night' : '休日夜勤',
    _ => SkoLanguageController.isEnglish ? 'Not recorded' : '未記録',
  };
  List<Widget> _normalCards(List<TodayAttendanceRecord> records) {
    final groups = <String, List<TodayAttendanceRecord>>{};
    for (final r in records) {
      final company = r.isPartner
          ? r.companyLabel
          : (widget.companyName ?? r.companyLabel);
      final key = '${r.siteName ?? '現場未設定'} / $company';
      groups.putIfAbsent(key, () => []).add(r);
    }
    return [
      for (final entry in groups.entries)
        Card(
          child: ExpansionTile(
            initiallyExpanded: true,
            title: CompanyLogoText113(entry.key),
            subtitle: widget.viewerTodayOnly142
                ? null
                : CompanyLogoText113(
                    SkoLanguageController.isEnglish
                        ? 'Tap a name for today’s work details'
                        : '氏名をタップすると本日の勤務詳細',
                  ),
            children: [
              for (final r in entry.value)
                _AttendanceCard(
                  record: r,
                  onTap: widget.viewerTodayOnly142
                      ? null
                      : () => _normalDetail(r),
                ),
            ],
          ),
        ),
    ];
  }

  Future<void> _normalDetail(TodayAttendanceRecord record) async {
    final day = DateTime.now();
    final future =
        _repository?.loadWorkDetails(record.workerId, day) ??
        Future.value(<Map<String, dynamic>>[]);
    await showTaskSheetPage<void>(
      pageTitle: SkoLanguageController.isEnglish ? 'Work details' : '勤務詳細',
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CompanyLogoText113(
                  '${day.year}/${day.month}/${day.day}  ${record.workerName}',
                  style: Theme.of(c).textTheme.titleLarge,
                ),
                CompanyLogoText113(
                  '${record.isPartner ? record.companyLabel : (widget.companyName ?? record.companyLabel)} / ${record.siteName ?? '現場未設定'}',
                ),
                CompanyLogoText113(
                  '${SkoLanguageController.isEnglish ? 'In' : '出勤'} ${_time(record.clockInAt)} / ${SkoLanguageController.isEnglish ? 'Out' : '退勤'} ${_time(record.clockOutAt)}',
                ),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: future,
                  builder: (c, s) {
                    if (s.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (s.hasError) {
                      return CompanyLogoText113(
                        SkoLanguageController.isEnglish
                            ? 'Work details are unavailable with your current permission.'
                            : '現在の権限で勤務詳細を確認できません。',
                      );
                    }
                    final rows = s.data ?? [];
                    if (rows.isEmpty) {
                      return CompanyLogoText113(
                        SkoLanguageController.isEnglish
                            ? 'Work quantities and shift type have not been verified.'
                            : '勤務区分・人工・残業・早出の確定記録は確認できません。',
                      );
                    }
                    return Column(
                      children: [
                        for (final row in rows)
                          ListTile(
                            title: CompanyLogoText113(
                              '${(row['sites'] as Map?)?['name'] ?? record.siteName ?? '現場未設定'} / ${_category(row['work_category'] as String?)}',
                            ),
                            subtitle: CompanyLogoText113(_workSummary(row)),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _workSummary(Map<String, dynamic> row) {
    final en = SkoLanguageController.isEnglish;
    final missing = en ? 'Not recorded' : '未記録';
    final names = (row['allowance_names'] as List? ?? const [])
        .whereType<String>()
        .where((name) => name.trim().isNotEmpty)
        .join(en ? ', ' : '、');
    return [
      '${row['base_man_days'] ?? missing} ${en ? 'person-days' : '人工'} / ${en ? 'Regular' : '通常'} ${row['regular_hours'] ?? missing}h',
      '${en ? 'Early' : '早出'} ${row['early_hours'] ?? missing}h / ${en ? 'OT' : '残業'} ${row['overtime_hours'] ?? missing}h / ${en ? 'Night' : '深夜'} ${row['night_hours'] ?? missing}h',
      '${en ? 'Allowances' : '手当'}: ${names.isEmpty ? missing : names}',
      '${en ? 'Allowance amount' : '手当金額'}: ${row['allowance_amount'] == null ? missing : '${row['allowance_amount']} ${en ? 'yen' : '円'}'}',
    ].join('\n');
  }

  List<Widget> _sharedCards() {
    if (_sharedLoading) return [const LinearProgressIndicator()];
    if (_sharedError != null) return [CompanyLogoText113(_sharedError!)];
    final value = _sharedToday;
    if (value == null || value.groups.isEmpty) {
      return [
        CompanyLogoText113(
          SkoLanguageController.isEnglish
              ? 'No allowed shared-company attendance today.'
              : '本日の許可された共有会社の出勤はありません。',
        ),
      ];
    }
    return [
      CompanyLogoText113(
        SkoLanguageController.isEnglish
            ? 'Shared records are separate and excluded from your company/subcontractor totals.'
            : '共有会社の記録は別枠です。自社・下請けの合計には加算しません。',
      ),
      if (value.truncated)
        CompanyLogoText113(
          SkoLanguageController.isEnglish
              ? 'Record limit reached. Narrow sharing targets.'
              : '表示上限に達しました。共有対象を絞ってください。',
        ),
      for (final g in value.groups) ...[
        ..._sharedClockCards(g, value.workDate),
        ..._sharedCompanyCards(g, value.workDate),
      ],
    ];
  }

  List<Widget> _sharedClockCards(Map<String, dynamic> group, String day) {
    final rows = (group['current_attendance'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    if (rows.isEmpty) return [];
    String text(String ja, String en) =>
        SkoLanguageController.isEnglish ? en : ja;
    String time(Object? v) {
      final d = DateTime.tryParse(v?.toString() ?? '')?.toLocal();
      return d == null
          ? text('未記録', 'Not recorded')
          : '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }

    return [
      Card(
        child: ExpansionTile(
          initiallyExpanded: true,
          title: CompanyLogoText113(
            '${group['company_name']} / ${text('打刻状況', 'Check-in status')}',
          ),
          subtitle: CompanyLogoText113(
            text(
              '登録済みの出勤記録とは別表示です。人工・残業・早出は未確定で、合計に加算しません。',
              'Separate from recorded attendance. Quantities and overtime are unconfirmed and excluded from totals.',
            ),
          ),
          children: [
            for (final row in rows)
              ListTile(
                title: CompanyLogoText113(
                  '${row['worker_name']} / ${row['site_name']}',
                ),
                subtitle: CompanyLogoText113(
                  '${row['event_type'] == 'clock_in' ? text('勤務中', 'Working') : text('退勤済み', 'Clocked out')} / ${row['work_category'] == null ? text('日夜未設定', 'Shift unspecified') : _category(row['work_category'] as String)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showTaskSheetPage<void>(
                  pageTitle: SkoLanguageController.isEnglish
                      ? "Work details"
                      : "勤務詳細",
                  context: context,
                  isScrollControlled: true,
                  builder: (c) => SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CompanyLogoText113(
                            '${group['company_name']} / ${row['site_name']}',
                            style: Theme.of(c).textTheme.titleMedium,
                          ),
                          CompanyLogoText113(row['worker_name'] as String),
                          CompanyLogoText113(day),
                          CompanyLogoText113(
                            '${text('出勤', 'Clock in')}: ${time(row['clock_in_at'])} / ${text('退勤', 'Clock out')}: ${time(row['clock_out_at'])}',
                          ),
                          CompanyLogoText113(
                            text(
                              '人工・残業・早出：未確定',
                              'Quantity / overtime / early hours: unconfirmed',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _sharedCompanyCards(Map<String, dynamic> group, String date) {
    final sites = <String, List<Map<String, dynamic>>>{};
    for (final row
        in (group['attendance'] as List).cast<Map<String, dynamic>>()) {
      sites.putIfAbsent(row['site_id'] as String, () => []).add(row);
    }
    return [
      for (final rows in sites.values)
        Card(
          child: ExpansionTile(
            initiallyExpanded: true,
            title: CompanyLogoText113(
              '${rows.first['site_name']} / ${group['company_name']}',
            ),
            subtitle: CompanyLogoText113(
              SkoLanguageController.isEnglish ? 'Shared company' : '共有会社',
            ),
            children: [
              for (final row in rows)
                ListTile(
                  title: CompanyLogoText113(row['worker_name'] as String),
                  subtitle: CompanyLogoText113(
                    '${_category(row['work_category'] as String)} / ${row['base_man_days']} ${SkoLanguageController.isEnglish ? 'person-days' : '人工'}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _sharedDetails(group, row, date),
                ),
            ],
          ),
        ),
    ];
  }

  Future<void> _sharedDetails(
    Map<String, dynamic> group,
    Map<String, dynamic> row,
    String date,
  ) => showTaskSheetPage<void>(
    pageTitle: SkoLanguageController.isEnglish
        ? "Shared work details"
        : "共有された勤務詳細",
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CompanyLogoText113(
              '$date / ${group['company_name']}',
              style: Theme.of(c).textTheme.titleMedium,
            ),
            CompanyLogoText113('${row['site_name']} / ${row['worker_name']}'),
            CompanyLogoText113(
              '${_category(row['work_category'] as String)} / ${row['base_man_days']} ${SkoLanguageController.isEnglish ? 'person-days' : '人工'}',
            ),
            CompanyLogoText113(
              '${SkoLanguageController.isEnglish ? 'Regular' : '通常'} ${row['regular_hours']}h / ${SkoLanguageController.isEnglish ? 'OT' : '残業'} ${row['overtime_hours']}h / ${SkoLanguageController.isEnglish ? 'Early' : '早出'} ${row['early_hours']}h',
            ),
            CompanyLogoText113(
              SkoLanguageController.isEnglish
                  ? 'Clock-in/out times are not part of shared data.'
                  : '出退勤の時刻は共有情報に含まれていません。',
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    final own = snapshot?.ownCompany ?? const <TodayAttendanceRecord>[];
    final partner = snapshot?.subcontractors ?? const <TodayAttendanceRecord>[];
    final selected = _tabIndex == 0 ? own : partner;

    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(
          SkoLanguageController.isEnglish
              ? "Today's Attendance"
              : SkoLanguageController.tr("本日の出勤"),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          const SkoNotificationBell(),
          IconButton(
            tooltip: SkoLanguageController.isEnglish ? 'Reload' : '再読み込み',
            onPressed: _loading
                ? null
                : () {
                    _load();
                    _loadShared();
                  },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorState(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: () async {
                  await Future.wait([_load(), _loadShared()]);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                  children: [
                    if (widget.onOpenMonth != null)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(
                          SkoLanguageController.isEnglish
                              ? 'Monthly attendance, allowances and overtime'
                              : '月別の出勤・手当・早出残業',
                        ),
                        onPressed: _openMonth,
                      ),
                    _SummaryRow(
                      total: snapshot?.records.length ?? 0,
                      working:
                          snapshot?.records
                              .where((record) => record.isWorking)
                              .length ??
                          0,
                      clockedOut:
                          snapshot?.records
                              .where(
                                (record) => record.lastEventType == 'clock_out',
                              )
                              .length ??
                          0,
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<int>(
                      segments: [
                        ButtonSegment(
                          value: 0,
                          icon: const Icon(Icons.business_outlined),
                          label: CompanyLogoText113(
                            SkoLanguageController.isEnglish
                                ? 'My Company ${own.length}'
                                : SkoLanguageController.trParams(
                                    "自社 {value0}",
                                    {"value0": own.length},
                                  ),
                          ),
                        ),
                        ButtonSegment(
                          value: 1,
                          icon: const Icon(Icons.handshake_outlined),
                          label: CompanyLogoText113(
                            SkoLanguageController.isEnglish
                                ? 'Subcontractors ${partner.length}'
                                : SkoLanguageController.trParams(
                                    "下請け {value0}",
                                    {"value0": partner.length},
                                  ),
                          ),
                        ),
                        if (widget.allowShared)
                          ButtonSegment(
                            value: 2,
                            icon: const Icon(Icons.share_outlined),
                            label: CompanyLogoText113(
                              SkoLanguageController.isEnglish
                                  ? 'Shared ${_sharedToday?.groups.length ?? 0} companies'
                                  : '共有会社 ${_sharedToday?.groups.length ?? 0}社',
                            ),
                          ),
                      ],
                      selected: {_tabIndex},
                      onSelectionChanged: (values) {
                        if (values.isEmpty) return;
                        setState(() => _tabIndex = values.first);
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_tabIndex == 2)
                      ..._sharedCards()
                    else if (selected.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Center(
                            child: CompanyLogoText113(
                              SkoLanguageController.isEnglish
                                  ? 'No attendance records for today yet.'
                                  : SkoLanguageController.tr("本日の出勤記録はまだありません"),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      ..._normalCards(selected),
                    if (_tabIndex != 2) ...[
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 6),
                      CompanyLogoText113(
                        SkoLanguageController.isEnglish
                            ? 'Past three calendar months'
                            : '過去3か月の出勤実績',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      CompanyLogoText113(
                        SkoLanguageController.isEnglish
                            ? 'Newest dates first. Saved attendance includes allowances and overtime.'
                            : '昨日から古い順です。保存済みの出勤・手当・早出残業を表示します。',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                      for (final day
                          in snapshot?.history ??
                              const <TodayAttendanceHistoryDay>[]) ...[
                        _HistoryDayCard(day: day, partnerTab: _tabIndex == 1),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _HistoryDayCard extends StatelessWidget {
  const _HistoryDayCard({required this.day, required this.partnerTab});

  final TodayAttendanceHistoryDay day;
  final bool partnerTab;

  @override
  Widget build(BuildContext context) {
    final records = partnerTab ? day.subcontractors : day.ownCompany;
    return Card(
      child: ExpansionTile(
        initiallyExpanded: _isWithinFirstWeek(day.date),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        title: CompanyLogoText113(
          _dateLabel(day.date),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: CompanyLogoText113(
          records.isEmpty
              ? (SkoLanguageController.isEnglish ? 'No records' : '記録なし')
              : (SkoLanguageController.isEnglish
                    ? '${records.length} working'
                    : '出勤 ${records.length}人'),
        ),
        children: records.isEmpty
            ? [
                Padding(
                  padding: EdgeInsets.fromLTRB(8, 2, 8, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: CompanyLogoText113(
                      SkoLanguageController.isEnglish
                          ? 'No attendance records for this date.'
                          : SkoLanguageController.tr("この日の出勤記録はありません"),
                    ),
                  ),
                ),
              ]
            : [
                for (var i = 0; i < records.length; i++) ...[
                  _HistoryAttendanceRow(record: records[i]),
                  if (i != records.length - 1) const Divider(height: 1),
                ],
              ],
      ),
    );
  }

  static bool _isWithinFirstWeek(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(date).inDays;
    return diff >= 1 && diff <= 7;
  }

  static String _dateLabel(DateTime value) {
    final weekdays = SkoLanguageController.isEnglish
        ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
        : ['月', '火', '水', '木', '金', '土', '日'];
    return SkoLanguageController.isEnglish
        ? '${value.month}/${value.day} (${weekdays[value.weekday - 1]})'
        : '${value.month}/${value.day}（${weekdays[value.weekday - 1]}）';
  }
}

class _HistoryAttendanceRow extends StatelessWidget {
  const _HistoryAttendanceRow({required this.record});

  final TodayAttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: const Icon(Icons.history),
      title: CompanyLogoText113(
        record.workerName,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: CompanyLogoText113(
        [
          if (record.isPartner)
            record.partnerCompanyName?.trim().isNotEmpty == true
                ? record.companyLabel
                : SkoLanguageController.tr(record.companyLabel),
          record.siteName ??
              (SkoLanguageController.isEnglish ? 'Site not set' : '現場未設定'),
          if (record.clockInAt == null &&
              record.clockOutAt == null &&
              record.workDetails.isNotEmpty)
            SkoLanguageController.isEnglish
                ? 'Time not recorded (saved attendance)'
                : '時刻未登録（保存済み出勤）'
          else ...[
            SkoLanguageController.isEnglish
                ? 'In ${_time(record.clockInAt)}'
                : '出 ${_time(record.clockInAt)}',
            SkoLanguageController.isEnglish
                ? 'Out ${_time(record.clockOutAt)}'
                : '退 ${_time(record.clockOutAt)}',
          ],
          for (final detail in record.workDetails) _savedDetail(detail),
        ].join(' / '),
      ),
    );
  }

  static String _savedDetail(Map<String, dynamic> row) {
    final en = SkoLanguageController.isEnglish;
    final site = row['sites'];
    final category = switch (row['work_category']) {
      'day' => en ? 'Day' : '日勤',
      'night' => en ? 'Night' : '夜勤',
      'holiday' => en ? 'Holiday' : '休日',
      'holiday_night' => en ? 'Holiday night' : '休日夜勤',
      _ => en ? 'Category not recorded' : '区分未登録',
    };
    return [
      if (site is Map && site['name'] is String) site['name'] as String,
      category,
      if (row['base_man_days'] is num && (row['base_man_days'] as num) > 0)
        '${en ? 'Units' : '人工'} ${row['base_man_days']}',
      if (row['early_hours'] is num && (row['early_hours'] as num) > 0)
        '${en ? 'Early' : '早出'} ${row['early_hours']}h',
      if (row['overtime_hours'] is num && (row['overtime_hours'] as num) > 0)
        '${en ? 'OT' : '残業'} ${row['overtime_hours']}h',
      if (row['night_hours'] is num && (row['night_hours'] as num) > 0)
        '${en ? 'Night hours' : '夜間'} ${row['night_hours']}h',
      if (row['allowance_names'] is List)
        ...(row['allowance_names'] as List).whereType<String>(),
      if (row['allowance_amount'] is num &&
          (row['allowance_amount'] as num) != 0)
        '${en ? 'Allowance' : '手当'} ¥${row['allowance_amount']}',
    ].join(' / ');
  }

  static String _time(DateTime? value) {
    if (value == null) return '--:--';
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.total,
    required this.working,
    required this.clockedOut,
  });

  final int total;
  final int working;
  final int clockedOut;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            label: SkoLanguageController.isEnglish ? 'Total' : '合計',
            value: total,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryTile(
            label: SkoLanguageController.isEnglish ? 'Working' : '出勤中',
            value: working,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryTile(
            label: SkoLanguageController.isEnglish ? 'Clocked Out' : '退勤済',
            value: clockedOut,
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          children: [
            CompanyLogoText113(
              SkoLanguageController.isEnglish
                  ? '$value people'
                  : SkoLanguageController.trParams("{value0}人", {
                      "value0": value,
                    }),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 2),
            CompanyLogoText113(
              SkoLanguageController.tr(label),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.record, this.onTap});
  final VoidCallback? onTap;

  final TodayAttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final scheme = Theme.of(context).colorScheme;
    final working = record.isWorking;

    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: working
              ? scheme.primaryContainer
              : scheme.surfaceContainerHigh,
          child: Icon(
            working ? Icons.login : Icons.logout,
            color: working ? scheme.onPrimaryContainer : scheme.onSurface,
          ),
        ),
        title: CompanyLogoText113(
          record.workerName,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: CompanyLogoText113(
          [
            if (record.isPartner)
              record.partnerCompanyName?.trim().isNotEmpty == true
                  ? record.companyLabel
                  : SkoLanguageController.tr(record.companyLabel),
            record.siteName ??
                (SkoLanguageController.isEnglish ? 'Site not set' : '現場未設定'),
            SkoLanguageController.isEnglish
                ? 'In ${_time(record.clockInAt)}'
                : '出 ${_time(record.clockInAt)}',
            SkoLanguageController.isEnglish
                ? 'Out ${_time(record.clockOutAt)}'
                : '退 ${_time(record.clockOutAt)}',
          ].join(' / '),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: working ? scheme.primary : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(99),
          ),
          child: CompanyLogoText113(
            working
                ? (SkoLanguageController.isEnglish ? 'Working' : '出勤中')
                : (SkoLanguageController.isEnglish ? 'Clocked Out' : '退勤済'),
            style: TextStyle(
              color: working ? scheme.onPrimary : scheme.onSurfaceVariant,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }

  static String _time(DateTime? value) {
    if (value == null) return '--:--';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 42),
            const SizedBox(height: 12),
            CompanyLogoText113(
              SkoLanguageController.isEnglish
                  ? "Could not load today's attendance"
                  : SkoLanguageController.tr("本日の出勤を読み込めませんでした"),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            CompanyLogoText113(
              SkoLanguageController.tr(message),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: CompanyLogoText113(
                SkoLanguageController.isEnglish
                    ? 'Retry'
                    : SkoLanguageController.tr("再試行"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

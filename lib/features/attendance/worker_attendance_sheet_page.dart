import '../../widgets/horizontal_swipe133.dart';
import '../shifts/own_shift_plans133.dart';
import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';

import '../notifications/notification_bell.dart';
import '../../international/language_controller.dart';
import '../../widgets/sko_scroll_chrome.dart';
import '../daily_reports/daily_report_month_page.dart';
import 'attendance_pdf_service.dart';
import 'bulk_attendance_correction_page.dart';
import 'japan_holiday.dart';
import 'attendance_week_date_label.dart';
import 'paid_leave_page.dart';
import 'worker_attendance_sheet_repository.dart';
import 'checkout_report_resume_action.dart';
import '../shifts/own_published_shift_page.dart';
import '../shifts/own_published_shift_repository.dart';

// Localize the built-in fallback without changing the stored allowance name
// used for unit and registered-selection lookups. Custom names stay unchanged.
String _defaultAllowanceLabel(WorkerAttendanceDay day) {
  const name = '手当';
  final text = day.allowanceDisplayText(name);
  if (text == name) return SkoLanguageController.tr(name);
  return SkoLanguageController.trParams('手当1{value0}', {
    'value0': SkoLanguageController.tr(day.allowanceUnits[name] ?? '回'),
  });
}

class WorkerAttendanceSheetPage extends StatefulWidget {
  const WorkerAttendanceSheetPage({
    super.key,
    this.workerId,
    this.workerName,
    this.initialMonth,
    this.isActive = true,
    this.repository,
  });

  final String? workerId;
  final String? workerName;
  final DateTime? initialMonth;
  final bool isActive;
  final WorkerAttendanceSheetRepository? repository;

  @override
  State<WorkerAttendanceSheetPage> createState() =>
      _WorkerAttendanceSheetPageState();
}

class _WorkerAttendanceSheetPageState extends State<WorkerAttendanceSheetPage> {
  late final _repository =
      widget.repository ?? WorkerAttendanceSheetRepository.maybeCreate();

  late DateTime _month;
  WorkerAttendanceMonth? _data;
  bool _loading = true;
  String? _error;
  int _selectedWeek = 0;
  int _generation = 0;
  String? _actor;
  StreamSubscription? _auth;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMonth ?? DateTime.now();
    _month = DateTime(initial.year, initial.month);
    _selectedWeek = _weekIndexContaining(_month, initial);
    _auth = _repository?.partnerAuthChanges.listen((_) {
      if (!mounted ||
          _actor == null ||
          _repository.currentAttendanceActor == _actor) {
        return;
      }
      _generation++;
      setState(() {
        _data = null;
        _loading = false;
        _error = SkoLanguageController.tr('ログイン状態が変わりました。再読み込みしてください。');
      });
    });
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _auth?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant WorkerAttendanceSheetPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.workerId != oldWidget.workerId ||
        widget.initialMonth != oldWidget.initialMonth) {
      final initial = widget.initialMonth ?? DateTime.now();
      _month = DateTime(initial.year, initial.month);
      _selectedWeek = _weekIndexContaining(_month, initial);
      _load();
    } else if (widget.isActive && !oldWidget.isActive) {
      _load();
    }
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = SkoLanguageController.tr('クラウド接続を確認できません。');
      });
      return;
    }

    final generation = ++_generation;
    final month = _month;
    final actor = repository.currentAttendanceActor;
    _actor = actor;
    setState(() {
      _loading = true;
      _data = null;
      _error = null;
    });

    try {
      final data = await repository.loadMonth(month, workerId: widget.workerId);
      if (!mounted || generation != _generation || month != _month) return;
      if (actor == null || repository.currentAttendanceActor != actor) {
        throw StateError(
          SkoLanguageController.tr('ログイン状態が変わりました。再読み込みしてください。'),
        );
      }
      final weeks = _weeksForMonth(month);
      setState(() {
        _data = data;
        _selectedWeek = _selectedWeek.clamp(0, weeks.length - 1);
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _openDailyReport(DateTime date) async {
    final repository = _repository;
    if (repository == null) return;
    final workerId =
        widget.workerId ?? await repository.ensureCurrentWorkerId();
    if (!mounted) return;
    try {
      final handled = await offerCheckoutReportResumeForDay(
        context,
        workerId: workerId,
        workDate: date,
      );
      if (!mounted) return;
      if (handled) {
        await _load();
        return;
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${SkoLanguageController.tr('日報の作成状況を確認できません')}: $error',
            ),
          ),
        );
      }
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            DailyReportMonthPage(initialDate: date, workerId: workerId),
      ),
    );
    if (!mounted) return;
    SkoScrollChromeController.visible.value = true;
  }

  Future<void> _openAttendanceCorrection() async {
    final count = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => const BulkAttendanceCorrectionPage()),
    );
    if (!mounted) return;
    SkoScrollChromeController.visible.value = true;
    if (count == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          SkoLanguageController.trParams("{value0}件の勤務修正を申請しました", {
            "value0": count,
          }),
        ),
      ),
    );
    await _load();
  }

  Future<void> _openPaidLeave() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const PaidLeavePage()));
    if (!mounted) return;
    SkoScrollChromeController.visible.value = true;
    await _load();
  }

  Future<void> _changeMonth(int delta) async {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selectedWeek = _weekIndexContaining(_month, DateTime.now());
    });
    await _load();
  }

  int _weekIndexContaining(DateTime month, DateTime date) =>
      attendanceWeekIndexContaining(month, date);

  List<List<DateTime>> _weeksForMonth(DateTime month) =>
      attendanceWeeksForMonth(month);

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final weeks = _weeksForMonth(_month);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.workerName?.trim().isNotEmpty == true
              ? SkoLanguageController.trParams("{value0}・{value1}", {
                  "value0": widget.workerName,
                  "value1": SkoLanguageController.tr('出勤表'),
                })
              : SkoLanguageController.tr('出勤表'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          if (widget.workerId == null)
            IconButton(
              tooltip: SkoLanguageController.tr('シフト表'),
              icon: const Icon(Icons.event_note_outlined),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (context) => SafeArea(
                  child: SizedBox(
                    height: MediaQuery.sizeOf(context).height * .75,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: OwnShiftPlans133(
                        month: _month,
                        actualDates: {
                          for (final day
                              in _data?.days.values ?? <WorkerAttendanceDay>[])
                            if (day.worked)
                              DateTime(
                                day.date.year,
                                day.date.month,
                                day.date.day,
                              ),
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (ownShiftEntryReleased && widget.workerId == null)
            IconButton(
              tooltip: SkoLanguageController.tr('シフト予定'),
              icon: const Icon(Icons.event_note_outlined),
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => OwnPublishedShiftPage(month: _month),
                ),
              ),
            ),
          IconButton(
            key: const ValueKey('checkout-report-resume-help'),
            tooltip: SkoLanguageController.tr('退勤後の日報'),
            onPressed: () => showCheckoutReportResumeHelp(context),
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr('月間カレンダー'),
            onPressed: _loading ? null : _showMonthCalendar,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          const SkoNotificationBell(),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _MonthHeader(
              month: _month,
              onPrevious: () => _changeMonth(-1),
              onNext: () => _changeMonth(1),
            ),
            _AttendanceSheetActionButtons(
              showPaidLeave: widget.workerId == null,
              loading: _loading,
              onPaidLeave: _openPaidLeave,
              onCorrection: _openAttendanceCorrection,
            ),
            if (_data?.pendingDetailsUnavailable == true)
              const _PendingReportReadWarning(),
            AttendanceWeekTabs(
              count: weeks.length,
              selected: _selectedWeek,
              onChanged: (index) => setState(() => _selectedWeek = index),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _ErrorState(message: _error!, onRetry: _load)
                  : AttendanceWeekPager(
                      key: ValueKey((
                        _month.year,
                        _month.month,
                        widget.workerId,
                      )),
                      selected: _selectedWeek,
                      onChanged: (index) =>
                          setState(() => _selectedWeek = index),
                      children: [
                        for (final week in weeks)
                          AttendanceWeekList(
                            month: _month,
                            week: week,
                            data: _data!,
                            onDateTap: _openDailyReport,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showMonthCalendar() async {
    final data = _data;
    if (data == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkerAttendanceMonthPage(
          month: _month,
          data: data,
          workerId: widget.workerId,
          workerName: widget.workerName,
        ),
      ),
    );
    if (!mounted) return;
    SkoScrollChromeController.visible.value = true;
  }
}

/// Keeps swipe position and the visible week tabs in a single selected index.
class AttendanceWeekPager extends StatefulWidget {
  const AttendanceWeekPager({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.children,
  });
  final int selected;
  final ValueChanged<int> onChanged;
  final List<Widget> children;
  @override
  State<AttendanceWeekPager> createState() => _AttendanceWeekPagerState();
}

class _AttendanceWeekPagerState extends State<AttendanceWeekPager> {
  late final PageController _controller;
  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.selected);
  }

  @override
  void didUpdateWidget(covariant AttendanceWeekPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _controller.hasClients &&
            _controller.page?.round() != widget.selected) {
          _controller.jumpToPage(widget.selected);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageView(
    key: const ValueKey('attendance-week-pager'),
    controller: _controller,
    onPageChanged: widget.onChanged,
    children: widget.children,
  );
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: SkoLanguageController.tr('前の月'),
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              SkoLanguageController.isEnglish
                  ? '${month.month}/${month.year}'
                  : SkoLanguageController.trParams("{value0}年{value1}月", {
                      "value0": month.year,
                      "value1": month.month,
                    }),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr('次の月'),
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _AttendanceSheetActionButtons extends StatelessWidget {
  const _AttendanceSheetActionButtons({
    required this.showPaidLeave,
    required this.loading,
    required this.onPaidLeave,
    required this.onCorrection,
  });

  final bool showPaidLeave;
  final bool loading;
  final VoidCallback onPaidLeave;
  final VoidCallback onCorrection;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: Row(
        children: [
          if (showPaidLeave) ...[
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: loading ? null : onPaidLeave,
                icon: const Icon(Icons.event_available_outlined),
                label: Text(
                  SkoLanguageController.tr('有給申請'),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: loading ? null : onCorrection,
              icon: const Icon(Icons.edit_calendar_outlined),
              label: Text(
                SkoLanguageController.tr('勤務修正'),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

int attendanceWeekIndexContaining(DateTime month, DateTime date) {
  final weeks = attendanceWeeksForMonth(month);
  final target = DateTime(date.year, date.month, date.day);
  for (var i = 0; i < weeks.length; i++) {
    if (weeks[i].any(
      (day) =>
          day.year == target.year &&
          day.month == target.month &&
          day.day == target.day,
    )) {
      return i;
    }
  }
  return 0;
}

List<List<DateTime>> attendanceWeeksForMonth(DateTime month) {
  final first = DateTime(month.year, month.month, 1);
  final last = DateTime(month.year, month.month + 1, 0);
  final gridStart = first.subtract(Duration(days: first.weekday - 1));
  final gridEnd = last.add(Duration(days: 7 - last.weekday));

  final days = <DateTime>[];
  for (
    var day = gridStart;
    !day.isAfter(gridEnd);
    day = day.add(const Duration(days: 1))
  ) {
    days.add(day);
  }

  return [for (var i = 0; i < days.length; i += 7) days.sublist(i, i + 7)];
}

class AttendanceWeekTabs extends StatelessWidget {
  const AttendanceWeekTabs({
    super.key,
    required this.count,
    required this.selected,
    required this.onChanged,
  });

  final int count;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        scrollDirection: Axis.horizontal,
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final active = index == selected;
          return ChoiceChip(
            label: Text(
              SkoLanguageController.isEnglish
                  ? 'Week ${index + 1}'
                  : SkoLanguageController.trParams("{value0}週", {
                      "value0": index + 1,
                    }),
            ),
            selected: active,
            onSelected: (_) => onChanged(index),
          );
        },
      ),
    );
  }
}

@visibleForTesting
Widget attendanceCalendarForTesting({
  required DateTime month,
  required WorkerAttendanceMonth data,
}) => _MonthCalendar(month: month, data: data, onDateTap: (_) {});

Widget attendanceWeekForTesting({
  required DateTime month,
  required List<DateTime> week,
  required WorkerAttendanceMonth data,
}) =>
    AttendanceWeekList(month: month, week: week, data: data, onDateTap: (_) {});

class AttendanceWeekList extends StatelessWidget {
  const AttendanceWeekList({
    super.key,
    required this.month,
    required this.week,
    required this.data,
    this.onDateTap,
  });

  final DateTime month;
  final List<DateTime> week;
  final WorkerAttendanceMonth data;
  final ValueChanged<DateTime>? onDateTap;

  static const _weekdayNamesJa = ['月', '火', '水', '木', '金', '土', '日'];
  static const _weekdayNamesEn = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final verticalPadding = 4.0;
        final minimumHeight =
            54.0 *
            (MediaQuery.textScalerOf(context).scale(12) / 12).clamp(
              1.0,
              double.infinity,
            );
        final itemHeight = math.max(
          (constraints.maxHeight - verticalPadding) / week.length,
          minimumHeight,
        );
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
          physics: const ClampingScrollPhysics(),
          itemCount: week.length,
          itemBuilder: (context, index) {
            final date = week[index];
            final inMonth =
                date.month == month.month && date.year == month.year;
            final day = data.days[DateTime(date.year, date.month, date.day)];

            return ConstrainedBox(
              constraints: BoxConstraints(minHeight: itemHeight),
              child: _AttendanceDayCard(
                date: date,
                weekday: (SkoLanguageController.isEnglish
                    ? _weekdayNamesEn
                    : _weekdayNamesJa)[index],
                inMonth: inMonth,
                day: day,
                onTap: onDateTap == null || day?.paidLeave == true
                    ? null
                    : () => onDateTap!(date),
              ),
            );
          },
        );
      },
    );
  }
}

class _AttendanceDayCard extends StatelessWidget {
  const _AttendanceDayCard({
    required this.date,
    required this.weekday,
    required this.inMonth,
    required this.day,
    required this.onTap,
  });

  final DateTime date;
  final String weekday;
  final bool inMonth;
  final WorkerAttendanceDay? day;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final worked = day?.worked == true;
    final paidLeave = day?.paidLeave == true;
    final colors = Theme.of(context).colorScheme;
    final faded = !inMonth;
    final holidayName = JapanHoliday.name(date);
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;

    return Opacity(
      opacity: faded ? 0.42 : 1,
      child: Padding(
        padding: EdgeInsets.zero,
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.zero,
              child: Card(
                elevation: 0,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isToday ? colors.primary : colors.outlineVariant,
                    width: isToday ? 2.5 : 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      AttendanceWeekDateLabel(
                        date: date,
                        weekday: weekday,
                        holidayName: holidayName,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (paidLeave || worked)
                              Text(
                                paidLeave
                                    ? SkoLanguageController.trParams(
                                        "有給 {value0}日目",
                                        {"value0": day!.paidLeaveOrdinal},
                                      )
                                    : worked
                                    ? (day?.destinationLabel.isNotEmpty == true
                                          ? day!.destinationLabel
                                          : SkoLanguageController.tr('現場'))
                                    : SkoLanguageController.tr('休み'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                  color: paidLeave
                                      ? colors.error
                                      : worked
                                      ? colors.onSurface
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            if (paidLeave) ...[
                              const SizedBox(height: 2),
                              Text(
                                SkoLanguageController.trParams("残り{value0}日", {
                                  "value0": _number(day!.paidLeaveRemaining),
                                }),
                                style: TextStyle(
                                  color: colors.error,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ] else if (worked || day?.hasAllowance == true) ...[
                              const SizedBox(height: 2),
                              Wrap(
                                spacing: 4,
                                runSpacing: 3,
                                children: _tags(day!),
                              ),
                            ],
                            if (day != null && day!.shifts.length > 1)
                              for (final shift in day!.shifts)
                                Text(
                                  '${shift.category.label(english: SkoLanguageController.isEnglish)}  ${shift.siteName ?? ''}  ${SkoLanguageController.isEnglish ? 'Units' : '人工'} ${shift.manDays}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                            if (day?.pendingReports.isNotEmpty == true) ...[
                              const SizedBox(height: 3),
                              _PendingReportLabels(day: day!),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 82,
                        child: paidLeave
                            ? Text(
                                SkoLanguageController.tr("有給"),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: colors.error,
                                  fontWeight: FontWeight.w900,
                                ),
                              )
                            : worked && (day?.shiftCount ?? 0) > 1
                            ? Text(
                                '${day!.shiftCount}${SkoLanguageController.isEnglish ? ' shifts' : '勤務'}',
                                textAlign: TextAlign.right,
                              )
                            : worked
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      SkoLanguageController.isEnglish
                                          ? 'In ${_time(day?.clockIn)}'
                                          : SkoLanguageController.trParams(
                                              "出 {value0}",
                                              {"value0": _time(day?.clockIn)},
                                            ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      SkoLanguageController.isEnglish
                                          ? 'Out ${_time(day?.clockOut)}'
                                          : SkoLanguageController.trParams(
                                              "退 {value0}",
                                              {"value0": _time(day?.clockOut)},
                                            ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                day?.pendingReports.isNotEmpty == true
                                    ? SkoLanguageController.tr("未確定")
                                    : day?.hasAllowance == true
                                    ? SkoLanguageController.tr("手当のみ")
                                    : SkoLanguageController.tr('休み'),
                                textAlign: TextAlign.right,
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _tags(WorkerAttendanceDay day) {
    final tags = <Widget>[];
    if (day.overtimeHours > 0) {
      tags.add(
        _MiniTag(
          SkoLanguageController.isEnglish
              ? 'OT ${_number(day.overtimeHours)}'
              : '残業${_number(day.overtimeHours)}時間',
        ),
      );
    }
    if (day.earlyHours > 0) {
      tags.add(
        _MiniTag(
          SkoLanguageController.isEnglish
              ? 'Early ${_number(day.earlyHours)}'
              : '早出${_number(day.earlyHours)}時間',
        ),
      );
    }
    if (day.nightHours > 0) {
      tags.add(
        _MiniTag(
          SkoLanguageController.isEnglish
              ? 'Night ${_number(day.nightHours)}'
              : '夜間${_number(day.nightHours)}時間',
        ),
      );
    }
    if (day.hasAllowance) {
      final names = day.allowanceNames.isEmpty
          ? <String>[SkoLanguageController.tr('手当')]
          : day.allowanceNames;
      for (final name in names) {
        tags.add(_MiniTag(day.allowanceDisplayText(name)));
      }
    }
    return tags;
  }

  String _time(DateTime? value) {
    if (value == null) return '--:--';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }

  String _number(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: colors.onSecondaryContainer,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class WorkerAttendanceMonthPage extends StatefulWidget {
  const WorkerAttendanceMonthPage({
    super.key,
    required this.month,
    required this.data,
    this.workerId,
    this.workerName,
    this.repository,
  });

  final DateTime month;
  final WorkerAttendanceMonth data;
  final String? workerId;
  final String? workerName;
  final WorkerAttendanceSheetRepository? repository;

  @override
  State<WorkerAttendanceMonthPage> createState() =>
      _WorkerAttendanceMonthPageState();
}

class _WorkerAttendanceMonthPageState extends State<WorkerAttendanceMonthPage> {
  late final _repository =
      widget.repository ?? WorkerAttendanceSheetRepository.maybeCreate();

  Future<void> _openDailyReport(DateTime date) async {
    final repository = _repository;
    if (repository == null) return;
    final workerId =
        widget.workerId ?? await repository.ensureCurrentWorkerId();
    if (!mounted) return;
    try {
      final handled = await offerCheckoutReportResumeForDay(
        context,
        workerId: workerId,
        workDate: date,
      );
      if (!mounted) return;
      if (handled) {
        await _changeMonth(0);
        return;
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${SkoLanguageController.tr('日報の作成状況を確認できません')}: $error',
            ),
          ),
        );
      }
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            DailyReportMonthPage(initialDate: date, workerId: workerId),
      ),
    );
  }

  late DateTime _month;
  late WorkerAttendanceMonth _data;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _month = DateTime(widget.month.year, widget.month.month);
    _data = widget.data;
  }

  Future<void> _changeMonth(int delta) async {
    final repository = _repository;
    if (repository == null || _loading) return;

    final next = DateTime(_month.year, _month.month + delta);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await repository.loadMonth(next, workerId: widget.workerId);
      if (!mounted) return;
      setState(() {
        _month = next;
        _data = data;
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

  Future<void> _openPrintPreview() async {
    if (_loading || _error != null) return;
    final repository = _repository;
    if (repository == null) return;
    try {
      final month = _month;
      Future<WorkerAttendanceMonth> reload() =>
          repository.loadMonth(month, workerId: widget.workerId);
      final current = await reload();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => WorkerAttendancePrintPreviewPage(
            month: month,
            data: current,
            workerName: widget.workerName,
            reloadForPrint: reload,
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
    if (mounted) SkoScrollChromeController.visible.value = true;
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.workerName?.trim().isNotEmpty == true
              ? SkoLanguageController.trParams("{value0}・{value1}", {
                  "value0": widget.workerName,
                  "value1": SkoLanguageController.isEnglish
                      ? '${_month.month}/${_month.year}'
                      : '${_month.year}年${_month.month}月',
                })
              : (SkoLanguageController.isEnglish
                    ? '${_month.month}/${_month.year}'
                    : '${_month.year}年${_month.month}月'),
        ),
        actions: [
          IconButton(
            key: const ValueKey('checkout-report-resume-help'),
            tooltip: SkoLanguageController.tr('退勤後の日報'),
            onPressed: () => showCheckoutReportResumeHelp(context),
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr('A4印刷プレビュー'),
            onPressed: _loading || _error != null ? null : _openPrintPreview,
            icon: const Icon(Icons.print_outlined),
          ),
          const SkoNotificationBell(),
        ],
      ),
      body: HorizontalSwipe133(
        onPrevious: _loading ? null : () => _changeMonth(-1),
        onNext: _loading ? null : () => _changeMonth(1),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
            children: [
              _MonthHeader(
                month: _month,
                onPrevious: _loading ? () {} : () => _changeMonth(-1),
                onNext: _loading ? () {} : () => _changeMonth(1),
              ),
              if (_loading) ...[
                const SizedBox(height: 4),
                const LinearProgressIndicator(),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  SkoLanguageController.tr(_error!),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (_data.pendingDetailsUnavailable)
                const _PendingReportReadWarning(),
              const SizedBox(height: 6),
              _MonthCalendar(
                month: _month,
                data: _data,
                onDateTap: _openDailyReport,
              ),
              const SizedBox(height: 14),
              _MonthlySummary(data: _data),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loading || _error != null
                    ? null
                    : _openPrintPreview,
                icon: const Icon(Icons.print_outlined),
                label: Text(SkoLanguageController.tr('A4印刷プレビュー')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.month,
    required this.data,
    required this.onDateTap,
  });

  final DateTime month;
  final WorkerAttendanceMonth data;
  final ValueChanged<DateTime> onDateTap;

  static const _weekdaysJa = ['月', '火', '水', '木', '金', '土', '日'];
  static const _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  List<DateTime> _days() {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    final start = first.subtract(Duration(days: first.weekday - 1));
    final end = last.add(Duration(days: 7 - last.weekday));

    final result = <DateTime>[];
    for (
      var day = start;
      !day.isAfter(end);
      day = day.add(const Duration(days: 1))
    ) {
      result.add(day);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final days = _days();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.9,
              children: [
                for (final label
                    in (SkoLanguageController.isEnglish
                        ? _weekdaysEn
                        : _weekdaysJa))
                  Center(
                    child: Text(
                      SkoLanguageController.tr(label),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        height: 1.05,
                        color: label == '日'
                            ? Theme.of(context).colorScheme.error
                            : label == '土'
                            ? Colors.blue.shade700
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const Divider(height: 1),
            LayoutBuilder(
              builder: (context, constraints) {
                final cellWidth = constraints.maxWidth / 7;
                return Column(
                  children: [
                    for (var week = 0; week < days.length; week += 7)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final date in days.skip(week).take(7))
                              Expanded(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: cellWidth,
                                  ),
                                  child: _MonthCalendarCell(
                                    date: date,
                                    inMonth: date.month == month.month,
                                    day:
                                        data.days[DateTime(
                                          date.year,
                                          date.month,
                                          date.day,
                                        )],
                                    onTap:
                                        data
                                                .days[DateTime(
                                                  date.year,
                                                  date.month,
                                                  date.day,
                                                )]
                                                ?.paidLeave ==
                                            true
                                        ? () {}
                                        : () => onDateTap(date),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthCalendarCell extends StatelessWidget {
  const _MonthCalendarCell({
    required this.date,
    required this.inMonth,
    required this.day,
    required this.onTap,
  });

  final DateTime date;
  final bool inMonth;
  final WorkerAttendanceDay? day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final worked = day?.worked == true;
    final paidLeave = day?.paidLeave == true;
    final siteName = day?.destinationLabel.trim() ?? '';
    final shortSite = siteName.isEmpty
        ? ''
        : day?.routeNames.isNotEmpty == true
        ? siteName
        : siteName.characters.take(2).toString();
    final holidayName = JapanHoliday.name(date);
    final isHoliday = holidayName != null;
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Opacity(
        opacity: inMonth ? 1 : 0.35,
        child: Container(
          key: ValueKey(
            'attendance-calendar-day-${date.year}-${date.month}-${date.day}',
          ),
          margin: const EdgeInsets.all(1.5),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            border: Border.all(
              color: isToday
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).dividerColor,
              width: isToday ? 2.5 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: isHoliday || date.weekday == DateTime.sunday
                        ? Theme.of(context).colorScheme.error
                        : date.weekday == DateTime.saturday
                        ? Colors.blue.shade700
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                paidLeave
                    ? SkoLanguageController.tr("有給")
                    : worked
                    ? shortSite
                    : day?.pendingReports.isNotEmpty == true
                    ? SkoLanguageController.tr("日報")
                    : day?.hasAllowance == true
                    ? SkoLanguageController.tr("手当")
                    : SkoLanguageController.tr("休"),
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: paidLeave
                      ? Theme.of(context).colorScheme.error
                      : worked
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (day != null &&
                  (day!.overtimeHours > 0 ||
                      day!.earlyHours > 0 ||
                      day!.nightHours > 0))
                Text(
                  [
                    if (day!.overtimeHours > 0)
                      SkoLanguageController.trParams("残業{value0}h", {
                        "value0": _attendanceDetailNumber(day!.overtimeHours),
                      }),
                    if (day!.earlyHours > 0)
                      SkoLanguageController.trParams("早出{value0}h", {
                        "value0": _attendanceDetailNumber(day!.earlyHours),
                      }),
                    if (day!.nightHours > 0)
                      SkoLanguageController.trParams("夜間{value0}h", {
                        "value0": _attendanceDetailNumber(day!.nightHours),
                      }),
                  ].join(' '),
                  maxLines: 3,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              if (day?.hasAllowance == true)
                Text(
                  (day!.allowanceNames.isEmpty
                          ? <String>[_defaultAllowanceLabel(day!)]
                          : day!.allowanceNames.map(
                              (name) => day!.allowanceDisplayText(name),
                            ))
                      .join(' '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              if (day?.pendingReports.isNotEmpty == true)
                _PendingReportLabels(day: day!, compact: true),
            ],
          ),
        ),
      ),
    );
  }
}

String _attendanceDetailNumber(double value) => value
    .toStringAsFixed(2)
    .replaceFirst(RegExp(r'0+$'), '')
    .replaceFirst(RegExp(r'\.$'), '');

class _PendingReportReadWarning extends StatelessWidget {
  const _PendingReportReadWarning();
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Text(
        SkoLanguageController.tr(
          "未確定日報の残業・手当を取得できませんでした。再読込してください。確定済み記録のみ表示しています。",
        ),
        style: TextStyle(
          color: Theme.of(context).colorScheme.error,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _PendingReportLabels extends StatelessWidget {
  const _PendingReportLabels({required this.day, this.compact = false});
  final WorkerAttendanceDay day;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Text(
      day.pendingReports
          .map(
            (report) => [
              SkoLanguageController.tr("日報未確定"),
              if (!compact && report.siteName.isNotEmpty) report.siteName,
              if (report.overtimeHours > 0)
                SkoLanguageController.trParams("残業{value0}h", {
                  "value0": _attendanceDetailNumber(report.overtimeHours),
                }),
              if (report.earlyHours > 0)
                SkoLanguageController.trParams("早出{value0}h", {
                  "value0": _attendanceDetailNumber(report.earlyHours),
                }),
              if (report.nightHours > 0)
                SkoLanguageController.trParams("夜間{value0}h", {
                  "value0": _attendanceDetailNumber(report.nightHours),
                }),
              ...report.allowanceNames,
            ].join('・'),
          )
          .join('\n'),
      maxLines: compact ? 3 : null,
      overflow: compact ? TextOverflow.ellipsis : null,
      textAlign: compact ? TextAlign.center : TextAlign.start,
      style: TextStyle(
        fontSize: compact ? 8 : 11,
        color: Theme.of(context).colorScheme.tertiary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _MonthlySummary extends StatelessWidget {
  const _MonthlySummary({required this.data});

  final WorkerAttendanceMonth data;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (data.workedDays > 0)
              _SummaryPill(
                label: SkoLanguageController.tr('出勤'),
                value: SkoLanguageController.isEnglish
                    ? '${data.workedDays} days'
                    : '${data.workedDays}日',
              ),
            if (data.paidLeaveDays > 0)
              _SummaryPill(label: '有給', value: '${data.paidLeaveDays}日'),
            if (data.overtimeHours > 0)
              _SummaryPill(
                label: SkoLanguageController.tr('残業'),
                value: SkoLanguageController.isEnglish
                    ? '${_number(data.overtimeHours)} hours'
                    : '${_number(data.overtimeHours)}時間',
              ),
            if (data.earlyHours > 0)
              _SummaryPill(
                label: SkoLanguageController.tr('早出'),
                value: SkoLanguageController.isEnglish
                    ? '${_number(data.earlyHours)} hours'
                    : '${_number(data.earlyHours)}時間',
              ),
            if (data.nightHours > 0)
              _SummaryPill(
                label: SkoLanguageController.tr('夜間'),
                value: SkoLanguageController.isEnglish
                    ? '${_number(data.nightHours)} hours'
                    : '${_number(data.nightHours)}時間',
              ),
            for (final entry in data.allowanceCounts.entries)
              _SummaryPill(
                label: entry.key,
                value: '${entry.value}${data.allowanceUnits[entry.key] ?? '回'}',
              ),
          ],
        ),
      ),
    );
  }

  static String _number(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        '$label  $value',
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }
}

class WorkerAttendancePrintPreviewPage extends StatelessWidget {
  const WorkerAttendancePrintPreviewPage({
    super.key,
    required this.month,
    required this.data,
    this.workerName,
    this.reloadForPrint,
  });

  final DateTime month;
  final WorkerAttendanceMonth data;
  final String? workerName;
  final Future<WorkerAttendanceMonth> Function()? reloadForPrint;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final rows = expandedAttendanceDays(data.days.values)
      ..sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      appBar: AppBar(title: Text(SkoLanguageController.tr('A4プレビュー'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AspectRatio(
              aspectRatio: 1 / 1.414,
              child: Card(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          SkoLanguageController.isEnglish
                              ? 'Attendance  ${workerName ?? ''}  ${month.month}/${month.year}'
                              : SkoLanguageController.trParams(
                                  "出勤表  {value0}  {value1}年{value2}月",
                                  {
                                    "value0": workerName ?? '',
                                    "value1": month.year,
                                    "value2": month.month,
                                  },
                                ),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (data.workedDays > 0)
                              Text(
                                SkoLanguageController.isEnglish
                                    ? 'Attendance ${data.workedDays} days'
                                    : SkoLanguageController.trParams(
                                        "出勤 {value0}日",
                                        {"value0": data.workedDays},
                                      ),
                              ),
                            if (data.overtimeHours > 0)
                              Text(
                                SkoLanguageController.isEnglish
                                    ? 'Overtime ${_number(data.overtimeHours)} hours'
                                    : SkoLanguageController.trParams(
                                        "残業 {value0}時間",
                                        {"value0": _number(data.overtimeHours)},
                                      ),
                              ),
                            if (data.earlyHours > 0)
                              Text(
                                SkoLanguageController.isEnglish
                                    ? 'Early ${_number(data.earlyHours)} hours'
                                    : SkoLanguageController.trParams(
                                        "早出 {value0}時間",
                                        {"value0": _number(data.earlyHours)},
                                      ),
                              ),
                            if (data.nightHours > 0)
                              Text(
                                SkoLanguageController.isEnglish
                                    ? 'Night ${_number(data.nightHours)} hours'
                                    : SkoLanguageController.trParams(
                                        "夜間 {value0}時間",
                                        {"value0": _number(data.nightHours)},
                                      ),
                              ),
                            for (final entry in data.allowanceCounts.entries)
                              Text(
                                '${entry.key} ${entry.value}${data.allowanceUnits[entry.key] ?? SkoLanguageController.tr("回")}',
                              ),
                          ],
                        ),
                        const Divider(height: 20),
                        Expanded(
                          child: ListView(
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              for (final day in rows)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    [
                                      '${day.date.month}/${day.date.day} ${day.shiftLabel ?? ''}',
                                      day.paidLeave
                                          ? SkoLanguageController.tr('有給')
                                          : day.siteName ??
                                                SkoLanguageController.tr('休み'),
                                      '${_time(day.clockIn)}〜${_time(day.clockOut)}',
                                      if (day.overtimeHours > 0)
                                        SkoLanguageController.trParams(
                                          "残業{value0}時間",
                                          {
                                            "value0": _number(
                                              day.overtimeHours,
                                            ),
                                          },
                                        ),
                                      if (day.earlyHours > 0)
                                        SkoLanguageController.trParams(
                                          "早出{value0}時間",
                                          {"value0": _number(day.earlyHours)},
                                        ),
                                      if (day.nightHours > 0)
                                        SkoLanguageController.trParams(
                                          "夜間{value0}時間",
                                          {"value0": _number(day.nightHours)},
                                        ),
                                      if (day.hasAllowance)
                                        ...(day.allowanceNames.isEmpty
                                            ? <String>[
                                                SkoLanguageController.tr("手当1"),
                                              ]
                                            : day.allowanceNames.map(
                                                (name) => day
                                                    .allowanceDisplayText(name),
                                              )),
                                    ].join('  '),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const ValueKey('attendance-authorized-print'),
              onPressed: () async {
                try {
                  final current = reloadForPrint == null
                      ? data
                      : await reloadForPrint!();
                  if (!context.mounted) return;
                  await AttendancePdfService.printMonth(
                    month,
                    current,
                    workerName: workerName,
                  );
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(error.toString())));
                  }
                }
              },
              icon: const Icon(Icons.print),
              label: Text(SkoLanguageController.tr('印刷')),
            ),
          ],
        ),
      ),
    );
  }

  static String _number(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  static String _time(DateTime? value) {
    if (value == null) return '--:--';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 44),
            const SizedBox(height: 12),
            Text(
              SkoLanguageController.tr('出勤表を読み込めませんでした'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              SkoLanguageController.tr(message),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(SkoLanguageController.tr('再読み込み')),
            ),
          ],
        ),
      ),
    );
  }
}

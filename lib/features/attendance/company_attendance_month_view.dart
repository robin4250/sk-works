import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import 'company_attendance_overview.dart';
import 'attendance_week_date_label.dart';
import 'japan_holiday.dart';
import 'attendance_overview_display101.dart';

class CompanyAttendanceMonthView extends StatefulWidget {
  const CompanyAttendanceMonthView({
    super.key,
    required this.data,
    required this.onOpenPerson,
    this.today,
    this.companyName,
  });
  final CompanyAttendanceOverview data;
  final void Function(AttendanceOverviewPerson, DateTime) onOpenPerson;
  final DateTime? today;
  final String? companyName;
  @override
  State<CompanyAttendanceMonthView> createState() =>
      _CompanyAttendanceMonthViewState();
}

class _CompanyAttendanceMonthViewState
    extends State<CompanyAttendanceMonthView> {
  final _scroll = ScrollController();
  final _expanded = <int>{};
  int _filter = 0;
  Object? _positionKey;
  ModalRoute<void>? _detailRoute;
  NavigatorState? _detailNavigator;
  bool get _en => SkoLanguageController.isEnglish;
  String _tr(String ja, String en) => _en ? en : ja;
  @override
  void dispose() {
    final route = _detailRoute;
    final navigator = _detailNavigator;
    if (route != null && navigator != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator.mounted && route.isActive) navigator.removeRoute(route);
      });
    }
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CompanyAttendanceMonthView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _expanded.clear();
      _positionKey = null;
    }
  }

  List<AttendanceOverviewDisplay101> _entries(DateTime date) =>
      attendanceOverviewBySite102(
        (widget.data.days[date] ?? const <AttendanceOverviewEntry>[])
            .where(
              (e) =>
                  _filter == 0 ||
                  (_filter == 1
                      ? e.person.worker != null
                      : e.person.partner != null),
            )
            .expand(attendanceOverviewDisplay101)
            .toList(),
      );

  String _hoverDetails(AttendanceOverviewDisplay101 entry) {
    final day = entry.day;
    final allowances = entry.allowances;
    final hasAllowance = entry.hasAllowance;
    String hours(double value) => value == value.truncateToDouble()
        ? value.toInt().toString()
        : value.toString();
    return [
      entry.person.name,
      entry.person.worker != null &&
              widget.companyName?.trim().isNotEmpty == true
          ? widget.companyName!.trim()
          : entry.person.companyLabel,
      '${_tr('勤務', 'Work')}: ${entry.workLabel(english: _en)}',
      '${_tr('現場', 'Site')}: ${entry.siteLabel.isEmpty ? _tr('未登録', 'Not recorded') : entry.siteLabel}',
      '${_tr('手当', 'Allowances')}: ${allowances.isNotEmpty
          ? allowances.join('、')
          : hasAllowance
          ? _tr('あり（項目名未登録）', 'Recorded (label unavailable)')
          : _tr('なし', 'None')}',
      '${_tr('残業', 'Overtime')}: ${hours(day.overtimeHours)}${_tr('時間', ' hours')}',
      if (day.earlyHours > 0)
        '${_tr('早出', 'Early')}: ${hours(day.earlyHours)}${_tr('時間', ' hours')}',
      if (entry.sharedAllowances.isNotEmpty || entry.sharedAllowanceAmount)
        '${_tr('当日共通の手当', 'Shared day allowances')}: ${entry.sharedAllowances.isEmpty ? _tr('あり（勤務別の内訳なし）', 'Recorded (not allocated by shift)') : entry.sharedAllowances.join('、')}',
    ].join('\n');
  }

  void _detail(AttendanceOverviewDisplay101 entry) {
    final day = entry.day;
    final allowances = <String>{
      ...day.allowanceNames,
      ...day.companyAllowanceSelections.map((item) => item.nameSnapshot),
      for (final shift in day.shifts) ...shift.allowanceNames,
    }.map((name) => name.trim()).where((name) => name.isNotEmpty).toSet();
    final hasAllowance =
        day.hasAllowance || day.shifts.any((shift) => shift.allowanceYen > 0);
    showTaskSheetPage<void>(
      pageTitle: _tr('勤務詳細', 'Work details'),
      context: context,
      isScrollControlled: true,
      builder: (context) {
        _detailRoute = ModalRoute.of<void>(context);
        _detailNavigator = Navigator.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CompanyLogoText113(
                  entry.person.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                CompanyLogoText113(
                  entry.person.worker != null
                      ? _tr('自社', 'Own company')
                      : entry.person.companyLabel,
                ),
                CompanyLogoText113('${day.date.year}/${day.date.month}/${day.date.day}'),
                CompanyLogoText113(entry.workLabel(english: _en)),
                const Divider(),
                if (day.shifts.isNotEmpty) ...[
                  for (final shift in day.shifts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CompanyLogoText113(
                            '${shift.category.label(english: _en)} · ${shift.siteName ?? day.destinationLabel}\n'
                            '${_tr('人工', 'Man-days')}: ${shift.manDays}  '
                            '${_tr('残業', 'Overtime')}: ${shift.overtimeHours}h  '
                            '${_tr('早出', 'Early')}: ${shift.earlyHours}h',
                          ),
                          if (shift.allowanceNames.isNotEmpty)
                            CompanyLogoText113(
                              '${_tr('手当', 'Allowances')}: ${shift.allowanceNames.join('、')}',
                            ),
                        ],
                      ),
                    ),
                ] else ...[
                  CompanyLogoText113(day.destinationLabel),
                  CompanyLogoText113('${_tr('人工', 'Man-days')}: ${day.manDays}'),
                  CompanyLogoText113(
                    '${_tr('残業', 'Overtime')}: ${day.overtimeHours}h  ${_tr('早出', 'Early')}: ${day.earlyHours}h',
                  ),
                ],
                CompanyLogoText113(
                  '${_tr('当日の手当', 'Day allowances')}: '
                  '${allowances.isNotEmpty
                      ? allowances.join('、')
                      : hasAllowance
                      ? _tr('あり（項目名未登録）', 'Recorded (label unavailable)')
                      : _tr('なし', 'None')}',
                ),
                if (entry.sharedAllowances.isNotEmpty ||
                    entry.sharedAllowanceAmount)
                  CompanyLogoText113(
                    '${_tr('当日共通の手当', 'Shared day allowances')}: ${entry.sharedAllowances.isEmpty ? _tr('あり（勤務別の内訳なし）', 'Recorded (not allocated by shift)') : entry.sharedAllowances.join('、')}',
                  ),
                if (day.clockIn != null)
                  CompanyLogoText113(
                    '${_tr('出勤', 'Clock-in')}: ${TimeOfDay.fromDateTime(day.clockIn!).format(context)}',
                  ),
                if (day.clockOut != null)
                  CompanyLogoText113(
                    '${_tr('退勤', 'Clock-out')}: ${TimeOfDay.fromDateTime(day.clockOut!).format(context)}',
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onOpenPerson(entry.person, day.date);
                  },
                  icon: const Icon(Icons.open_in_new),
                  label: CompanyLogoText113(_tr('個人の出勤表を開く', 'Open individual attendance')),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      _detailRoute = null;
      _detailNavigator = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final month = widget.data.month;
    final today = widget.today ?? DateTime.now();
    final current = today.year == month.year && today.month == month.month;
    final target = current ? today.day - 1 : 0;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: _filter,
                  items: [
                    for (final pair in [
                      (0, _tr('全員', 'Everyone')),
                      (1, _tr('社員', 'Employees')),
                      (2, _tr('協力・共有会社', 'Partners / shared')),
                    ])
                      DropdownMenuItem(value: pair.$1, child: CompanyLogoText113(pair.$2)),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _filter = v;
                        _positionKey = null;
                        _expanded.clear();
                      });
                    }
                  },
                ),
              ),
              if (current)
                TextButton.icon(
                  key: const ValueKey('overview-today'),
                  onPressed: () => setState(() => _positionKey = null),
                  icon: const Icon(Icons.today),
                  label: CompanyLogoText113(_tr('今日', 'Today')),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
          child: Wrap(
            spacing: 18,
            runSpacing: 4,
            children: [
              CompanyLogoText113(_tr('□：手当', '□: allowance')),
              CompanyLogoText113(_tr('下線：残業・早出のみ', 'Underline: overtime / early work only')),
              CompanyLogoText113(_tr('反転：夜勤', 'Inverted: night shift')),
              CompanyLogoText113(
                _tr(
                  '太字の□：手当＋残業・早出',
                  'Bold box: allowance + overtime / early work',
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final contentWidth = math.max(64.0, box.maxWidth - 84);
              final nameStyle = DefaultTextStyle.of(context).style
                  .merge(Theme.of(context).textTheme.labelLarge)
                  .copyWith(fontSize: 14);
              final spacePainter = TextPainter(
                text: TextSpan(text: ' ', style: nameStyle),
                textScaler: MediaQuery.textScalerOf(context),
                textDirection: Directionality.of(context),
              )..layout();
              final siteSpace = spacePainter.width;
              spacePainter.dispose();
              double gap(List<AttendanceOverviewDisplay101> entries, int i) =>
                  i > 0 && entries[i - 1].siteLabel != entries[i].siteLabel
                  ? siteSpace
                  : 0;
              final nameWidths = <String, double>{};
              for (final person in widget.data.people) {
                final painter = TextPainter(
                  text: TextSpan(
                    text: widget.data.labels[person.id] ?? person.name,
                    style: nameStyle.copyWith(fontWeight: FontWeight.w800),
                  ),
                  textScaler: MediaQuery.textScalerOf(context),
                  textDirection: Directionality.of(context),
                  maxLines: 1,
                )..layout();
                nameWidths[person.id] = math.min(
                  contentWidth,
                  math.max(32.0, painter.width.ceilToDouble() + 14),
                );
                painter.dispose();
              }
              final layouts = List.generate(days, (index) {
                final entries = _entries(
                  DateTime(month.year, month.month, index + 1),
                );
                var lines = 1;
                var used = 0.0;
                var cutoff = entries.length;
                for (var i = 0; i < entries.length; i++) {
                  final width = math.min(
                    contentWidth,
                    nameWidths[entries[i].person.id]! + gap(entries, i),
                  );
                  if (used > 0 && used + width > contentWidth) {
                    lines++;
                    used = 0;
                  }
                  if (lines > 5 && cutoff == entries.length) cutoff = i;
                  used += width;
                }
                return (lines: lines, cutoff: cutoff);
              });
              final nameHeight = math.max(36.0, 28.0 * scale);
              double rowHeight(int index) {
                final lines = layouts[index].lines;
                final date = DateTime(month.year, month.month, index + 1);
                final dateHeight =
                    (current && index == target ? 68 : 48) +
                    (JapanHoliday.name(date) == null ? 0 : 8);
                return math.max(
                      dateHeight * scale,
                      8 +
                          nameHeight *
                              (_expanded.contains(index)
                                  ? math.max(1, lines)
                                  : math.max(1, math.min(5, lines))) +
                          (lines > 5 ? 36 * scale : 0),
                    ) +
                    2;
              }

              final key = (
                widget.data,
                box.maxWidth,
                box.maxHeight,
                scale,
                _filter,
              );
              if (_positionKey != key) {
                _positionKey = key;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted || !_scroll.hasClients || _positionKey != key) {
                    return;
                  }
                  var offset = 0.0;
                  for (var i = 0; i < target; i++) {
                    offset += rowHeight(i);
                  }
                  // Half-viewport padding allows even the first/last date to center.
                  offset += rowHeight(target) / 2;
                  _scroll.jumpTo(
                    offset.clamp(0.0, _scroll.position.maxScrollExtent),
                  );
                });
              }
              return ListView(
                key: const ValueKey('company-month-days'),
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(
                  8,
                  box.maxHeight / 2,
                  8,
                  box.maxHeight / 2,
                ),
                children: List.generate(days, (index) {
                  final date = DateTime(month.year, month.month, index + 1);
                  final entries = _entries(date);
                  final expanded = _expanded.contains(index);
                  final more = entries.length > layouts[index].cutoff;
                  final visible = expanded
                      ? entries
                      : entries.take(layouts[index].cutoff).toList();
                  final isToday = current && date.day == today.day;
                  final names = _en
                      ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                      : const ['月', '火', '水', '木', '金', '土', '日'];
                  return SizedBox(
                    height: rowHeight(index),
                    key: ValueKey('overview-day-${date.day}'),
                    child: Card(
                      color: isToday
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      margin: const EdgeInsets.only(bottom: 2),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 48,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AttendanceWeekDateLabel(
                                    date: date,
                                    weekday: names[date.weekday - 1],
                                    holidayName: JapanHoliday.name(date),
                                    compact: true,
                                  ),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: CompanyLogoText113(
                                      _tr(
                                        '${entries.map((e) => e.person.id).toSet().length}人',
                                        '${entries.map((e) => e.person.id).toSet().length} people',
                                      ),
                                      maxLines: 1,
                                    ),
                                  ),
                                  if (isToday)
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: CompanyLogoText113(
                                        _tr('今日', 'Today'),
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (entries.isEmpty)
                                    CompanyLogoText113(
                                      _tr('出勤記録なし', 'No attendance records'),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  Wrap(
                                    spacing: 0,
                                    children: [
                                      for (var i = 0; i < visible.length; i++)
                                        Builder(
                                          builder: (context) {
                                            final entry = visible[i];
                                            return SizedBox(
                                              width: math.min(
                                                contentWidth,
                                                nameWidths[entry.person.id]! +
                                                    gap(visible, i),
                                              ),
                                              height: nameHeight,
                                              child: Padding(
                                                padding: EdgeInsets.only(
                                                  left: gap(visible, i),
                                                  right: 2,
                                                ),
                                                child: Tooltip(
                                                  message: _hoverDetails(entry),
                                                  waitDuration: const Duration(
                                                    milliseconds: 350,
                                                  ),
                                                  child: TextButton(
                                                    key: ValueKey(
                                                      'overview-person-${date.day}-${entry.person.id}${entry.keySuffix}',
                                                    ),
                                                    style: TextButton.styleFrom(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 2,
                                                          ),
                                                      foregroundColor:
                                                          entry.night
                                                          ? Theme.of(context)
                                                                .colorScheme
                                                                .onPrimary
                                                          : Theme.of(context)
                                                                .colorScheme
                                                                .primary,
                                                      backgroundColor:
                                                          entry.night
                                                          ? Theme.of(context)
                                                                .colorScheme
                                                                .primary
                                                          : null,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              2,
                                                            ),
                                                        side:
                                                            entry.boxed &&
                                                                !entry.night
                                                            ? BorderSide(
                                                                color: Theme.of(
                                                                  context,
                                                                ).colorScheme.primary,
                                                                width: 1.2,
                                                              )
                                                            : BorderSide.none,
                                                      ),
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      minimumSize: Size.zero,
                                                      tapTargetSize:
                                                          MaterialTapTargetSize
                                                              .shrinkWrap,
                                                    ),
                                                    onPressed: () =>
                                                        _detail(entry),
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 2,
                                                            vertical: 1,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              1,
                                                            ),
                                                        border: Border.all(
                                                          color:
                                                              entry.boxed &&
                                                                  entry.night
                                                              ? Theme.of(
                                                                      context,
                                                                    )
                                                                    .colorScheme
                                                                    .onPrimary
                                                              : Colors
                                                                    .transparent,
                                                          width: 1.2,
                                                        ),
                                                      ),
                                                      child: CompanyLogoText113(
                                                        widget.data.labels[entry
                                                                .person
                                                                .id] ??
                                                            entry.person.name,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: nameStyle.copyWith(
                                                          color: entry.night
                                                              ? Theme.of(
                                                                      context,
                                                                    )
                                                                    .colorScheme
                                                                    .onPrimary
                                                              : Theme.of(
                                                                      context,
                                                                    )
                                                                    .colorScheme
                                                                    .primary,
                                                          fontWeight: entry.bold
                                                              ? FontWeight.w800
                                                              : FontWeight.w500,
                                                          decoration:
                                                              entry.underline
                                                              ? TextDecoration
                                                                    .underline
                                                              : TextDecoration
                                                                    .none,
                                                          decorationColor:
                                                              entry.night
                                                              ? Theme.of(
                                                                      context,
                                                                    )
                                                                    .colorScheme
                                                                    .onPrimary
                                                              : Theme.of(
                                                                      context,
                                                                    )
                                                                    .colorScheme
                                                                    .primary,
                                                          decorationThickness:
                                                              1.5,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                    ],
                                  ),
                                  if (more)
                                    SizedBox(
                                      height: 36 * scale,
                                      child: TextButton(
                                        key: ValueKey(
                                          'overview-expand-${date.day}',
                                        ),
                                        onPressed: () => setState(() {
                                          expanded
                                              ? _expanded.remove(index)
                                              : _expanded.add(index);
                                        }),
                                        child: CompanyLogoText113(
                                          expanded
                                              ? _tr('折り畳む', 'Collapse')
                                              : _tr(
                                                  'ほか${entries.length - visible.length}件を表示',
                                                  'Show ${entries.length - visible.length} more',
                                                ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ],
    );
  }
}

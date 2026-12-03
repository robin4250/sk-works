import 'package:flutter/material.dart';

import '../../international/language_controller.dart';

/// Display input only. Callers must supply the authorized company/day snapshot.
/// Plans do not create attendance, payroll or invoice records.
class ShiftDayTimelineEntry133 {
  const ShiftDayTimelineEntry133({
    required this.workerId,
    required this.workerName,
    required this.siteId,
    required this.siteName,
    required this.startMinute,
    required this.endMinute,
    this.memo = '',
    this.actual = false,
  });

  final String workerId, workerName, siteId, siteName, memo;
  final int startMinute, endMinute;
  final bool actual;

  int get end => endMinute < startMinute ? endMinute + 1440 : endMinute;
  bool get hasTime =>
      startMinute >= 0 &&
      startMinute < 1440 &&
      endMinute >= 0 &&
      endMinute < 1440 &&
      startMinute != endMinute;
}

class ShiftTimeBand133 {
  const ShiftTimeBand133(this.start, this.end, this.entries);
  final int start, end;
  final List<ShiftDayTimelineEntry133> entries;
  int get peopleCount => entries.map((e) => e.workerId).toSet().length;
}

/// Half-open intervals: an employee leaving at 09:00 does not overlap one
/// arriving at 09:00. Event boundaries preserve half-hour and overnight shifts.
List<ShiftTimeBand133> shiftTimeBands133(
  List<ShiftDayTimelineEntry133> entries,
) {
  final timed = entries.where((e) => e.hasTime).toList();
  final points = timed.expand((e) => [e.startMinute, e.end]).toSet().toList()
    ..sort();
  return [
    for (var i = 0; i + 1 < points.length; i++)
      ShiftTimeBand133(
        points[i],
        points[i + 1],
        List.unmodifiable(
          timed.where((e) => e.startMinute <= points[i] && e.end > points[i]),
        ),
      ),
  ];
}

String shiftMinuteLabel133(int minute) {
  final prefix = minute >= 1440 ? SkoLanguageController.tr('翌日') : '';
  return '$prefix${(minute % 1440 ~/ 60).toString().padLeft(2, '0')}:'
      '${(minute % 60).toString().padLeft(2, '0')}';
}

enum ShiftDayDisplay133 { site, time }

/// Both views use one already-loaded snapshot; switching performs no requests.
class ShiftDayTimeline133 extends StatefulWidget {
  const ShiftDayTimeline133({super.key, required this.entries});
  final List<ShiftDayTimelineEntry133> entries;

  @override
  State<ShiftDayTimeline133> createState() => _ShiftDayTimeline133State();
}

class _ShiftDayTimeline133State extends State<ShiftDayTimeline133> {
  ShiftDayDisplay133 _display = ShiftDayDisplay133.site;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final entries = [...widget.entries]
      ..sort((a, b) => a.workerName.compareTo(b.workerName));
    final sites = <String, List<ShiftDayTimelineEntry133>>{};
    final timed = entries.where((e) => e.hasTime).toList();
    final first = timed.isEmpty
        ? 6 * 60
        : timed.map((e) => e.startMinute).reduce((a, b) => a < b ? a : b) ~/
              60 *
              60;
    final last = timed.isEmpty
        ? 18 * 60
        : (timed.map((e) => e.end).reduce((a, b) => a > b ? a : b) / 60)
                  .ceil() *
              60;
    for (final entry in entries) {
      sites.putIfAbsent(entry.siteId, () => []).add(entry);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<ShiftDayDisplay133>(
          segments: [
            ButtonSegment(
              value: ShiftDayDisplay133.site,
              icon: const Icon(Icons.apartment),
              label: Text(SkoLanguageController.tr('現場別')),
            ),
            ButtonSegment(
              value: ShiftDayDisplay133.time,
              icon: const Icon(Icons.schedule),
              label: Text(SkoLanguageController.tr('時間ごと')),
            ),
          ],
          selected: {_display},
          onSelectionChanged: (value) =>
              setState(() => _display = value.single),
        ),
        const SizedBox(height: 16),
        if (entries.isEmpty)
          Text(SkoLanguageController.tr('この日のシフトはありません。'))
        else if (_display == ShiftDayDisplay133.site)
          for (final site in sites.values) ...[
            Text(
              site.first.siteName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _SiteTimeChart133(entries: site, first: first, last: last),
            const SizedBox(height: 20),
          ]
        else ...[
          for (final band in shiftTimeBands133(entries)) ...[
            _TimeBandView133(
              band: band,
              total: entries.map((e) => e.workerId).toSet().length,
            ),
            const SizedBox(height: 16),
          ],
          if (entries.any((e) => !e.hasTime))
            Text(SkoLanguageController.tr('時間未設定')),
          for (final entry in entries.where((e) => !e.hasTime))
            _ShiftName133(entry: entry),
        ],
      ],
    );
  }
}

class _ShiftName133 extends StatelessWidget {
  const _ShiftName133({required this.entry});
  final ShiftDayTimelineEntry133 entry;
  @override
  Widget build(BuildContext context) {
    final name = Text(
      entry.workerName,
      style: TextStyle(
        decoration: entry.memo.trim().isEmpty ? null : TextDecoration.underline,
      ),
    );
    if (entry.memo.trim().isEmpty) return name;
    return InkWell(
      onTap: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(entry.workerName),
          content: SingleChildScrollView(child: Text(entry.memo)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(SkoLanguageController.tr('閉じる')),
            ),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: name,
      ),
    );
  }
}

class _SiteTimeChart133 extends StatelessWidget {
  const _SiteTimeChart133({
    required this.entries,
    required this.first,
    required this.last,
  });
  final List<ShiftDayTimelineEntry133> entries;
  final int first, last;
  @override
  Widget build(BuildContext context) {
    final span = last - first;
    final colors = Theme.of(context).colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final labels = [
      for (var i = 0; i <= 4; i++)
        shiftMinuteLabel133(first + (span * i / 4).round()),
    ];
    var widestTick = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: Theme.of(context).textTheme.labelSmall,
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      if (painter.width > widestTick) widestTick = painter.width;
      painter.dispose();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final tickMinimum = 120.0 * scale + widestTick * 5 + 32;
        final minimumWidth = tickMinimum > 520.0 * scale
            ? tickMinimum
            : 520.0 * scale;
        final width = constraints.maxWidth < minimumWidth
            ? minimumWidth
            : constraints.maxWidth;
        final nameWidth = 120.0 * scale;
        final chartWidth = width - nameWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(width: nameWidth),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var i = 0; i <= 4; i++)
                            Text(
                              shiftMinuteLabel133(
                                first + (span * i / 4).round(),
                              ),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                for (final entry in entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: nameWidth,
                          child: _ShiftName133(entry: entry),
                        ),
                        if (!entry.hasTime)
                          Expanded(
                            child: Text(SkoLanguageController.tr('時間未設定')),
                          )
                        else
                          SizedBox(
                            width: chartWidth,
                            height: 40 + 24 * scale,
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: 14,
                                  child: Container(
                                    height: 24,
                                    color: colors.surfaceContainerHighest,
                                  ),
                                ),
                                Positioned(
                                  left:
                                      (entry.startMinute - first) /
                                      span *
                                      chartWidth,
                                  width:
                                      (entry.end - entry.startMinute) /
                                      span *
                                      chartWidth,
                                  top: 14,
                                  child: Semantics(
                                    label:
                                        '${entry.workerName} ${shiftMinuteLabel133(entry.startMinute)}–${shiftMinuteLabel133(entry.end)}',
                                    child: Container(
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: entry.actual
                                            ? colors.tertiary
                                            : colors.primary,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  top: 36,
                                  child: Text(
                                    '${shiftMinuteLabel133(entry.startMinute)}–${shiftMinuteLabel133(entry.end)} · ${SkoLanguageController.tr(entry.actual ? '実績' : '予定')}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TimeBandView133 extends StatelessWidget {
  const _TimeBandView133({required this.band, required this.total});
  final ShiftTimeBand133 band;
  final int total;
  @override
  Widget build(BuildContext context) {
    final people = <String, List<ShiftDayTimelineEntry133>>{};
    for (final entry in band.entries) {
      people.putIfAbsent(entry.workerId, () => []).add(entry);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${shiftMinuteLabel133(band.start)}–${shiftMinuteLabel133(band.end)}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: total == 0 ? 0 : band.peopleCount / total,
          minHeight: 10,
          color: Theme.of(context).colorScheme.primary,
          backgroundColor: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest,
        ),
        const SizedBox(height: 6),
        Text(
          SkoLanguageController.trParams('{value0}人', {
            'value0': band.peopleCount,
          }),
        ),
        for (final entries in people.values)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              _ShiftName133(entry: entries.first),
              Text(
                entries.map((e) => e.siteName).toSet().join(' / '),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
      ],
    );
  }
}

class ShiftDayPage133 extends StatelessWidget {
  const ShiftDayPage133({super.key, required this.date, required this.entries});
  final DateTime date;
  final List<ShiftDayTimelineEntry133> entries;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(SkoLanguageController.tr('シフト表'))),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              SkoLanguageController.trParams('{value0}年{value1}月{value2}日', {
                'value0': date.year,
                'value1': date.month,
                'value2': date.day,
              }),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            ShiftDayTimeline133(entries: entries),
          ],
        ),
      ),
    ),
  );
}

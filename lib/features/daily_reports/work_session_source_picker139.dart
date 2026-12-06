import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import '../../widgets/choice_wheel135.dart';
import 'work_session_report_repository139.dart';

String _t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
String _date(DateTime d) => '${d.month}/${d.day}';
String _time(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String workSessionSourceLabel139(WorkSessionSource139 source) {
  final start = source.actualStart.toUtc().add(const Duration(hours: 9));
  final end = source.actualEnd?.toUtc().add(const Duration(hours: 9));
  final endText = end == null
      ? _t('勤務中', 'Working')
      : '${_date(end) == _date(start) ? '' : '${_date(end)} '}${_time(end)}';
  return '${_date(start)} ${_time(start)}〜$endText · ${_t('出勤記録${source.occurrence}回目', 'Clock-in record ${source.occurrence}')}';
}

/// Read-only intent selection. One employee may offer multiple source IDs, but
/// this report receives one explicit source per employee. Ordinals need not match.
Future<Set<String>?> chooseWorkSessionSources139(
  BuildContext context, {
  required WorkSessionCandidates139 candidates,
  required bool Function() isCurrent,
  bool preserveExisting = false,
  bool showAllMembers = false,
}) async {
  if (!isCurrent()) return null;
  final groups = <String, List<WorkSessionSource139>>{};
  for (final item in candidates.sources) {
    groups.putIfAbsent(item.workerId, () => []).add(item);
  }
  final anchor = candidates.sources.singleWhere(
    (s) => s.sourceId == candidates.anchorSourceId,
  );
  final selected = <String, String>{anchor.workerId: anchor.sourceId};
  final excluded = <String>{};
  for (final entry in groups.entries) {
    if (entry.key == anchor.workerId) continue;
    final saved = entry.value
        .where((s) => candidates.currentSourceIds.contains(s.sourceId))
        .toList();
    if (preserveExisting && candidates.currentReportId != null) {
      if (saved.length == 1) {
        selected[entry.key] = saved.single.sourceId;
      } else {
        excluded.add(entry.key);
      }
    } else if (entry.value.length == 1) {
      selected[entry.key] = entry.value.single.sourceId;
    } else if (saved.length == 1) {
      selected[entry.key] = saved.single.sourceId;
    }
  }
  final ambiguous = groups.entries
      .where((g) => g.key != anchor.workerId && (showAllMembers || g.value.length > 1))
      .toList();
  if (ambiguous.isEmpty) {
    return isCurrent() ? Set.unmodifiable(selected.values) : null;
  }
  return showDialog<Set<String>>(
    context: context,
    builder: (_) => _SourceChoices139(
      anchor: anchor,
      ambiguous: ambiguous,
      selected: selected,
      excluded: excluded,
      isCurrent: isCurrent,
    ),
  );
}

class _SourceChoices139 extends StatefulWidget {
  const _SourceChoices139({
    required this.anchor,
    required this.ambiguous,
    required this.selected,
    required this.excluded,
    required this.isCurrent,
  });
  final WorkSessionSource139 anchor;
  final List<MapEntry<String, List<WorkSessionSource139>>> ambiguous;
  final Map<String, String> selected;
  final Set<String> excluded;
  final bool Function() isCurrent;
  @override
  State<_SourceChoices139> createState() => _SourceChoices139State();
}

class _SourceChoices139State extends State<_SourceChoices139> {
  Future<void> select(
    MapEntry<String, List<WorkSessionSource139>> member,
  ) async {
    if (member.value.length == 1) {
      if (!widget.isCurrent()) return;
      setState(() {
        if (widget.selected.remove(member.key) != null) {
          widget.excluded.add(member.key);
        } else {
          widget.excluded.remove(member.key);
          widget.selected[member.key] = member.value.single.sourceId;
        }
      });
      return;
    }
    final id = await showChoiceWheel135(
      context,
      title: _t(
        '${member.value.first.workerName}さんの勤務',
        '${member.value.first.workerName} · Work session',
      ),
      items: [
        for (final s in member.value)
          ChoiceWheelItem135(
            id: s.sourceId,
            label: workSessionSourceLabel139(s),
          ),
        ChoiceWheelItem135(
          id: 'exclude',
          label: _t('今回は含めない', 'Do not include this person'),
        ),
      ],
      initialId:
          widget.selected[member.key] ??
          (widget.excluded.contains(member.key) ? 'exclude' : null),
    );
    if (!mounted || !widget.isCurrent() || id == null) return;
    setState(() {
      widget.selected.remove(member.key);
      widget.excluded.remove(member.key);
      if (id == 'exclude') {
        widget.excluded.add(member.key);
      } else {
        widget.selected[member.key] = id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final complete = widget.ambiguous.every(
      (g) =>
          widget.selected.containsKey(g.key) || widget.excluded.contains(g.key),
    );
    return AlertDialog(
      title: Text(_t('勤務を選ぶ', 'Choose a work session')),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.anchor.workerName}：${workSessionSourceLabel139(widget.anchor)}',
              ),
              for (final group in widget.ambiguous)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          group.value.first.workerName,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          widget.selected[group.key] != null
                              ? workSessionSourceLabel139(
                                  group.value.singleWhere(
                                    (s) =>
                                        s.sourceId ==
                                        widget.selected[group.key],
                                  ),
                                )
                              : widget.excluded.contains(group.key)
                              ? _t('今回は含めません', 'Not included')
                              : _t('勤務を選んでください', 'Choose a work session'),
                        ),
                        OutlinedButton(
                          key: ValueKey('choose-source139/${group.key}'),
                          onPressed: () => select(group),
                          child: Text(group.value.length == 1
                              ? widget.selected.containsKey(group.key)
                                  ? _t('今回は含めない', 'Exclude')
                                  : _t('追加', 'Include')
                              : _t('勤務を選ぶ', 'Choose a work session')),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(_t('戻る', 'Back')),
        ),
        FilledButton(
          key: const ValueKey('confirm-sources139'),
          onPressed: !complete
              ? null
              : () {
                  Navigator.pop(
                    context,
                    widget.isCurrent()
                        ? Set<String>.unmodifiable(widget.selected.values)
                        : null,
                  );
                },
          child: Text(_t('この勤務で進む', 'Continue with these sessions')),
        ),
      ],
    );
  }
}

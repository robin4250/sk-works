import 'dart:async';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import 'shift_schedule_repository133.dart';
import 'shift_schedule_page133.dart';
import 'shift_day_timeline133.dart';

/// Used only on the caller's own attendance sheet. Actual days suppress plans;
/// neither this projection nor the source plan mutates attendance/payroll data.
class OwnShiftPlans133 extends StatefulWidget {
  const OwnShiftPlans133({
    super.key,
    required this.month,
    required this.actualDates,
    this.repository,
  });
  final DateTime month;
  final Set<DateTime> actualDates;
  final ShiftScheduleGateway133? repository;
  @override
  State<OwnShiftPlans133> createState() => _OwnShiftPlans133State();
}

class _OwnShiftPlans133State extends State<OwnShiftPlans133> {
  late final _repository =
      widget.repository ?? ShiftScheduleRepository133.maybeCreate();
  ShiftScheduleSnapshot133? _data;
  String? _error;
  StreamSubscription<void>? _auth;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _auth = _repository?.authChanges.listen((_) {
      _generation++;
      if (mounted) setState(() => _data = null);
    });
    _load();
  }

  @override
  void didUpdateWidget(covariant OwnShiftPlans133 old) {
    super.didUpdateWidget(old);
    if (widget.month.year != old.month.year ||
        widget.month.month != old.month.month) {
      _load();
    }
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_auth?.cancel());
    if (widget.repository == null) _repository?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    _data = null;
    _error = null;
    try {
      final data = await _repository?.load(widget.month);
      if (mounted && generation == _generation) setState(() => _data = data);
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = 'シフトを読み込めません。利用設定や所属を確認して再読み込みしてください。');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final actual = widget.actualDates.map(shiftDate133).toSet();
    final plans =
        data?.plans
            .where(
              (p) =>
                  data.ownWorkers.contains(p.workerId) &&
                  !actual.contains(shiftDate133(p.day)) &&
                  !data.hasActual(p),
            )
            .toList() ??
        <ShiftPlan133>[];
    if (_repository == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          title: Text(SkoLanguageController.tr('シフト表')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => ShiftSchedulePage133(
                  initialMonth: widget.month,
                  companyId: data?.companyId,
                ),
              ),
            );
            if (mounted) await _load();
          },
        ),
        if (_error != null)
          TextButton(
            onPressed: _load,
            child: Text(SkoLanguageController.tr('シフトを再読み込み')),
          ),
        for (final p in plans)
          ListTile(
            leading: Icon(
              Icons.event_note,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(
              '${p.day.month}/${p.day.day} ${data!.sites[p.siteId]}',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
            subtitle: Text(
              '${SkoLanguageController.tr('予定')} ${shiftMinuteLabel133(p.startMinute)}–${shiftMinuteLabel133(p.endMinute < p.startMinute ? p.endMinute + 1440 : p.endMinute)}',
            ),
            onTap: p.memo.trim().isEmpty
                ? null
                : () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(SkoLanguageController.tr('メモ')),
                      content: Text(p.memo),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(SkoLanguageController.tr('閉じる')),
                        ),
                      ],
                    ),
                  ),
          ),
      ],
    );
  }
}

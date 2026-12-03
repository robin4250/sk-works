import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../international/language_controller.dart';

/// Picking a value is an explicit choice. Merely opening/cancelling the picker
/// cannot turn an unknown duration into zero or round an existing stored value.
Future<double?> showDurationWheel134(
  BuildContext context, {
  required String title,
  required double? initialHours,
}) async {
  if (initialHours != null &&
      (!initialHours.isFinite || initialHours < 0 || initialHours > 24)) {
    throw ArgumentError.value(initialHours, 'initialHours');
  }
  final initialMinutes = ((initialHours ?? 0) * 60).floor();
  final picked = await showDialog<_WheelValue134>(
    context: context,
    useRootNavigator: false,
    routeSettings: const RouteSettings(name: 'sko-time-wheel134'),
    builder: (_) => _TimeWheelDialog134(
      title: title,
      hours: initialMinutes ~/ 60,
      minutes: initialMinutes % 60 ~/ 15 * 15,
      duration: true,
      originalHours: initialHours,
    ),
  );
  if (picked == null) return null;
  if (!picked.changed && initialHours != null) return initialHours;
  return (picked.hours * 60 + picked.minutes) / 60;
}

Future<TimeOfDay?> showClockWheel134(
  BuildContext context, {
  required String title,
  required TimeOfDay initialTime,
}) async {
  final picked = await showDialog<_WheelValue134>(
    context: context,
    useRootNavigator: false,
    routeSettings: const RouteSettings(name: 'sko-time-wheel134'),
    builder: (_) => _TimeWheelDialog134(
      title: title,
      hours: initialTime.hour,
      minutes: initialTime.minute,
      duration: false,
    ),
  );
  return picked == null
      ? null
      : TimeOfDay(hour: picked.hours, minute: picked.minutes);
}

class _WheelValue134 {
  const _WheelValue134(this.hours, this.minutes, this.changed);
  final int hours, minutes;
  final bool changed;
}

class _TimeWheelDialog134 extends StatefulWidget {
  const _TimeWheelDialog134({
    required this.title,
    required this.hours,
    required this.minutes,
    required this.duration,
    this.originalHours,
  });
  final String title;
  final int hours, minutes;
  final bool duration;
  final double? originalHours;
  @override
  State<_TimeWheelDialog134> createState() => _TimeWheelDialog134State();
}

class _TimeWheelDialog134State extends State<_TimeWheelDialog134> {
  late int _hours = widget.hours;
  late int _minutes = widget.minutes;
  bool _changed = false;
  late final _hoursController = FixedExtentScrollController(
    initialItem: widget.hours,
  );
  late final _minutesController = FixedExtentScrollController(
    initialItem: widget.duration ? widget.minutes ~/ 15 : widget.minutes,
  );
  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final theme = Theme.of(context);
    final valid = !widget.duration || _hours * 60 + _minutes <= 1440;
    final extent = 44.0 * MediaQuery.textScalerOf(context).scale(16) / 16;
    final original = widget.originalHours;
    // Payroll storage uses hundredths of an hour. Quarter-hour choices are exact
    // in that contract; legacy values are retained unless explicitly changed.
    final fractionalMinute =
        original != null &&
        ((original * 4) - (original * 4).round()).abs() > 0.0000001;
    Widget wheel({
      required String key,
      required String label,
      required int count,
      required FixedExtentScrollController controller,
      required ValueChanged<int> onChanged,
      int step = 1,
    }) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(SkoLanguageController.tr(label)),
          SizedBox(
            height: extent * 3,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: theme.brightness,
                primaryColor: theme.colorScheme.primary,
              ),
              child: CupertinoPicker(
                key: ValueKey(key),
                itemExtent: extent,
                scrollController: controller,
                useMagnifier: true,
                magnification: 1.1,
                onSelectedItemChanged: onChanged,
                children: [
                  for (var i = 0; i < count; i++)
                    Center(
                      child: Text(
                        (i * step).toString().padLeft(2, '0'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return AlertDialog(
      title: Text(SkoLanguageController.tr(widget.title)),
      scrollable: true,
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                wheel(
                  key: 'time-wheel-hours134',
                  label: widget.duration ? '時間' : '時',
                  count: widget.duration ? 25 : 24,
                  controller: _hoursController,
                  onChanged: (value) => setState(() {
                    _hours = value;
                    _changed = true;
                  }),
                ),
                wheel(
                  key: 'time-wheel-minutes134',
                  label: '分',
                  count: widget.duration ? 4 : 60,
                  step: widget.duration ? 15 : 1,
                  controller: _minutesController,
                  onChanged: (value) => setState(() {
                    _minutes = widget.duration ? value * 15 : value;
                    _changed = true;
                  }),
                ),
              ],
            ),
            if (widget.duration)
              Text(
                SkoLanguageController.tr('15分単位'),
                style: theme.textTheme.bodySmall,
              ),
            if (fractionalMinute && !_changed)
              Text(
                SkoLanguageController.trParams('現在: {value0}時間（変更しなければ保持）', {
                  'value0': original.toString(),
                }),
                style: theme.textTheme.bodySmall,
              ),
            if (!valid) Text(SkoLanguageController.tr('24時間以内を選んでください。')),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(SkoLanguageController.tr('キャンセル')),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.pop(
                  context,
                  _WheelValue134(_hours, _minutes, _changed),
                )
              : null,
          child: Text(SkoLanguageController.tr('この時間にする')),
        ),
      ],
    );
  }
}

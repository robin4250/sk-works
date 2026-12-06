import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import '../settings/company_work_category_policy.dart';

/// Explicit employee input only. Captured/registered timestamps are never
/// replaced by this value; persistence requires the separate server contract.
class ClockInIntent139 {
  const ClockInIntent139({
    required this.actualStart,
    required this.workCategory,
    required this.enteredLater,
  });
  final DateTime actualStart;
  DateTime get actualAt => actualStart;
  final String workCategory;
  final bool enteredLater;
}

DateTime _jstWall139(DateTime instant) {
  final jst = instant.toUtc().add(const Duration(hours: 9));
  return DateTime(jst.year, jst.month, jst.day, jst.hour, jst.minute);
}

DateTime _jstInstant139(DateTime wall) => DateTime.utc(
  wall.year,
  wall.month,
  wall.day,
  wall.hour,
  wall.minute,
).subtract(const Duration(hours: 9));
String _time139(int value) =>
    '${(value ~/ 60).toString().padLeft(2, '0')}:${(value % 60).toString().padLeft(2, '0')}';
String _t139(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

Future<ClockInIntent139?> showClockInIntent139(
  BuildContext context, {
  required DateTime now,
  required bool Function() isCurrent,
  CompanyWorkCategoryPolicy? policy,
  Future<CompanyWorkCategoryPolicy?>? policyFuture,
}) => showDialog<ClockInIntent139>(
  context: context,
  builder: (_) => _ClockInIntentDialog139(
    now: now,
    policy: policy,
    policyFuture: policyFuture,
    isCurrent: isCurrent,
  ),
);

Future<ClockInIntent139?> showClockOutIntent139(
  BuildContext context, {
  required DateTime now,
  required DateTime sourceClockInAt,
  required String sourceCategory,
  required bool Function() isCurrent,
}) {
  if (!const {
    'day',
    'night',
    'holiday',
    'holiday_night',
  }.contains(sourceCategory)) {
    return Future.value(null);
  }
  return showDialog<ClockInIntent139>(
    context: context,
    builder: (_) => _ClockInIntentDialog139(
      now: now,
      policy: null,
      isCurrent: isCurrent,
      sourceClockInAt: sourceClockInAt,
      sourceCategory: sourceCategory,
    ),
  );
}

class _ClockInIntentDialog139 extends StatefulWidget {
  const _ClockInIntentDialog139({
    required this.now,
    required this.policy,
    required this.isCurrent,
    this.policyFuture,
    this.sourceClockInAt,
    this.sourceCategory,
  });
  final DateTime now;
  final DateTime? sourceClockInAt;
  final String? sourceCategory;
  final CompanyWorkCategoryPolicy? policy;
  final Future<CompanyWorkCategoryPolicy?>? policyFuture;
  final bool Function() isCurrent;
  @override
  State<_ClockInIntentDialog139> createState() =>
      _ClockInIntentDialog139State();
}

class _ClockInIntentDialog139State extends State<_ClockInIntentDialog139> {
  late DateTime wall = _jstWall139(widget.now);
  bool? selectedNight;
  late CompanyWorkCategoryPolicy? _policy = widget.policy;
  late bool _policyPending = widget.policyFuture != null;
  @override
  void initState() {
    super.initState();
    widget.policyFuture?.then(
      (value) {
        if (mounted && widget.isCurrent()) {
          setState(() {
            _policy = value;
            _policyPending = false;
          });
        }
      },
      onError: (Object _, StackTrace __) {
        if (mounted && widget.isCurrent()) {
          setState(() {
            _policy = null;
            _policyPending = false;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final policy = _policy;
    final clockOut = widget.sourceClockInAt != null;
    final instant = _jstInstant139(wall);
    final proposed = policy?.propose(clockInAt: instant, workDate: wall);
    final night = proposed == 'night' || proposed == 'holiday_night';
    final asNight = clockOut
        ? widget.sourceCategory!.contains('night')
        : selectedNight ?? (policy != null && !night ? false : null);
    final afterStart =
        !clockOut ||
        instant.isAfter(_jstInstant139(_jstWall139(widget.sourceClockInAt!)));
    void confirm(bool asNight) {
      if (!widget.isCurrent() || instant.isAfter(widget.now) || !afterStart) {
        Navigator.pop(context);
        return;
      }
      final holiday = proposed == 'holiday' || proposed == 'holiday_night';
      Navigator.pop(
        context,
        ClockInIntent139(
          actualStart: instant,
          workCategory: clockOut
              ? widget.sourceCategory!
              : holiday
              ? (asNight ? 'holiday_night' : 'holiday')
              : (asNight ? 'night' : 'day'),
          enteredLater: instant != _jstInstant139(_jstWall139(widget.now)),
        ),
      );
    }

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      title: Text(
        clockOut
            ? _t139('退勤する日時', 'Clock-out date and time')
            : _t139('出勤する日時', 'Clock-in date and time'),
      ),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${wall.year}/${wall.month}/${wall.day} ${_time139(wall.hour * 60 + wall.minute)}',
                key: const ValueKey('clock-in-actual-time139'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  void update(DateTime value) => setState(() {
                    wall = value;
                    selectedNight = null;
                  });
                  if (constraints.maxWidth >= 350 &&
                      MediaQuery.textScalerOf(context).scale(16) <= 20) {
                    return SizedBox(
                      height: 180,
                      child: CupertinoDatePicker(
                        key: const ValueKey('clock-in-time-wheel139'),
                        mode: CupertinoDatePickerMode.dateAndTime,
                        use24hFormat: true,
                        initialDateTime: wall,
                        maximumDate: _jstWall139(widget.now),
                        onDateTimeChanged: update,
                      ),
                    );
                  }
                  return MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.noScaling),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 130,
                          child: CupertinoDatePicker(
                            key: const ValueKey('clock-in-time-wheel139'),
                            mode: CupertinoDatePickerMode.date,
                            initialDateTime: wall,
                            maximumDate: _jstWall139(widget.now),
                            onDateTimeChanged: (v) => update(
                              DateTime(
                                v.year,
                                v.month,
                                v.day,
                                wall.hour,
                                wall.minute,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 130,
                          child: CupertinoDatePicker(
                            key: const ValueKey('clock-in-hour-wheel139'),
                            mode: CupertinoDatePickerMode.time,
                            use24hFormat: true,
                            initialDateTime: wall,
                            onDateTimeChanged: (v) => update(
                              DateTime(
                                wall.year,
                                wall.month,
                                wall.day,
                                v.hour,
                                v.minute,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              if (instant.isAfter(widget.now))
                Text(
                  _t139(
                    '未来の時刻は登録できません。',
                    'Choose a time that has already occurred.',
                  ),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (!afterStart)
                Text(
                  _t139('出勤より後の時刻を選んでください。', 'Choose a time after clock-in.'),
                ),
              if (_policyPending)
                Text(_t139('会社設定を確認中…', 'Checking company hours…')),
              if (!clockOut && night && policy != null)
                Text(
                  _t139(
                    '会社の設定では${_time139(policy.nightStartMinute)}〜${_time139(policy.nightEndMinute)}は夜勤の候補です。夜勤ですか？',
                    'Company hours suggest night work from ${_time139(policy.nightStartMinute)} to ${_time139(policy.nightEndMinute)}. Is this a night shift?',
                  ),
                  key: const ValueKey('clock-in-night-question139'),
                ),
              if (!clockOut)
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      key: const ValueKey('clock-in-day139'),
                      label: Text(_t139('日勤', 'Day shift')),
                      selected: asNight == false,
                      onSelected: (_) => setState(() => selectedNight = false),
                    ),
                    ChoiceChip(
                      key: const ValueKey('clock-in-night139'),
                      label: Text(_t139('夜勤', 'Night shift')),
                      selected: asNight == true,
                      onSelected: (_) => setState(() => selectedNight = true),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(_t139('戻る', 'Back')),
        ),
        FilledButton(
          key: const ValueKey('clock-in-confirm139'),
          onPressed:
              _policyPending ||
                  asNight == null ||
                  instant.isAfter(widget.now) ||
                  !afterStart
              ? null
              : () => confirm(asNight),
          child: Text(_t139('確定', 'Confirm')),
        ),
      ],
    );
  }
}

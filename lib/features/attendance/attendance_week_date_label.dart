import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

/// Give the full holiday name its own readable line; date/weekday share a row.
class AttendanceWeekDateLabel extends StatelessWidget {
  const AttendanceWeekDateLabel({
    super.key,
    required this.date,
    required this.weekday,
    this.holidayName,
    this.compact = false,
  });
  final DateTime date;
  final String weekday;
  final String? holidayName;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = holidayName != null || date.weekday == DateTime.sunday
        ? colors.error
        : date.weekday == DateTime.saturday
        ? Colors.blue.shade700
        : colors.onSurfaceVariant;
    return SizedBox(
      width: 110,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${date.day} $weekday',
              style: TextStyle(
                fontSize: 14,
                height: 1.05,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          if (!compact || holidayName != null) const SizedBox(height: 1),
          // Reserve the holiday line on every day so the date stays aligned.
          Visibility(
            visible: holidayName != null,
            maintainSize: !compact,
            maintainState: true,
            maintainAnimation: true,
            child: Text(
              holidayName ?? SkoLanguageController.tr("祝日"),
              maxLines: compact ? 1 : null,
              overflow: compact ? TextOverflow.ellipsis : null,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                height: 1.05,
                fontWeight: FontWeight.w400,
                color: colors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

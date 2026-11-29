import '../expenses/expense_notification_target.dart';

/// Business completion is independent of a notification's read_at timestamp.
enum NotificationBusinessState {
  pending,
  completed,
  rejected,
  cancelled,
  unknown,
}

class NotificationBusinessStatus {
  const NotificationBusinessStatus({
    this.state = NotificationBusinessState.unknown,
    this.targetName,
    this.targetDate,
  });

  final NotificationBusinessState state;
  final String? targetName;
  final DateTime? targetDate;

  static NotificationBusinessStatus fromRows(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      return const NotificationBusinessStatus();
    }
    final states = rows.map((row) => stateFromValue(row['status'])).toList();
    final state = states.contains(NotificationBusinessState.unknown)
        ? NotificationBusinessState.unknown
        : states.contains(NotificationBusinessState.pending)
        ? NotificationBusinessState.pending
        : states.contains(NotificationBusinessState.rejected)
        ? NotificationBusinessState.rejected
        : states.contains(NotificationBusinessState.cancelled)
        ? NotificationBusinessState.cancelled
        : NotificationBusinessState.completed;
    final first = rows.first;
    final worker = first['workers'];
    return NotificationBusinessStatus(
      state: state,
      targetName: worker is Map ? worker['name']?.toString() : null,
      targetDate: DateTime.tryParse(
        (first['period_start'] ??
                    first['billing_period_start'] ??
                    first['leave_date'] ??
                    first['report_date'])
                ?.toString() ??
            '',
      ),
    );
  }

  static NotificationBusinessState stateFromValue(Object? value) =>
      switch (value) {
        'pending' || 'submitted' => NotificationBusinessState.pending,
        'approved' || 'used' => NotificationBusinessState.completed,
        'rejected' => NotificationBusinessState.rejected,
        'cancelled' => NotificationBusinessState.cancelled,
        _ => NotificationBusinessState.unknown,
      };
}

/// A reviewer completing their own task must not remain pending merely because
/// another reviewer has not yet completed the same month.
NotificationBusinessState payrollNotificationState({
  required String expectedPeriod,
  required String? currentUserId,
  required Object? value,
}) {
  if (value is! Map ||
      value['period_start']?.toString() != expectedPeriod ||
      currentUserId == null ||
      currentUserId.isEmpty) {
    return NotificationBusinessState.unknown;
  }
  final reviewers = value['reviewers'];
  if (reviewers is! List) {
    return NotificationBusinessState.unknown;
  }
  final assigned = reviewers.any(
    (reviewer) => reviewer is Map && reviewer['user_id'] == currentUserId,
  );
  if (assigned) {
    return switch (value['reviewer_confirmed']) {
      true => NotificationBusinessState.completed,
      false => NotificationBusinessState.pending,
      _ => NotificationBusinessState.unknown,
    };
  }
  return value['confirmed'] == true
      ? NotificationBusinessState.completed
      : NotificationBusinessState.unknown;
}

/// Only the exact authorized current request can contribute a pending count.
/// Missing readers, malformed responses and unavailable targets stay unknown.
NotificationBusinessStatus expenseNotificationBusinessStatus({
  required String notificationId,
  required String claimId,
  required Object? value,
}) {
  try {
    final claim = parseExpenseNotificationTarget(
      value is Map ? Map<String, dynamic>.from(value) : null,
      notificationId: notificationId,
      actionKey: 'expense_review_request',
      actionId: claimId,
    );
    return NotificationBusinessStatus(
      state: switch (claim['approval']) {
        'pending' => NotificationBusinessState.pending,
        'approved' =>
          claim['allocation'] == 'unallocated' ||
                  claim['settlement_method'] == null
              ? NotificationBusinessState.pending
              : NotificationBusinessState.completed,
        'rejected' => NotificationBusinessState.rejected,
        _ => NotificationBusinessState.unknown,
      },
    );
  } catch (_) {
    return const NotificationBusinessStatus();
  }
}

/// A read-only, invoice-bound approval response can establish a pending task.
/// It cannot establish overall completion in place of server finalization.
NotificationBusinessState invoicePendingNotificationState({
  required String? currentUserId,
  required Object? value,
}) {
  final uuid = RegExp(
    r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
  );
  if (currentUserId == null ||
      !uuid.hasMatch(currentUserId) ||
      value is! List ||
      value.isEmpty ||
      value.length > 3) {
    return NotificationBusinessState.unknown;
  }
  final seen = <String>{};
  var pending = false;
  for (final row in value) {
    if (row is! Map ||
        row['approver_user_id'] is! String ||
        !uuid.hasMatch(row['approver_user_id'] as String) ||
        !seen.add(row['approver_user_id'] as String) ||
        !const {'pending', 'approved'}.contains(row['status']) ||
        row['can_current_user_approve'] is! bool) {
      return NotificationBusinessState.unknown;
    }
    if (row['can_current_user_approve'] == true &&
        (row['approver_user_id'] != currentUserId ||
            row['status'] != 'pending')) {
      return NotificationBusinessState.unknown;
    }
    if (row['approver_user_id'] == currentUserId &&
        row['status'] == 'pending' &&
        row['can_current_user_approve'] == true) {
      pending = true;
    }
  }
  return pending
      ? NotificationBusinessState.pending
      : NotificationBusinessState.unknown;
}

/// A current authorized pending row establishes a task; absence does not prove
/// approval, because the request may be cancelled or no longer accessible.
NotificationBusinessStatus employeeOnboardingNotificationStatus({
  required String inviteId,
  required Object? rows,
}) {
  if (rows is! List) return const NotificationBusinessStatus();
  final matches = rows
      .whereType<Map>()
      .where((r) => r['invite_id'] == inviteId)
      .toList();
  if (matches.length != 1) return const NotificationBusinessStatus();
  final row = matches.single;
  return NotificationBusinessStatus(
    state: NotificationBusinessState.pending,
    targetName: row['name'] is String ? row['name'] as String : null,
    targetDate: DateTime.tryParse(row['submitted_at']?.toString() ?? ''),
  );
}

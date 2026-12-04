import 'invoice_payments_access.dart';

/// Initial menu order for users without a saved layout.
const defaultHomeMenuActionOrder = <String>[
  'settings',
  'tutorial',
  'attendance_verify',
  'attendance_today',
  'weather_forecast',
  'traffic_guidance',
  'company_documents',
  'admin_sites',
  'trade_documents',
  'attendance_list',
  'shift_schedule',
  'payroll_review',
  'invoice_payments',
  'payroll_adjustments',
  'trade_companies',
  'employee_resources',
  'employee_register',
  'member_permissions',
  'vehicle_routes',
  'profile',
  'payroll',
  'document_register',
  'qualification_register',
  'expense_claims',
  'daily_report',
  'friends',
  'appearance',
  'app_invite',
  'notes',
  'albums',
  'line_talk',
  'help',
];

List<String> effectiveHomeMenuActionOrder(
  List<String> saved,
  List<String> available,
) {
  return normalizeHomeActionOrder(
    saved.isEmpty ? defaultHomeMenuActionOrder : saved,
    available,
  );
}

/// Inserts new special cards once, while retaining every saved relative order.
List<String> normalizeHomeActionOrder(
  List<String> saved,
  List<String> available,
) {
  final normalizedSaved = available.contains(invoicePaymentsActionKey)
      ? migrateInvoicePaymentsOrder(saved)
      : saved;
  final result = <String>[
    for (final key in normalizedSaved)
      if (available.contains(key)) key,
    for (final key in available)
      if (!normalizedSaved.contains(key) &&
          key != 'weather_forecast' &&
          key != 'traffic_guidance' &&
          key != 'home_attention')
        key,
  ];
  if (available.contains('weather_forecast') &&
      !result.contains('weather_forecast')) {
    final today = result.indexOf('attendance_today');
    result.insert(today < 0 ? 0 : today + 1, 'weather_forecast');
  }
  if (available.contains('traffic_guidance') &&
      !result.contains('traffic_guidance')) {
    final weather = result.indexOf('weather_forecast');
    final today = result.indexOf('attendance_today');
    result.insert(
      weather >= 0
          ? weather + 1
          : today >= 0
          ? today + 1
          : 0,
      'traffic_guidance',
    );
  }
  if (available.contains('home_attention') &&
      !result.contains('home_attention')) {
    final traffic = result.indexOf('traffic_guidance');
    final weather = result.indexOf('weather_forecast');
    final today = result.indexOf('attendance_today');
    result.insert(
      traffic >= 0
          ? traffic + 1
          : weather >= 0
          ? weather + 1
          : today >= 0
          ? today + 1
          : 0,
      'home_attention',
    );
  }
  return result.toSet().toList();
}

/// Reorders menu entries without dropping or moving a special non-menu slot.
List<String> reorderHomeMenuActions(
  List<String> saved,
  List<String> menuOrder,
  int oldIndex,
  int newIndex,
) {
  final full = normalizeHomeActionOrder(saved, [
    ...menuOrder,
    'home_attention',
  ]);
  final ordered = full.where(menuOrder.contains).toList();
  if (oldIndex < 0 ||
      oldIndex >= ordered.length ||
      newIndex < 0 ||
      newIndex > ordered.length) {
    return full;
  }
  if (newIndex > oldIndex) {
    newIndex--;
  }
  final moved = ordered.removeAt(oldIndex);
  ordered.insert(newIndex, moved);
  var index = 0;
  return [
    for (final key in full) menuOrder.contains(key) ? ordered[index++] : key,
  ];
}

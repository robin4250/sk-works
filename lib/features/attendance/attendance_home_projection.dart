import 'package:supabase_flutter/supabase_flutter.dart';

const attendanceHomeProjection =
    'id, worker_id, event_type, verification_mode, confirmed_at, work_category, '
    'work_date, source_clock_in_id, site_id, route_assignment_id, vehicle_id, '
    'sites(name), route_assignments(route_name), vehicles(display_name), '
    'daily_reports(report_date)';

// The existing server already provides work_date and source_clock_in_id.
// Keep those bindings when the separate night category column is unavailable.
const attendanceHomeDayProjection =
    'id, worker_id, event_type, verification_mode, confirmed_at, '
    'work_date, source_clock_in_id, site_id, route_assignment_id, vehicle_id, '
    'sites(name), route_assignments(route_name), vehicles(display_name), '
    'daily_reports(report_date)';

bool _isMissingNightCategory(PostgrestException error) =>
    error.code == '42703' &&
    RegExp(
      r'^column (?:public\.)?attendance_verifications\.work_category does not exist$',
      caseSensitive: false,
    ).hasMatch(error.message.replaceAll('"', '').trim());

/// Read compatibility only. Never retries a mutation or a permission failure.
/// The caller supplies its captured actor/session check for both requests.
Future<List<Map<String, dynamic>>> readAttendanceHomeProjection({
  required Future<List<Map<String, dynamic>>> Function(String projection) read,
  required Future<void> Function() checkCurrent,
}) async {
  await checkCurrent();
  try {
    final rows = await read(attendanceHomeProjection);
    await checkCurrent();
    return rows;
  } on PostgrestException catch (error) {
    await checkCurrent();
    if (!_isMissingNightCategory(error)) rethrow;
    final rows = await read(attendanceHomeDayProjection);
    await checkCurrent();
    return rows;
  }
}

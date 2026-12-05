import 'home_membership_repository.dart';

/// UI routing never grants a capability. The destination keeps its server guard.
const viewerPersonalActionKeys = <String>{
  'app_invite',
  'attendance_verify',
  'clock_in',
  'clock_out',
  'workplace_select',
  'attendance_method_vehicle',
  'daily_report',
  'payroll',
  'qualification_register',
  'document_register',
  'expense_claims',
  'tutorial',
  'route_visit',
  'route_visit_arrive',
  'route_visit_move',
  'route_visit_recover',
};

bool viewerHomeActionVisible(HomeIdentity identity, String key) =>
    identity.role != 'viewer' ||
    (key == 'attendance_today'
        ? identity.can('can_view_card_attendance_today')
        : !viewerPersonalActionKeys.contains(key));

List<int> homeFooterPageIndexes(
  HomeIdentity identity, {
  required bool chatEnabled,
  required bool attendanceEnabled,
}) {
  if (identity.role != 'viewer') return const [0, 1, 2, 3, 4];
  return [
    0,
    if (attendanceEnabled && identity.can('can_view_card_attendance_list')) 1,
    if (chatEnabled) 3,
    4,
  ];
}

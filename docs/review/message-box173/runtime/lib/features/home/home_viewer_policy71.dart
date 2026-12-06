import 'home_membership_repository.dart';
import '../support/support_card_selection_policy163.dart';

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

// These personal/common cards are not selectable for a company support ID,
// including full-access support. Ordinary main-ID menus retain their choices.
const supportExcludedActionKeys = supportExcludedCardKeys163;

bool viewerHomeActionVisible(HomeIdentity identity, String key) =>
    key == 'expense_claims' && identity.isSupportAccount
    ? identity.permissions['can_view_card_expense_claims'] == true
    : (!identity.isSupportAccount ||
              (!viewerPersonalActionKeys.contains(key) &&
                  !supportExcludedActionKeys.contains(key))) &&
          (identity.role != 'viewer' ||
              (key == 'attendance_today'
                  ? identity.can('can_view_card_attendance_today')
                  : !viewerPersonalActionKeys.contains(key)));

List<int> homeFooterPageIndexes(
  HomeIdentity identity, {
  required bool chatEnabled,
  required bool attendanceEnabled,
}) {
  if (identity.role != 'viewer') return const [0, 1, 2, 3, 4];
  return [
    0,
    1, // Viewer footer now opens the scoped message box; the attendance card remains.
    if (chatEnabled) 3,
    4,
  ];
}

import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('today attendance groups self and subcontractors from existing worker affiliation', () {
    final page =
        File('lib/features/attendance/today_attendance_page.dart').readAsStringSync();
    final repository =
        File('lib/features/attendance/today_attendance_repository.dart').readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(repository, source_match.literal('partner_company'));
    expect(repository, source_match.code('partner_companies!workers_partner_company_id_fkey(name)'));
    expect(repository, source_match.code('workers!attendance_verifications_worker_id_fkey'));
    expect(repository, source_match.code('sites!attendance_verifications_site_id_fkey'));
    expect(repository, source_match.code('attendance_verifications'));
    expect(repository, source_match.code("eventType == 'clock_in'"));
    expect(repository, source_match.code("eventType == 'clock_out'"));

    expect(page, source_match.literal('本日の出勤'));
    expect(page, source_match.code("'自社 "));
    expect(page, source_match.code("'下請け "));
    expect(page, source_match.literal('合計'));
    expect(page, source_match.literal('出勤中'));
    expect(page, source_match.literal('退勤済'));

    expect(app, source_match.code("import 'features/attendance/today_attendance_page.dart';"));
    expect(app, source_match.code("if (key == 'attendance_today')"));
    expect(app, source_match.code("_identity.can('can_manage_attendance')"));
    expect(app, source_match.code('builder: (_) => TodayAttendancePage(companyId: _identity.companyId, companyName: _identity.companyName, allowShared: _isAdmin)')); 
  });
}

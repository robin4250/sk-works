import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('home attendance card uses current verification state without new schema', () {
    final repository = File(
      'lib/features/attendance/attendance_verification_repository.dart',
    ).readAsStringSync();
    final home =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(repository, source_match.code('class HomeAttendanceStatus'));
    expect(repository, source_match.code("from('attendance_verification_settings')"));
    expect(repository, source_match.code("from('attendance_verifications')"));
    expect(repository, source_match.code("rpc('ensure_current_user_worker')"));
    expect(repository, source_match.code("sites(name)"));
    expect(repository, source_match.literal('clock_in'));
    expect(repository, source_match.literal('clock_out'));

    expect(home, source_match.literal('本日の勤怠報告'));
    expect(home, source_match.code("'選択中の出勤方法："));
    expect(home, source_match.code("'選択中の現場："));
    expect(home, source_match.literal('現場の選択（1現場／複数現場）'));
    expect(home, source_match.literal('出勤方法と車両を選択'));
    expect(home, source_match.code("onOpen('workplace_select')"));
    expect(home, source_match.code("onOpen('attendance_method_vehicle')"));
    expect(home, source_match.code('HomeAttendancePhase.working'));
    expect(home, source_match.code('HomeAttendancePhase.finished'));

    expect(app, source_match.code('AttendanceVerificationRepository.maybeCreate()'));
    expect(app, source_match.code('_loadHomeAttendanceStatus()'));
    expect(app, source_match.code('attendanceStatus: _homeAttendanceStatus'));
  });
}

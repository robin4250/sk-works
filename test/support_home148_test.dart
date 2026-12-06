import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/home/home_viewer_policy71.dart';

void main() {
  test(
    'full support hides personal employee actions while keeping business actions',
    () {
      const support = HomeIdentity(
        role: 'manager',
        companyName: '仮名会社',
        displayName: '仮名',
        supportFullBusiness: true,
      );
      expect(support.isSupportAccount, true);
      for (final key in [
        'clock_in',
        'clock_out',
        'document_register',
        'qualification_register',
        'attendance_verify',
        'home_attention',
        'traffic_guidance',
        'profile',
        'friends',
        'line_talk',
        'site_register',
        'help',
        'company_documents',
        'admin_sites',
        'vehicle_routes',
        'appearance',
        'albums',
      ]) {
        expect(viewerHomeActionVisible(support, key), false, reason: key);
      }
      for (final key in [
        'employee_resources',
        'people',
        'attendance_today',
        'shift_schedule',
      ]) {
        expect(viewerHomeActionVisible(support, key), true, reason: key);
      }
    },
  );
  test(
    'a support viewer still requires an explicit today-attendance grant',
    () {
      const denied = HomeIdentity(
        role: 'viewer',
        companyName: '仮名会社',
        displayName: '仮名',
        supportSubAccount: true,
      );
      expect(viewerHomeActionVisible(denied, 'attendance_today'), false);
      const allowed = HomeIdentity(
        role: 'viewer',
        companyName: '仮名会社',
        displayName: '仮名',
        supportSubAccount: true,
        permissions: {'can_view_card_attendance_today': true},
      );
      expect(viewerHomeActionVisible(allowed, 'attendance_today'), true);
      expect(viewerHomeActionVisible(allowed, 'clock_in'), false);
      for (final key in supportExcludedActionKeys) {
        expect(viewerHomeActionVisible(allowed, key), false, reason: key);
      }
    },
  );
  test('an ordinary company manager keeps personal employee actions', () {
    const manager = HomeIdentity(
      role: 'manager',
      companyName: '仮名会社',
      displayName: '仮名',
    );
    expect(manager.isSupportAccount, false);
    expect(viewerHomeActionVisible(manager, 'clock_in'), true);
    for (final key in supportExcludedActionKeys) {
      expect(viewerHomeActionVisible(manager, key), true, reason: key);
    }
  });
}

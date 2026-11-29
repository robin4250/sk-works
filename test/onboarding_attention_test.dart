import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/notifications/attention_center_repository.dart';
import 'package:sk_works/features/notifications/attention_center_item.dart';
import 'package:sk_works/features/notifications/notification_business_status.dart';
import 'package:sk_works/features/notifications/app_notification_repository.dart';

void main() {
  const cid = '00000000-0000-4000-8000-000000000001';
  const iid = '00000000-0000-4000-8000-000000000002';
  final rows = [{'company_id': cid, 'invite_id': iid, 'name': '検証社員',
    'submitted_at': '2026-11-27T01:00:00Z'}];
  final notice = AppNotificationRecord(id: 'notice', kind: 'approval',
    title: '従業員の本登録申請', body: '', createdAt: DateTime(2026, 11, 27),
    read: true, actionKey: 'employee_onboarding_approval', actionId: iid);
  test('registration is a business task even after its notification is read', () {
    expect(notice.hasBusinessTarget, isTrue);
    final status = employeeOnboardingNotificationStatus(inviteId: iid, rows: rows);
    expect(mapAttentionNotification(notice.withBusinessStatus(status)).needsAction, isTrue);
  });
  test('read notification and authoritative pending row count once', () {
    final status = employeeOnboardingNotificationStatus(inviteId: iid, rows: rows);
    final snapshot = AttentionCenterSnapshot([
      mapAttentionNotification(notice.withBusinessStatus(status)),
      ...mapEmployeeOnboardingAttention(rows, companyId: cid),
    ], now: DateTime(2026, 11, 27));
    expect(snapshot.unresolvedCount, 1);
    expect(snapshot.items.length, 1);
  });
  test('pending request without any notification remains visible', () {
    expect(AttentionCenterSnapshot(mapEmployeeOnboardingAttention(rows, companyId: cid),
      now: DateTime(2026, 11, 27)).unresolvedCount, 1);
  });
  test('a removed or inaccessible request is not guessed approved', () {
    expect(employeeOnboardingNotificationStatus(inviteId: iid, rows: []).state,
      NotificationBusinessState.unknown);
  });
  test('unavailable approval action cannot inflate actionable count', () {
    final items = mapEmployeeOnboardingAttention(rows, availableActionKeys: {'help'});
    expect(items.single.actionable, isFalse);
  });
  test('cross-company rows fail closed', () {
    expect(() => mapEmployeeOnboardingAttention(rows,
      companyId: '00000000-0000-4000-8000-000000000099'), throwsFormatException);
  });
  test('duplicate identities fail closed', () {
    expect(() => mapEmployeeOnboardingAttention([...rows, ...rows]), throwsFormatException);
  });
  test('malformed response is not treated as empty', () {
    expect(() => mapEmployeeOnboardingAttention(null), throwsFormatException);
    expect(() => mapEmployeeOnboardingAttention([{'invite_id': 'broken'}]), throwsFormatException);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/member_card_permission.dart';
import 'package:sk_works/features/home/home_viewer_policy71.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/features/home/home_attention_repository.dart';
import 'package:sk_works/features/people/viewer_registration_repository71.dart';

void main() {
  final card = memberPermissionCards.singleWhere(
    (c) => c.key == 'shift_schedule',
  );
  testWidgets('shift selector offers no access and read only', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemberCardAccessSelector(
            card: card,
            access: MemberCardAccess.none,
            available: true,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.byType(DropdownButtonFormField<MemberCardAccess>));
    await tester.pumpAndSettle();
    expect(find.text('閲覧のみ'), findsOneWidget);
    expect(find.text('編集OK'), findsNothing);
  });
  testWidgets('today attendance selector is read only', (tester) async {
    final today = memberPermissionCards.singleWhere(
      (c) => c.key == 'attendance_today',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemberCardAccessSelector(
            card: today,
            access: MemberCardAccess.none,
            available: true,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.byType(DropdownButtonFormField<MemberCardAccess>));
    await tester.pumpAndSettle();
    expect(find.text('閲覧のみ'), findsOneWidget);
    expect(find.text('編集OK'), findsNothing);
  });
  test(
    'today card requires explicit grant, personal clock-in remains hidden',
    () {
      const denied = HomeIdentity(
        role: 'viewer',
        companyName: 'Test',
        displayName: 'Test',
      );
      const allowed = HomeIdentity(
        role: 'viewer',
        companyName: 'Test',
        displayName: 'Test',
        permissions: {'can_view_card_attendance_today': true},
      );
      expect(viewerHomeActionVisible(denied, 'attendance_today'), false);
      expect(viewerHomeActionVisible(allowed, 'attendance_today'), true);
      expect(viewerHomeActionVisible(allowed, 'clock_in'), false);
    },
  );
  testWidgets('viewer always has the essential attention card even at zero', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendlyHomeContent(
            identity: const HomeIdentity(
              role: 'viewer',
              companyName: 'Test',
              displayName: 'Test',
            ),
            requiredDocumentAttention: const RequiredDocumentAttention(
              missingCount: 0,
              missingNames: [],
              needsLicense: false,
              needsQualification: false,
            ),
            moduleEnabled: (_) => false,
            showAttendanceReport: false,
            showTodayAttendance: false,
            onOpen: (_) async {},
            onRefresh: () async {},
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('home-attention-card')), findsOneWidget);
    expect(find.text('要対応'), findsOneWidget);
  });
  test('viewer receipts reject shift editing and unknown capabilities', () {
    final values = {for (final k in knownMemberCardKeys) k: 'none'};
    expect(
      parseViewerCards71({
        ...values,
        'shift_schedule': 'read',
      })['shift_schedule'],
      MemberCardAccess.read,
    );
    expect(
      () => parseViewerCards71({...values, 'shift_schedule': 'edit'}),
      throwsFormatException,
    );
    expect(
      () => parseViewerCards71({...values, 'unknown_card': 'read'}),
      throwsFormatException,
    );
  });
  test('registered member receipts reject shift editing', () {
    const user = '11111111-1111-4111-8111-111111111111';
    final raw = {
      'contract_version': 2,
      'company_id': user,
      'user_id': user,
      'role': 'viewer',
      'revision': 1,
      'cards': {
        for (final k in knownMemberCardKeys)
          k: k == 'shift_schedule' ? 'edit' : 'none',
      },
    };
    expect(
      () => MemberCardGrantSnapshot.fromJson(raw, userId: user),
      throwsStateError,
    );
  });
}

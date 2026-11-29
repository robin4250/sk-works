import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/home/home_viewer_policy71.dart';
import 'package:sk_works/features/people/viewer_registration_repository71.dart';
import 'package:sk_works/features/people/viewer_registration_list_page71.dart';
import 'package:sk_works/features/people/member_card_permission.dart';
import 'package:sk_works/features/people/employee_registration_progress.dart';

const wid = '00000000-0000-4000-8000-000000000001';
const uid = '00000000-0000-4000-8000-000000000002';
const iid = '00000000-0000-4000-8000-000000000003';
Map<String, dynamic> row({bool registered = false}) => {
  'worker_id': wid,
  'user_id': uid,
  'name': '閲覧テスト',
  'phone': '09000000000',
  'registered': registered,
  'invitation_id': iid,
  'invitation_status': registered ? 'approved' : 'invited',
  'expires_at': '2026-12-07T00:00:00Z',
  'pending_cards': registered
      ? null
      : {for (final key in supportedMemberCardKeys) key: 'none'},
  'registration': {
    'id': wid,
    'name': '閲覧テスト',
    'phone': '09000000000',
    'account_linked': true,
    'worker_active': true,
    'has_active_membership': registered,
    'initial_registration_completed': registered,
    'initial_password_expired': false,
    'registration_basis': registered
        ? 'approved_invitation'
        : 'invitation_in_progress',
    'invitation_id': iid,
    'invitation_status': registered ? 'approved' : 'invited',
    'registration_state': registered ? 'registered' : 'in_progress',
    'registration_kind': 'viewer',
  },
};

class FakeViewers implements ViewerRegistrationGateway71 {
  FakeViewers({this.fail = false});
  final bool fail;
  @override
  String? get companyId => '00000000-0000-4000-8000-000000000004';
  @override
  Future<List<ViewerRegistrationRow71>> load() async {
    if (fail) throw StateError('denied');
    return [ViewerRegistrationRow71.fromJson(row())];
  }

  @override
  Future<void> savePending(
    ViewerRegistrationRow71 row,
    Map<String, MemberCardAccess> cards,
  ) async {}
}

void main() {
  test(
    'viewer has no personal attendance tab unless company-list read is explicitly granted',
    () {
      const viewer = HomeIdentity(
        role: 'viewer',
        companyName: '会社',
        displayName: '先生',
      );
      expect(
        homeFooterPageIndexes(
          viewer,
          chatEnabled: true,
          attendanceEnabled: true,
        ),
        [0, 3, 4],
      );
      const granted = HomeIdentity(
        role: 'viewer',
        companyName: '会社',
        displayName: '先生',
        permissions: {'can_view_card_attendance_list': true},
      );
      expect(
        homeFooterPageIndexes(
          granted,
          chatEnabled: true,
          attendanceEnabled: true,
        ),
        [0, 1, 3, 4],
      );
      expect(
        homeFooterPageIndexes(
          granted,
          chatEnabled: false,
          attendanceEnabled: false,
        ),
        [0, 4],
      );
    },
  );
  test(
    'viewer personal actions are blocked while delegated cards stay separately scoped',
    () {
      const viewer = HomeIdentity(
        role: 'viewer',
        companyName: '会社',
        displayName: '先生',
      );
      for (final action in [
        'clock_in',
        'clock_out',
        'payroll',
        'daily_report',
        'expense_claims',
        'tutorial',
      ]) {
        expect(viewerHomeActionVisible(viewer, action), isFalse);
      }
      expect(viewerHomeActionVisible(viewer, 'attendance_list'), isTrue);
      expect(viewerHomeActionVisible(viewer, 'help'), isTrue);
      expect(viewer.can('can_view_card_invoice_payments'), isFalse);
    },
  );
  test(
    'worker keeps original navigation; registration approver is not inferred from role',
    () {
      const worker = HomeIdentity(
        role: 'worker',
        companyName: '会社',
        displayName: '社員',
      );
      const manager = HomeIdentity(
        role: 'manager',
        companyName: '会社',
        displayName: '担当',
      );
      expect(
        homeFooterPageIndexes(
          worker,
          chatEnabled: true,
          attendanceEnabled: true,
        ),
        [0, 1, 2, 3, 4],
      );
      expect(viewerHomeActionVisible(worker, 'clock_in'), isTrue);
      expect(manager.canReviewEmployeeOnboarding, isFalse);
    },
  );
  test('viewer identity distinguishes pending from verified registered', () {
    expect(
      ViewerRegistrationRow71.fromJson(row()).progress,
      EmployeeRegistrationProgress.inProgress,
    );
    expect(
      ViewerRegistrationRow71.fromJson(row(registered: true)).progress,
      EmployeeRegistrationProgress.registered,
    );
    final bad = row()..['registered'] = true;
    expect(() => ViewerRegistrationRow71.fromJson(bad), throwsFormatException);
  });
  test('malformed or expanded card grants fail closed', () {
    expect(
      () => parseViewerCards71({'unknown': 'read'}),
      throwsFormatException,
    );
    final cards = {for (final key in supportedMemberCardKeys) key: 'none'};
    cards['attendance_list'] = 'edit';
    expect(() => parseViewerCards71(cards), throwsFormatException);
  });
  testWidgets(
    'invited viewer is listed with registration state and invitation controls',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(home: ViewerRegistrationListPage71(gateway: FakeViewers())),
      );
      await tester.pumpAndSettle();
      expect(find.text('閲覧者一覧'), findsOneWidget);
      expect(find.text('閲覧テスト'), findsOneWidget);
      expect(find.text('招待中\n09000000000'), findsOneWidget);
      await tester.tap(find.text('閲覧テスト'));
      await tester.pumpAndSettle();
      expect(find.text('許可したカード'), findsOneWidget);
      expect(
        find.byType(DropdownButtonFormField<MemberCardAccess>),
        findsNWidgets(supportedMemberCardKeys.length),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('failed viewer source is not rendered as zero viewers', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ViewerRegistrationListPage71(gateway: FakeViewers(fail: true)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('閲覧者は登録されていません。'), findsNothing);
    expect(find.textContaining('招待を作り直さず'), findsOneWidget);
  });
}

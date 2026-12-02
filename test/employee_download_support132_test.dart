import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_download_sms132.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/employee_registration_list_card.dart';

const invitation = 'a0000000-0000-4000-8000-000000000001';

InitialRegistrationEmployee person({
  bool visible = true,
  String? signedIn,
  EmployeeInvitationStatus status = EmployeeInvitationStatus.profilePending,
}) => InitialRegistrationEmployee(
  id: 'worker',
  name: 'テスト',
  phone: '09000000000',
  invited: true,
  invitationId: invitation,
  invitationStatus: status,
  progress: status == EmployeeInvitationStatus.approved
      ? EmployeeRegistrationProgress.registered
      : EmployeeRegistrationProgress.inProgress,
  workerActive: true,
  hasActiveMembership: status == EmployeeInvitationStatus.approved,
  registrationFacts: EmployeeRegistrationFacts.fromJson({
    'contract_version': 1,
    'account_active': true,
    'last_invitation_cancelled': false,
    'auth_activity_visible': visible,
    'auth_last_sign_in_at': signedIn,
  }),
);

void main() {
  test(
    'download-only SMS keeps one scoped link and existing-account instructions in both languages',
    () {
      for (final english in [false, true]) {
        final body = employeeDownloadSms132(invitation, english: english);
        expect(RegExp(r'https://').allMatches(body).length, 1);
        expect(
          body,
          contains('https://skojapan.com/install/invite/#invite=$invitation'),
        );
        expect(body, contains(english ? 'do not register again' : '登録し直さず'));
        expect(body, isNot(contains('コード / Code\n\n')));
      }
      expect(
        () => employeeDownloadSms132('invalid', english: false),
        throwsFormatException,
      );
    },
  );

  testWidgets(
    'signed-in and approved people retain a download action; approval is never reset',
    (tester) async {
      var downloads = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: EmployeeRegistrationListCard(
                employee: person(
                  signedIn: '2026-11-19T10:56:26Z',
                  status: EmployeeInvitationStatus.approved,
                ),
                onSendSms: null,
                onOpenGuide: null,
                onSendDownload: () => downloads++,
                onResendInitial: () =>
                    fail('approved account must not be reinvited'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('ログイン済み · おすすめ：DL案内SMS'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('employee-initial-resend-worker')),
        findsNothing,
      );
      await tester.tap(
        find.byKey(const ValueKey('employee-download-sms-worker')),
      );
      expect(downloads, 1);
    },
  );

  testWidgets(
    'an unavailable sign-in record is not presented as never signed in',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: EmployeeRegistrationListCard(
                employee: person(visible: false),
                onSendSms: null,
                onOpenGuide: null,
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('ログイン状況を確認できません'), findsOneWidget);
      expect(find.textContaining('未ログイン ·'), findsNothing);
    },
  );

  testWidgets(
    'not-yet-signed-in people can choose initial resend or download without mixing actions',
    (tester) async {
      var resends = 0;
      var downloads = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: EmployeeRegistrationListCard(
                employee: person(status: EmployeeInvitationStatus.invited),
                onSendSms: null,
                onOpenGuide: null,
                onResendInitial: () => resends++,
                onSendDownload: () => downloads++,
              ),
            ),
          ),
        ),
      );
      expect(find.text('未ログイン · おすすめ：初回案内を再送'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('employee-initial-resend-worker')),
      );
      expect(resends, 1);
      expect(downloads, 0);
      await tester.tap(
        find.byKey(const ValueKey('employee-download-sms-worker')),
      );
      expect(resends, 1);
      expect(downloads, 1);
    },
  );
}

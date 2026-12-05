import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/employee_initial_registration_page.dart';
import 'package:sk_works/features/people/employee_invitation_resume_card.dart';
import 'package:sk_works/features/people/employee_initial_password_rotation_card.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'employee_registration_progress57_test.dart' as fixture;

const invite149 = '22222222-2222-4222-8222-222222222222';

class ResumedRepository149 extends fixture.WidgetRegistrationRepository {
  ResumedRepository149({required bool administrator})
    : super(
        () => [
          InitialRegistrationEmployee(
            id: fixture.wid(101),
            name: 'Fixture employee 101',
            phone: '09000000000',
            invited: true,
            progress: EmployeeRegistrationProgress.inProgress,
            invitationId: invite149,
            invitationStatus: EmployeeInvitationStatus.invited,
            workerActive: true,
          ),
        ],
        administrator: administrator,
      );
  int cleared = 0;
  @override
  void clearRegistrationSecrets() {
    cleared++;
  }

  @override
  Future<void> requireRegistrationEdit() async {}
  @override
  Future<EmployeeInviteResult?> resumeInviteForWorker(String workerId) async =>
      const EmployeeInviteResult(
        inviteId: invite149,
        name: 'Fixture employee 101',
        phone: '09000000000',
        temporaryPassword: 'synthetic-old-credential',
        qrPayload: 'synthetic-invitation',
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://fixture.invalid',
      publishableKey: 'synthetic-public',
      debug: false,
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
      httpClient: MockClient(
        (_) async => throw StateError('Unexpected network request'),
      ),
    );
    await Supabase.instance.client.auth.setInitialSession(
      jsonEncode(fixture.session()),
    );
  });
  tearDownAll(() async => Supabase.instance.dispose());
  for (final admin in [true, false]) {
    testWidgets(
      'resumed invitation retains recovery for administrator=$admin',
      (t) async {
        final repository = ResumedRepository149(administrator: admin);
        await t.pumpWidget(
          MaterialApp(
            home: EmployeeInitialRegistrationPage(repository: repository),
          ),
        );
        await t.pumpAndSettle();
        final guide = find.byKey(
          ValueKey('employee-registration-guide-${fixture.wid(101)}'),
        );
        await t.scrollUntilVisible(
          guide,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await t.tap(guide);
        await t.pumpAndSettle();
        expect(find.text('従業員の招待案内'), findsOneWidget);
        expect(
          find.byType(
            admin
                ? EmployeeInvitationResumeCard
                : EmployeeInitialPasswordRotationCard,
          ),
          findsOneWidget,
        );
        await t.tap(find.text('その他の招待方法'));
        await t.pumpAndSettle();
        // The old draft exists: recovery must not depend on a null draft.
        expect(find.text('synthetic-old-credential'), findsOneWidget);
        if (admin) {
          t
              .widget<EmployeeInvitationResumeCard>(
                find.byType(EmployeeInvitationResumeCard),
              )
              .onReissued!();
        } else {
          t
              .widget<EmployeeInitialPasswordRotationCard>(
                find.byType(EmployeeInitialPasswordRotationCard),
              )
              .onReissued!();
        }
        await t.pumpAndSettle();
        expect(find.text('synthetic-old-credential'), findsNothing);
        expect(repository.cleared, 1);
        await t.pumpWidget(const SizedBox.shrink());
        await t.pumpAndSettle();
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/companies/company_registration_progress76.dart';
import 'package:sk_works/features/companies/company_registration_progress_section76.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/employee_registration_progress.dart';

const id = '10000000-0000-4000-8000-000000000001';
Map<String, Object?> row(bool available) => {
  'id': id,
  'trade_company_id': '20000000-0000-4000-8000-000000000001',
  'company_name': 'Prepared fixture',
  'path': 'prepared',
  'relationship_role': 'subcontractor',
  'state': 'awaiting_owner',
  'issued': true,
  'received': false,
  'linked': true,
  'initial_setup': {'complete': null, 'reason': 'recipient_not_received'},
  'prepared_code_available132': available,
  'prepared_code_state132': available ? 'pending_registration' : null,
};
void main() {
  testWidgets(
    'prepared company has five distinct direct actions instead of a review-page detour',
    (t) async {
      final actions = <String>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CompanyRegistrationProgressSection76(
                rows: [CompanyRegistrationProgress76.fromJson(row(true))],
                english: false,
                loading: false,
                onReload: () {},
                onPreparedInvitationAction: (r, a) {
                  expect(r.id, id);
                  actions.add(a);
                },
              ),
            ),
          ),
        ),
      );
      for (final action in ['resend', 'display', 'copy', 'sms', 'share']) {
        final button = find.byKey(ValueKey('prepared-$action-$id'));
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pump();
      }
      expect(actions, ['resend', 'display', 'copy', 'sms', 'share']);
      expect(find.text('本人登録の案内'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'unissued prepared company enables fresh initial resend while read actions remain disabled',
    (t) async {
      final actions = <String>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CompanyRegistrationProgressSection76(
                rows: [CompanyRegistrationProgress76.fromJson(row(false))],
                english: true,
                loading: false,
                onReload: () {},
                onPreparedInvitationAction: (r, a) => actions.add(a),
              ),
            ),
          ),
        ),
      );
      expect(
        t
            .widget<FilledButton>(
              find.byKey(const ValueKey('prepared-resend-$id')),
            )
            .onPressed,
        isNotNull,
      );
      for (final action in ['display', 'copy', 'sms', 'share'])
        expect(
          t
              .widget<OutlinedButton>(
                find.byKey(ValueKey('prepared-$action-$id')),
              )
              .onPressed,
          isNull,
        );
      expect(actions, isEmpty);
    },
  );
  test(
    'login yes/no/unknown comes from visible Auth sign-in activity, not registration existence',
    () {
      InitialRegistrationEmployee employee({
        bool visible = true,
        String? last,
        bool active = true,
      }) => InitialRegistrationEmployee(
        id: id,
        name: 'Fixture',
        phone: '09000000000',
        invited: true,
        workerActive: active,
        progress: EmployeeRegistrationProgress.inProgress,
        registrationFacts: EmployeeRegistrationFacts.fromJson({
          'contract_version': 1,
          'account_active': true,
          'last_invitation_cancelled': false,
          'auth_activity_visible': visible,
          'auth_last_sign_in_at': last,
        }),
      );
      expect(employee(last: '2026-12-01T00:00:00Z').hasSignedIn, true);
      expect(employee().hasSignedIn, false);
      expect(employee(visible: false).hasSignedIn, isNull);
      expect(employee(active: false).hasSignedIn, isNull);
    },
  );
  test('prepared code metadata remains strict and never admits secrets', () {
    expect(
      () => CompanyRegistrationProgress76.fromJson({
        ...row(true),
        'prepared_code_state132': 'made-up',
      }),
      throwsFormatException,
    );
    expect(
      () => CompanyRegistrationProgress76.fromJson({
        ...row(true),
        'code': 'a' * 48,
      }),
      throwsFormatException,
    );
  });
}

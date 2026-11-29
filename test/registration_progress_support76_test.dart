import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/registration_initial_setup.dart';

import 'employee_registration_progress57_test.dart' as old;

Map<String, Object?> guide({
  String state = 'saved',
  bool recommendedMissing = false,
  String? role = 'worker',
  bool? applicable = true,
  String reason = '',
}) => {
  'guide_contract_version': 1,
  'role': role,
  'applicable': applicable,
  'unknown_reason': reason,
  'tasks': applicable == false
      ? []
      : [
          {
            'key': 'personal_profile',
            'action_key': 'profile',
            'required_for_completion': true,
            'checkpoints': [
              {
                'key': 'display_name',
                'label': '氏名',
                'state': state,
                'evidence_key': state == 'saved'
                    ? 'profile:fixture:name'
                    : null,
                'status_label': null,
              },
            ],
          },
          if (recommendedMissing)
            {
              'key': 'personnel_details_recommended',
              'action_key': 'profile',
              'required_for_completion': false,
              'checkpoints': [
                {
                  'key': 'address',
                  'label': '住所',
                  'state': 'missing',
                  'evidence_key': null,
                  'status_label': null,
                },
              ],
            },
        ],
};
Map<String, Object?> facts({
  bool active = true,
  Map<String, Object?>? initialSetup,
  bool cancelled = false,
}) => {
  'contract_version': 1,
  'account_active': active,
  'last_invitation_cancelled': cancelled,
  'auth_activity_visible': false,
  'auth_last_sign_in_at': null,
  'initial_setup': initialSetup,
  'invitation_created_at': null,
  'invitation_expires_at': null,
  'password_changed_at': null,
  'submitted_at': null,
  'approved_at': null,
};
InitialRegistrationEmployee employee(
  String state, {
  String? status,
  Map<String, Object?>? detail,
  bool expired = false,
}) {
  final parsed = EmployeeRegistrationProgressRow.fromJson({
    ...old.row(state),
    'invitation_status': status ?? old.row(state)['invitation_status'],
    'initial_password_expired': expired,
    if (detail != null) 'registration_details': detail,
  });
  return InitialRegistrationEmployee(
    id: parsed.id,
    name: parsed.name,
    phone: parsed.phone,
    invited: parsed.accountLinked,
    progress: parsed.progress,
    registrationBasis: parsed.basis,
    invitationId: parsed.invitationId,
    invitationStatus: parsed.invitationStatus,
    initialPasswordExpired: parsed.expired,
    registrationFacts: parsed.facts,
    workerActive: parsed.workerActive,
    hasActiveMembership: parsed.hasActiveMembership,
  );
}

EmployeeRegistrationJourney journey(InitialRegistrationEmployee employee) =>
    EmployeeRegistrationJourney.from(
      progress: employee.progress,
      invitation: employee.invitationStatus,
      expired: employee.initialPasswordExpired,
      basis: employee.registrationBasis,
      english: false,
      facts: employee.registrationFacts,
    );
void main() {
  for (final entry in {
    'invited': 1,
    'password_changed': 2,
    'profile_pending': 2,
  }.entries) {
    test('authoritative ${entry.key} retained and staged', () {
      final value = employee('in_progress', status: entry.key);
      expect(value.invitationStatus, isNotNull);
      expect(journey(value).completed.length, entry.value);
      expect(value.supportComplete, isFalse);
    });
  }
  test(
    'submitted request completes details and submission but not approval',
    () {
      final value = employee('awaiting_approval');
      expect(journey(value).completed.length, 4);
      expect(journey(value).current, 4);
      expect(journey(value).nextActor, '管理者');
    },
  );
  test('expiry and cancellation are not inferred from account linkage', () {
    final expired = employee('in_progress', status: 'invited', expired: true);
    expect(journey(expired).label, contains('期限切れ'));
    final cancelled = employee('not_invited', detail: facts(cancelled: true));
    expect(journey(cancelled).label, contains('取消'));
    expect(cancelled.supportComplete, isFalse);
  });
  test(
    'active membership without account-active evidence is not all green',
    () {
      final base = old.row('registered')..remove('registration_details');
      final parsed = EmployeeRegistrationProgressRow.fromJson(base);
      final value = InitialRegistrationEmployee(
        id: parsed.id,
        name: parsed.name,
        phone: parsed.phone,
        invited: true,
        progress: parsed.progress,
        registrationBasis: parsed.basis,
        workerActive: parsed.workerActive,
        hasActiveMembership: parsed.hasActiveMembership,
      );
      expect(value.supportComplete, isFalse);
      expect(journey(value).completed.length, 6);
      expect(journey(value).label, contains('未確認'));
    },
  );
  test('banned/deleted inactive account remains in progress', () {
    final value = employee(
      'registered',
      detail: facts(active: false, initialSetup: guide()),
    );
    expect(value.supportComplete, isFalse);
    expect(journey(value).completed.length, 6);
  });
  test('ready registration is first milestone while guide missing', () {
    final value = employee(
      'registered',
      detail: facts(initialSetup: guide(state: 'missing')),
    );
    expect(value.supportComplete, isFalse);
    expect(journey(value).completed.length, 7);
    expect(journey(value).label, contains('利用可能'));
  });
  test('only canonical required guide completion yields all green', () {
    final value = employee(
      'registered',
      detail: facts(initialSetup: guide(recommendedMissing: true)),
    );
    expect(value.supportComplete, isTrue);
    expect(journey(value).completed.length, 8);
    expect(journey(value).label, contains('登録・初期設定完了'));
  });
  test(
    'unknown role/unknown source and empty task registry never complete',
    () {
      for (final raw in [
        guide(state: 'unknown'),
        guide(role: null),
        guide(reason: 'scope_unverified'),
        {...guide(), 'tasks': []},
      ]) {
        final value = employee('registered', detail: facts(initialSetup: raw));
        expect(value.supportComplete, isFalse);
      }
    },
  );
  test('all required exemptions reuse canonical denominator rules', () {
    final value = employee(
      'registered',
      detail: facts(initialSetup: guide(state: 'not_applicable')),
    );
    expect(value.supportComplete, isTrue);
  });
  test('viewer explicit guide exemption only matches viewer row kind', () {
    final raw = {
      ...old.row('registered'),
      'registration_kind': 'viewer',
      'registration_details': facts(
        initialSetup: guide(role: 'viewer', applicable: false),
      ),
    };
    final value = EmployeeRegistrationProgressRow.fromJson(raw);
    expect(value.facts!.initialSetup!.isComplete, isTrue);
    expect(
      () => EmployeeRegistrationProgressRow.fromJson({
        ...raw,
        'registration_kind': 'employee',
      }),
      throwsFormatException,
    );
  });
  test(
    'saved checkpoint without evidence and malformed timestamps fail closed',
    () {
      expect(
        () => RegistrationInitialSetup.fromJson({
          ...guide(),
          'tasks': [
            {
              'key': 'personal_profile',
              'action_key': 'profile',
              'required_for_completion': true,
              'checkpoints': [
                {'key': 'name', 'state': 'saved'},
              ],
            },
          ],
        }),
        throwsFormatException,
      );
      expect(
        () => EmployeeRegistrationFacts.fromJson({
          ...facts(),
          'approved_at': 'not-a-date',
        }),
        throwsFormatException,
      );
    },
  );
  test('non-admin authentication activity never reaches display model', () {
    expect(
      () => EmployeeRegistrationFacts.fromJson({
        ...facts(),
        'auth_last_sign_in_at': '2026-11-27T00:00:00Z',
      }),
      throwsFormatException,
    );
  });
}

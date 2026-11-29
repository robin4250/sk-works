import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_registration_advice77.dart';
import 'package:sk_works/features/people/employee_registration_progress.dart';

EmployeeRegistrationFacts facts({String state = 'missing', bool active = true}) =>
    EmployeeRegistrationFacts.fromJson({
      'contract_version': 1,
      'account_active': active,
      'last_invitation_cancelled': false,
      'auth_activity_visible': false,
      'initial_setup': {
        'guide_contract_version': 1,
        'role': 'worker',
        'applicable': true,
        'unknown_reason': null,
        'tasks': [
          {
            'key': 'required_documents',
            'action_key': 'document_register',
            'required_for_completion': true,
            'checkpoints': [
              {
                'key': 'bank',
                'label': '銀行口座情報',
                'state': state,
                'evidence_key': state == 'saved' ? 'fixture:saved' : null,
              },
            ],
          },
        ],
      },
    });

String advice(EmployeeRegistrationProgress p,
        {EmployeeInvitationStatus? invitation,
        bool expired = false,
        EmployeeRegistrationFacts? evidence,
        bool english = false}) =>
    employeeRegistrationAdvice77(
      progress: p,
      invitation: invitation,
      expired: expired,
      facts: evidence,
      english: english,
    );

void main() {
  test('profile pending explains why no administrator approval has arrived', () {
    final value = advice(EmployeeRegistrationProgress.inProgress,
        invitation: EmployeeInvitationStatus.profilePending);
    expect(value, contains('初回パスワード設定は済んでいます'));
    expect(value, contains('申請送信前'));
    expect(value, contains('承認一覧にはまだ出ません'));
    expect(value, isNot(contains('再発行')));
  });
  test('submitted request guides administrator rather than resubmission', () {
    final value = advice(EmployeeRegistrationProgress.awaitingApproval,
        invitation: EmployeeInvitationStatus.approvalPending);
    expect(value, contains('管理者側'));
    expect(value, contains('再申請は不要'));
  });
  test('expired first invite directs reissue to administrator only', () {
    final value = advice(EmployeeRegistrationProgress.inProgress,
        invitation: EmployeeInvitationStatus.invited, expired: true);
    expect(value, contains('管理者側'));
    expect(value, contains('初回パスワードを再発行'));
  });
  test('missing document names and opening location are given to supporter', () {
    final value = advice(EmployeeRegistrationProgress.registered,
        evidence: facts());
    expect(value, contains('準備ガイドを開く'));
    expect(value, contains('1項目（銀行口座情報）'));
    expect(value, contains('提出要否・免除'));
  });
  test('unknown evidence is not described as missing', () {
    final value = advice(EmployeeRegistrationProgress.registered,
        evidence: facts(state: 'unknown'));
    expect(value, contains('未確認の項目が1件'));
    expect(value, isNot(contains('未登録の1項目')));
  });
  test('complete guide needs no additional registration', () {
    expect(
        advice(EmployeeRegistrationProgress.registered,
            evidence: facts(state: 'saved')),
        contains('追加の登録案内は不要'));
  });
  test('unavailable registered account does not instruct fresh registration', () {
    expect(
        advice(EmployeeRegistrationProgress.registered,
            evidence: facts(active: false)),
        contains('やり直しを案内しない'));
  });
  test('English profile-pending guidance is available', () {
    expect(
        advice(EmployeeRegistrationProgress.inProgress,
            invitation: EmployeeInvitationStatus.profilePending, english: true),
        contains('It will appear in Approvals after submission'));
  });
}

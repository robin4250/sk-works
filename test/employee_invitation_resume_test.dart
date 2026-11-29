import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/auth/employee_registration_continuation_hint.dart';
import 'package:sk_works/features/people/employee_invitation_resume_card.dart';
import 'package:sk_works/features/people/employee_invitation_resume_repository.dart';

const worker = '30000000-0000-4000-8000-000000000001';
const invite = '50000000-0000-4000-8000-000000000001';
EmployeeInvitationResume value({
  String status = 'profile_pending',
  bool legacy = false,
}) => EmployeeInvitationResume.fromJson({
  'contract_version': 1,
  'worker_id': worker,
  'invitation_id': invite,
  'phone': '+817000000000',
  'status': status,
  'expires_at': '2000-01-01T00:00:00Z',
  'can_extend': false,
  'can_continue': !legacy,
  'legacy_without_auth': legacy,
  'password_reissued': false,
  'sms_delivery': 'unknown',
}, workerId: worker);

class FakeGateway implements EmployeeInvitationResumeGateway {
  FakeGateway(this.result);
  EmployeeInvitationResume result;
  int retired = 0;
  @override
  Future<EmployeeInvitationResume?> load(String workerId) async => result;
  @override
  Future<EmployeeInvitationResume> extend(
    EmployeeInvitationResume value,
    String id,
  ) async => throw StateError('not used');
  @override
  Future<void> retireLegacy(EmployeeInvitationResume value, String id) async {
    retired++;
  }
}

void main() {
  test(
    'continuation hint changes display only on verified exact employee guide',
    () {
      final uri = Uri.parse(
        'https://app.skojapan.com/?lang=en&continue=1&device=android#/?guide_invite=$invite',
      );
      expect(
        employeeRegistrationContinuationHint(uri, verifiedEmployeeGuide: true),
        true,
      );
      expect(
        employeeRegistrationContinuationHint(uri, verifiedEmployeeGuide: false),
        false,
      );
      for (final u in [
        'https://app.skojapan.com/?lang=ja',
        'http://app.skojapan.com/?continue=1',
        'https://evil.invalid/?continue=1#/?guide_invite=$invite',
        'https://app.skojapan.com/?continue=1&continue=1#/?guide_invite=$invite',
      ]) {
        expect(
          employeeRegistrationContinuationHint(
            Uri.parse(u),
            verifiedEmployeeGuide: true,
          ),
          false,
        );
      }
    },
  );
  test(
    'verified continuation survives startup consuming the guide fragment',
    () {
      final consumed = Uri.parse(
        'https://app.skojapan.com/?lang=en&continue=1&device=android',
      );
      expect(
        employeeRegistrationContinuationHint(
          consumed,
          verifiedEmployeeGuide: true,
        ),
        true,
      );
      expect(
        employeeRegistrationContinuationHint(
          consumed,
          verifiedEmployeeGuide: false,
        ),
        false,
      );
      expect(
        employeeRegistrationContinuationHint(
          Uri.parse('https://app.skojapan.com/?continue=1&continue=1'),
          verifiedEmployeeGuide: true,
        ),
        false,
      );
    },
  );
  test('continuation SMS keeps language and UUID without any password', () {
    final text = value().guideSms;
    expect(text, contains('continue=1'));
    expect(text, contains('lang=ja'));
    expect(text, contains('lang=en'));
    expect(text, contains(invite));
    expect(text, isNot(contains('+817000000000')));
  });
  test('response cannot claim another worker or a reissued password', () {
    expect(
      () => EmployeeInvitationResume.fromJson({
        'contract_version': 1,
        'worker_id': 'other',
      }, workerId: worker),
      throwsStateError,
    );
  });
  testWidgets(
    'existing permanent password gets continuation links, never retirement',
    (tester) async {
      final gateway = FakeGateway(value());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: EmployeeInvitationResumeCard(
                workerId: worker,
                gateway: gateway,
                onLegacyRetired: () async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('案内URLのSMSを作成'), findsOneWidget);
      expect(find.text('期限切れの旧案内を終了して招待を作成'), findsNothing);
      expect(find.textContaining('本パスワードは設定済み'), findsOneWidget);
    },
  );
  testWidgets(
    'expired Auth-less legacy retires before ordinary invitation callback',
    (tester) async {
      final gateway = FakeGateway(value(status: 'invited', legacy: true));
      var created = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: EmployeeInvitationResumeCard(
                workerId: worker,
                gateway: gateway,
                onLegacyRetired: () async {
                  expect(gateway.retired, 1);
                  created++;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('案内URLのSMSを作成'), findsNothing);
      await tester.tap(find.text('期限切れの旧案内を終了して招待を作成'));
      await tester.pumpAndSettle();
      expect(gateway.retired, 1);
      expect(created, 1);
    },
  );
}

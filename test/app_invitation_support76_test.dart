import 'package:flutter_test/flutter_test.dart';

import 'package:sk_works/features/referrals/app_invitation_support76.dart';

Map<String, dynamic> row({
  bool registered = true,
  bool? active = true,
  bool known = true,
  bool complete = true,
}) => {
  'id': '4f54aa69-320d-4ef1-b89b-a708dcd29704',
  'name': 'Test invitation',
  'created_at': '2026-11-27T00:00:00Z',
  'registration_confirmed': registered,
  'account_active': active,
  'initial_setup': {
    'guide_contract_version': 1,
    'applicable': known ? true : null,
    'role': known ? 'employee' : null,
    'unknown_reason': known ? '' : 'scope_unconfirmed',
    'tasks': known
        ? [
            {
              'key': 'support_1',
              'action_key': 'profile',
              'required_for_completion': true,
              'checkpoints': [
                {
                  'key': 'field_1',
                  'state': complete ? 'saved' : 'missing',
                  'evidence_key': complete ? 'opaque-proof' : null,
                },
              ],
            },
          ]
        : [],
  },
};
void main() {
  test(
    'approval routing is explicit and legacy invitation IDs never become approval codes',
    () {
      final legacy = AppInvitationSupportItem76.fromJson(row());
      expect(legacy.approvalRequestId, isNull);
      expect(legacy.approvalState, 'unlinked');
      final linked = AppInvitationSupportItem76.fromJson({
        ...row(),
        'approval_request_id': '10000000-0000-4000-8000-000000000001',
        'approval_state': 'available',
      });
      expect(linked.approvalRequestId, '10000000-0000-4000-8000-000000000001');
      expect(
        () => AppInvitationSupportItem76.fromJson({
          ...row(),
          'approval_request_id': 'arbitrary-request',
        }),
        throwsFormatException,
      );
      expect(
        () => AppInvitationSupportItem76.fromJson({
          ...row(),
          'approval_state': 'invented',
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'All Green requires both a usable registration and canonical required setup',
    () {
      final x = AppInvitationSupportItem76.fromJson(row());
      expect(x.isComplete, isTrue);
      expect(x.steps(false).every((s) => s.complete), isTrue);
    },
  );
  test(
    'usable account alone remains in progress until required setup is complete',
    () {
      final x = AppInvitationSupportItem76.fromJson(row(complete: false));
      expect(x.isComplete, isFalse);
      expect(x.steps(false)[2].complete, isTrue);
      expect(x.steps(false).last.complete, isFalse);
    },
  );
  test('unknown guide never becomes a completed invitation', () {
    expect(
      AppInvitationSupportItem76.fromJson(row(known: false)).isComplete,
      isFalse,
    );
  });
  test(
    'inactive account cannot remain All Green even if its old setup is complete',
    () {
      expect(
        AppInvitationSupportItem76.fromJson(row(active: false)).isComplete,
        isFalse,
      );
    },
  );
  test('preparing an invitation never proves recipient registration', () {
    final x = AppInvitationSupportItem76.fromJson(
      row(registered: false, active: null, known: false),
    );
    expect(x.isComplete, isFalse);
    expect(x.steps(false).where((s) => s.complete).length, 1);
  });
  test('inconsistent registration evidence is rejected', () {
    expect(
      () => AppInvitationSupportItem76.fromJson(row(registered: false)),
      throwsFormatException,
    );
    final x = row();
    ((x['initial_setup'] as Map)['tasks'][0]['checkpoints'][0] as Map).remove(
      'evidence_key',
    );
    expect(() => AppInvitationSupportItem76.fromJson(x), throwsFormatException);
  });
}

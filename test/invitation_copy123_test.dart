import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/referrals/app_installation_invitation.dart';
import 'package:sk_works/features/referrals/app_referral_receipt_section76.dart';

import 'package:sk_works/features/settings/registration_approval_message123.dart';

void main() {
  test('approval SMS has isolated exact code and rejects referral ID', () {
    final code = 'a' * 48;
    expect(
      registrationApprovalMessage123(
        code,
        'https://skojapan.com/install/invite/',
      ),
      contains('Code\n\n$code\n\n'),
    );
    expect(
      () => registrationApprovalMessage123(
        '10000000-0000-4000-8000-000000000001',
        '',
      ),
      throwsFormatException,
    );
  });
  const id = '10000000-0000-4000-8000-000000000001';
  test('issued number occupies its own paragraph unchanged', () {
    expect(
      separateInvitationCodeForCopy123('案内\n招待番号: $id\n次の案内'),
      '案内\n\n次の案内',
    );
  });
  test(
    'same invitation repeated in bilingual guide and SMS is one invitation',
    () {
      expect(
        appReferralReceiptCode76(
          '番号 $id\nhttps://skojapan.com/install/invite/?lang=ja#invite=$id\nhttps://skojapan.com/install/invite/?lang=en#invite=$id',
        ),
        id,
      );
      expect(
        appReferralReceiptCode76('$id 20000000-0000-4000-8000-000000000002'),
        isNull,
      );
      expect(appReferralReceiptCode76('invalid'), isNull);
    },
  );
}

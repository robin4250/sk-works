import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/referrals/app_referral_page.dart';
import 'package:sk_works/features/settings/registration_approval_actions123.dart';
import 'app_referral_distribution_test.dart' show ChannelRepository;
import 'app_referral_distribution_test.dart' as distribution;
import 'fixtures/referral_authenticated_client.dart';

void main() {
  setUp(() async {
    distribution.referralClient = await referralAuthenticatedClient();
  });
  tearDown(() async {
    await distribution.referralClient.dispose();
  });
  testWidgets('SKO invitation exposes four protected registration actions', (
    t,
  ) async {
    final actions = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: AppReferralPage(
          repository: ChannelRepository(),
          master: true,
          onApprovalCode: actions.add,
        ),
      ),
    );
    await t.pumpAndSettle();
    final entry = find.byKey(const Key('sko-approval-manage130'));
    await t.ensureVisible(entry);
    await t.tap(entry);
    await t.pumpAndSettle();
    expect(actions, ['display']);
    expect(find.text('承認コードコピー'), findsNothing);
    await t.pumpWidget(
      MaterialApp(
        home: AppReferralPage(
          key: UniqueKey(),
          repository: ChannelRepository(),
          master: true,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sko-approval-actions127')), findsNothing);
  });
  for (final action in ['copy', 'sms', 'share']) {
    testWidgets(
      'issued code resumes requested $action once and does not run after scope loss',
      (t) async {
        final calls = <String>[];
        bool current = true;
        Widget host() => MaterialApp(
          home: Scaffold(
            body: RegistrationApprovalActions123(
              key: UniqueKey(),
              code: 'a' * 48,
              canUse: () => current,
              initialAction: action,
              copyCode: () async {
                calls.add('copy');
              },
              composeSms: () async {
                calls.add('sms');
              },
              shareMessage: () async {
                calls.add('share');
              },
            ),
          ),
        );
        await t.pumpWidget(host());
        await t.pumpAndSettle();
        expect(calls, [action]);
        current = false;
        await t.pumpWidget(host());
        await t.pumpAndSettle();
        expect(calls, [action]);
      },
    );
  }
}

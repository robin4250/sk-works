import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/referrals/app_referral_page.dart';
import 'package:sk_works/features/settings/registration_approval_actions123.dart';
import 'app_referral_distribution_test.dart' show ChannelRepository;

void main() {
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
    for (final action in ['display', 'copy', 'sms', 'share']) {
      final f = find.byKey(Key('sko-approval-${action}127'));
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
    }
    expect(actions, ['display', 'copy', 'sms', 'share']);
    expect(find.textContaining('マスター本人確認後'), findsOneWidget);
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

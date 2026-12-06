import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/support/support_invitation_route147.dart';
import 'package:sk_works/features/auth/invitation_launch_context.dart';
import 'package:sk_works/features/support/support_sub_id_repository142.dart';
import 'support_sub_id142_test.dart' as fixture;

void main() {
  final token = List.filled(64, 'a').join();
  final fragment = '/support-invite?token=$token';
  test('support invitation fragment survives startup hash cleanup', () {
    expect(
      resolveInvitationLaunchFragment(
        Uri.https('app.skojapan.com', '/').replace(fragment: fragment),
        null,
      ),
      fragment,
    );
    expect(
      resolveInvitationLaunchFragment(
        Uri.https('app.skojapan.com', '/'),
        fragment,
      ),
      fragment,
    );
    expect(
      resolveInvitationLaunchFragment(
        Uri.https(
          'app.skojapan.com',
          '/',
        ).replace(fragment: '/support-invite?token=bad'),
        fragment,
      ),
      null,
    );
  });
  test(
    'native support links are separate from OAuth callback and reject duplicates',
    () {
      expect(
        supportInvitationToken147(
          Uri.parse(
            'com.skworks.sko://login-callback/support-invite?token=$token',
          ),
        ),
        token,
      );
      for (final url in [
        'com.skworks.sko://login-callback?token=$token',
        'com.skworks.sko://login-callback/support-invite?token=$token&token=$token',
        'com.skworks.sko://login-callback/support-invite?token=$token&code=oauth',
      ]) {
        expect(supportInvitationToken147(Uri.parse(url)), null);
      }
    },
  );
  test('147 list requires explicit approval fields', () {
    final old = fixture.response([fixture.item(1)])..['contract_version'] = 147;
    expect(
      () => SupportSubPage142.parse(old, fixture.actor, contractVersion: 147),
      throwsFormatException,
    );
    old['items'] = [
      {
        ...fixture.item(1),
        'company_approved': false,
        'can_set_credentials': false,
        'approval_kind': 'pending',
      },
    ];
    expect(
      SupportSubPage142.parse(
        old,
        fixture.actor,
        contractVersion: 147,
      ).items.length,
      1,
    );
  });
  test('ended links never offer credentials', () {
    expect(
      () => SupportSubId142.parse({
        ...fixture.item(1),
        'state': 'ended',
        'link_state': 'detached',
        'can_set_credentials': true,
      }),
      throwsFormatException,
    );
  });
}

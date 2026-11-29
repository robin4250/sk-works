import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/auth/invitation_launch_context.dart';
import 'package:sk_works/international/language_uri.dart';

void main() {
  const first = '/?guide_invite=00000000-0000-4000-8000-000000000001';
  const second = '/?guide_invite=00000000-0000-4000-8000-000000000002';
  const company =
      '/?customer_invite=0123456789abcdef0123456789abcdef0123456789abcdef';
  test(
    'native employee link keeps UUID and language but never accepts OAuth or credentials',
    () {
      final base = 'com.skworks.sko://login-callback/employee-registration';
      const code = '00000000-0000-4000-8000-000000000001';
      final parsed = employeeRegistrationLaunchUri(
        Uri.parse('$base?guide_invite=$code&lang=en'),
      );
      expect(parsed?.fragment, '/?guide_invite=$code');
      expect(parsed?.queryParameters['lang'], 'en');
      for (final bad in [
        '$base?guide_invite=$code&code=auth',
        '$base?guide_invite=$code&phone=09000000000',
        '$base?guide_invite=$code&lang=bad',
        '$base?guide_invite=bad',
        '$base?guide_invite=$code&guide_invite=$code',
        'com.skworks.sko://login-callback/?code=auth',
        'https://app.skojapan.com/?guide_invite=$code',
      ]) {
        expect(employeeRegistrationLaunchUri(Uri.parse(bad)), isNull);
      }
    },
  );
  test(
    'malformed explicit recipient never revives a cached different invite',
    () {
      final bad = Uri.parse('https://app.example/#/?guide_invite=expired');
      expect(hasInvitationGuideRequest(bad), isTrue);
      expect(resolveInvitationLaunchFragment(bad, first), isNull);
    },
  );
  test('employee guide requires exact supported kind and nonempty company', () {
    expect(
      validEmployeeGuideContext({'kind': 'employee', 'sender': 'Company'}),
      isTrue,
    );
    expect(
      validEmployeeGuideContext({'kind': 'admin', 'sender': 'Company'}),
      isTrue,
    );
    for (final info in [
      null,
      {'kind': 'employee', 'sender': ''},
      {'kind': 'general', 'sender': 'Company'},
    ]) {
      expect(validEmployeeGuideContext(info), isFalse);
    }
  });
  test(
    'guide context survives initial hash cleanup, language change and reload',
    () {
      final launch = Uri.parse('https://app.example/index.html?lang=en#$first');
      final stored = resolveInvitationLaunchFragment(launch, null);
      expect(stored, first);
      final routed = launch.replace(fragment: '');
      final japanese = withLanguageQuery(routed, 'ja');
      expect(resolveInvitationLaunchFragment(japanese, stored), first);
      final englishReload = Uri.parse(
        withLanguageQuery(japanese, 'en').toString(),
      );
      expect(resolveInvitationLaunchFragment(englishReload, stored), first);
      expect(englishReload.queryParameters['lang'], 'en');
    },
  );
  test(
    'new guide and company invitations replace each other, preserving exact tokens',
    () {
      expect(
        resolveInvitationLaunchFragment(
          Uri.parse('https://app.example/#$second'),
          first,
        ),
        second,
      );
      expect(
        resolveInvitationLaunchFragment(
          Uri.parse('https://app.example/#$company'),
          first,
        ),
        company,
      );
      expect(
        resolveInvitationLaunchFragment(
          Uri.parse('https://app.example/#$first'),
          company,
        ),
        first,
      );
    },
  );
  test('completed invitation clear restores ordinary noninvitation launch', () {
    expect(
      resolveInvitationLaunchFragment(
        Uri.parse('https://app.example/?lang=en'),
        null,
      ),
      isNull,
    );
  });
  test(
    'cached OAuth credentials, malformed invite codes and untrusted routes are never replayed',
    () {
      final launch = Uri.parse('https://app.example/?lang=en');
      for (final rejected in [
        'access_token=private&refresh_token=private',
        '/?guide_invite=not-a-token',
        '/?customer_invite=short',
        '/other?guide_invite=00000000-0000-4000-8000-000000000001',
      ]) {
        expect(resolveInvitationLaunchFragment(launch, rejected), isNull);
      }
    },
  );
}

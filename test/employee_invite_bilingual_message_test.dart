import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/employee_invite_sms.dart';
import 'package:sk_works/features/referrals/app_installation_invitation.dart';

void main() {
  const code = '00000000-0000-4000-8000-000000000055';
  const invite = EmployeeInviteResult(
    inviteId: code,
    name: '検証用 Recipient',
    phone: '09000000000',
    temporaryPassword: 'fixture-first-password',
    qrPayload: 'fixture-qr',
  );

  List<Uri> links(String message) => message
      .split('\n')
      .where((line) => line.startsWith('https://skojapan.com/'))
      .map(Uri.parse)
      .toList();

  test(
    'employee message is bilingual with the same authorized invitation in both links',
    () {
      final body = employeeInviteSms(invite);
      expect(body, isNot(contains(invite.name)));
      expect(body, isNot(contains(invite.phone)));
      expect(body, contains('日本語で開く'));
      expect(body, contains('Open in English'));
      expect(body, endsWith('\n\n${invite.temporaryPassword}'));
      expect(body.split('\n\n').last, invite.temporaryPassword);
      expect(body, isNot(contains(employeeInviteWorkGuide)));
      expect(body.length, lessThan(500));
      final urls = links(body);
      expect(urls.length, 2);
      expect(urls.map((uri) => uri.queryParameters['lang']), ['ja', 'en']);
      for (final uri in urls) {
        expect(uri.fragment, 'invite=$code');
        expect(uri.path, '/install/invite/');
        expect(uri.queryParameters.keys, ['lang']);
        expect(uri.toString(), isNot(contains(invite.phone)));
        expect(uri.toString(), isNot(contains(invite.temporaryPassword)));
      }
      expect(body.split(invite.temporaryPassword).length - 1, 1);
      expect(invite.qrPayload, 'fixture-qr');
    },
  );

  test(
    'viewer uses the same secure link without changing role or credentials',
    () {
      final body = employeeInviteSms(invite, isViewerInvitation: true);
      expect(body, employeeInviteSms(invite));
      for (final uri in links(body)) {
        expect(uri.fragment, 'invite=$code');
        expect(uri.queryParameters.keys, ['lang']);
      }
      expect(body, contains(invite.temporaryPassword));
    },
  );

  test(
    'language links preserve encoded fragments and unrelated repeated query parameters',
    () {
      const original =
          'https://skojapan.com/install/invite/?source=employee&tag=a&tag=b&lang=ja#invite=$code&label=Company%20%26%20Team';
      final english = skoGuideLinkForLanguage(original, 'en');
      final uri = Uri.parse(english);
      expect(uri.queryParametersAll['source'], ['employee']);
      expect(uri.queryParametersAll['tag'], ['a', 'b']);
      expect(uri.queryParametersAll['lang'], ['en']);
      expect(
        english.substring(english.indexOf('#')),
        original.substring(original.indexOf('#')),
      );
      expect(
        () => skoGuideLinkForLanguage(original, 'other'),
        throwsArgumentError,
      );
    },
  );

  test(
    'guide-only message contains both languages without first-login secrets',
    () {
      expect(employeeAppGuideSms, contains('Employee registration'));
      expect(employeeAppGuideSms, contains('Already using SKO?'));
      final urls = links(employeeAppGuideSms);
      expect(urls.map((uri) => uri.queryParameters['lang']), ['ja', 'en']);
      expect(urls.every((uri) => uri.fragment.isEmpty), isTrue);
      expect(employeeAppGuideSms, isNot(contains(invite.temporaryPassword)));
      expect(employeeAppGuideSms, isNot(contains(invite.phone)));
    },
  );

  test(
    'existing-account guidance retains the original claim code and sign-in flow',
    () {
      const claim = 'fixture-existing-account-code';
      final body = employeeExistingAccountInviteMessage(claim);
      expect(body, contains('従業員の招待を受け取る'));
      expect(body, contains('Receive employee invitation'));
      expect(body, contains('招待コード / Invitation code\n\n$claim\n\n'));
      expect(body.split(claim).length - 1, 1);
      expect(body, isNot(contains(invite.temporaryPassword)));
      expect(links(body).map((uri) => uri.queryParameters['lang']), [
        'ja',
        'en',
      ]);
    },
  );

  test(
    'all shared invitation guides offer recipient language independently of sender language',
    () {
      for (final kind in [
        'employee',
        'friends',
        'invite',
        'partner',
        'client',
      ]) {
        for (final english in [false, true]) {
          final guide = 'https://skojapan.com/install/$kind/#invite=$code';
          final body = appendSkoInstallationInvitation(
            'Authorized original invitation',
            guideUrl: guide,
            english: english,
            includeTestFlight: false,
          );
          expect(body, startsWith('Authorized original invitation'));
          expect(body, contains('日本語で開く'));
          expect(body, contains('Open in English'));
          expect(body, contains('インストールだけでは登録・会社連携は完了しません'));
          expect(
            body,
            contains(
              'Installing the app does not complete registration or company linking.',
            ),
          );
          expect(links(body).map((uri) => uri.fragment), [
            'invite=$code',
            'invite=$code',
          ]);
          expect(body, isNot(contains(skoTestFlightInvitationUrl)));
        }
      }
    },
  );
  test(
    'a pre-existing guide is replaced with both language links without an unlocalized bypass',
    () {
      const guide = 'https://skojapan.com/install/invite/#invite=$code';
      final body = appendSkoInstallationInvitation(
        'Company name remains unchanged\n$guide',
        guideUrl: guide,
        includeTestFlight: false,
      );
      expect(body, startsWith('Company name remains unchanged'));
      expect(links(body).length, 2);
      expect(links(body).map((uri) => uri.queryParameters['lang']), [
        'ja',
        'en',
      ]);
      final repeated = appendSkoInstallationInvitation(
        body,
        guideUrl: guide,
        includeTestFlight: false,
      );
      expect(links(repeated).length, 2);
    },
  );
}

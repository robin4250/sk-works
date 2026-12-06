import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/employee_invite_sms.dart';
import 'package:sk_works/features/referrals/app_installation_invitation.dart';

void main() {
  const id = '00000000-0000-4000-8000-000000000055';
  const invite = EmployeeInviteResult(
    inviteId: id,
    name: 'Private name',
    phone: '09000000000',
    temporaryPassword: 'fixture-first-password',
    qrPayload: 'fixture-qr',
  );
  List<String> urls(String body) =>
      RegExp(r'https://[^\s]+').allMatches(body).map((m) => m[0]!).toList();
  test(
    'employee and viewer get Japanese then English guides with one isolated code',
    () {
      for (final viewer in [false, true]) {
        final body = employeeInviteSms(invite, isViewerInvitation: viewer);
        expect(
          body,
          startsWith('${invite.temporaryPassword}\n\n\n最初に上のコードをコピーしてください\n\n日本語案内はこちらから\n'),
        );
        expect(body.split(invite.temporaryPassword), hasLength(2));
        expect(urls(body).map((url) => Uri.parse(url).queryParameters['lang']), ['ja', 'en']);
        expect(body, isNot(contains(invite.name)));
        expect(body, isNot(contains(invite.phone)));
        expect(urls(body), hasLength(2));
        for (final url in urls(body)) {
          expect(Uri.parse(url).fragment, 'invite=$id');
          expect(url, isNot(contains(invite.temporaryPassword)));
        }
        expect(body, contains('\n\nOpen the English guide here\n'));
      }
    },
  );
  test('English SMS keeps the same isolated code and one English guide', () {
    final code = 'a' * 48;
    final body = skoInitialCodeMessage131(code, '$skoInvitationGuideUrl#invite=$id', english: true);
    expect(body, startsWith('$code\n\n\nCopy the code above first.\n\n'));
    expect(urls(body), hasLength(1));
    expect(Uri.parse(urls(body).single).queryParameters['lang'], 'en');
    expect(Uri.parse(urls(body).single).fragment, 'invite=$id');
  });
  test('language helper preserves repeated query and invitation fragment', () {
    final uri = Uri.parse(
      skoGuideLinkForLanguage(
        'https://skojapan.com/install/invite/?tag=a&tag=b#invite=$id',
        'en',
      ),
    );
    expect(uri.queryParametersAll['tag'], ['a', 'b']);
    expect(uri.queryParameters['lang'], 'en');
    expect(uri.fragment, 'invite=$id');
    expect(
      () => skoGuideLinkForLanguage(uri.toString(), 'other'),
      throwsArgumentError,
    );
  });
  test('install-only draft removes obsolete URLs without inventing a code', () {
    final body = appendSkoInstallationInvitation(
      '案内\nhttps://testflight.apple.com/join/old\n招待番号: $id',
      guideUrl: '$skoInvitationGuideUrl#invite=$id',
    );
    expect(urls(body), ['$skoInvitationGuideUrl#invite=$id']);
    expect(body, contains('No code yet?'));
    expect(body, isNot(contains('招待番号')));
  });
  test(
    'already registered users retain membership acceptance and their code',
    () {
      final body = employeeExistingAccountInviteMessage('existing-claim-code');
      expect(body, contains('従業員の招待を受け取る'));
      expect(body, contains('existing-claim-code'));
      expect(urls(body), hasLength(2));
      expect(urls(employeeAppGuideSms), hasLength(1));
    },
  );
}

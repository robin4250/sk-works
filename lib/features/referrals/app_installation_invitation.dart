const skoInvitationGuideUrl = 'https://skojapan.com/install/invite/';

Uri? skoInvitationGuideLink(String code) {
  final format = RegExp(
    r'^(?:[a-f0-9]{48}|[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12})$',
  );
  if (!format.hasMatch(code)) return null;
  return Uri.parse(skoInvitationGuideUrl).replace(fragment: 'invite=$code');
}

const skoTestFlightInvitationUrl = 'https://testflight.apple.com/join/1rNHSpdC';

/// Set only the guide language. Invitation context stays in its original fragment.
String skoGuideLinkForLanguage(String guideUrl, String languageCode) {
  if (languageCode != 'ja' && languageCode != 'en') {
    throw ArgumentError.value(languageCode, 'languageCode');
  }
  final uri = Uri.parse(guideUrl);
  return uri
      .replace(
        queryParameters: {
          ...uri.queryParametersAll,
          'lang': [languageCode],
        },
      )
      .toString();
}

/// A single destination lets the recipient choose language and device there.
String skoBilingualGuideLinks(String guideUrl) =>
    'SKOダウンロード案内 / Download SKO\n$guideUrl';

/// Only use a credential already issued by the invitation's protected flow.
/// The guide URL never contains an employee temporary password.
String skoInitialCodeMessage131(String code, String guideUrl, {bool english = false}) {
  if (code.trim().isEmpty || code.contains(RegExp(r'[\r\n]'))) {
    throw const FormatException('コードを確認できません。');
  }
  final link = skoGuideLinkForLanguage(guideUrl, english ? 'en' : 'ja');
  final englishLink = skoGuideLinkForLanguage(guideUrl, 'en');
  return english
      ? '$code\n\n\nCopy the code above first.\n\nOpen the English guide here\n$link'
      : '$code\n\n\n最初に上のコードをコピーしてください\n\n日本語案内はこちらから\n$link\n\nOpen the English guide here\n$englishLink';
}

/// Installation-only invitations do not contain an approval credential.
String appendSkoInstallationInvitation(
  String message, {
  required String guideUrl,
  bool english = false,
  bool includeTestFlight = true,
}) {
  final lines = message.split(RegExp(r'\r?\n|\\n'));
  final retained = lines.where(
    (line) =>
        !line.contains(RegExp(r'https?://')) &&
        !line.contains(RegExp(r'招待番号|Invitation number')),
  );
  return [
    retained.join('\n').trim(),
    skoBilingualGuideLinks(guideUrl),
    'コードがまだ届いていない場合は、招待元に確認してください。登録済みの方は通常ログインしてください。\n'
        'No code yet? Contact the sender. Existing users: use your normal sign-in.',
  ].where((part) => part.isNotEmpty).join('\n\n');
}

/// Display formatting only; never alter the issued identifier or its destination.
String separateInvitationCodeForCopy123(
  String message,
) => message.replaceAllMapped(
  RegExp(
    r'(^|\n)(招待番号|招待コード|Invitation code|Invitation number)[:：][ \t]*([a-fA-F0-9-]{36,64})(?=\s|$)',
  ),
  (m) => m[3]!.length == 36 ? (m[1] ?? '') : '${m[1]}${m[2]}\n\n${m[3]}\n\n',
);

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

String skoBilingualGuideLinks(String guideUrl) =>
    '日本語で開く\n${skoGuideLinkForLanguage(guideUrl, 'ja')}\n\n'
    'Open in English\n${skoGuideLinkForLanguage(guideUrl, 'en')}';

/// App installation is separate from the registration or company-link action.
/// Called only after the caller has prepared an authorized invitation.
/// Recipient language selection is independent of the sender's app language.
String appendSkoInstallationInvitation(
  String message, {
  required String guideUrl,
  bool english = false,
  bool includeTestFlight = true,
}) {
  final parts = <String>[message];
  if (includeTestFlight && !message.contains(skoTestFlightInvitationUrl)) {
    parts.add('iPhone / iPad TestFlight:\n$skoTestFlightInvitationUrl');
  }
  if (guideUrl.isNotEmpty) {
    final languageLinks = skoBilingualGuideLinks(guideUrl);
    final bareGuide = RegExp(r'(^|\s)' + RegExp.escape(guideUrl) + r'(?=\s|$)');
    final messageWithLanguageLinks = message.replaceAllMapped(
      bareGuide,
      (match) => '${match.group(1)}$languageLinks',
    );
    parts[0] = messageWithLanguageLinks;
    final alreadyHasBothLanguages =
        message.contains(skoGuideLinkForLanguage(guideUrl, 'ja')) &&
        message.contains(skoGuideLinkForLanguage(guideUrl, 'en'));
    if (messageWithLanguageLinks == message && !alreadyHasBothLanguages) {
      parts.add(languageLinks);
    }
  }
  parts.add(
    'インストールだけでは登録・会社連携は完了しません。招待の種類に合った案内に沿って進めてください。その他の端末の対応状況は案内ページで確認してください。\n'
    'Installing the app does not complete registration or company linking. '
    'Follow the guide for your invitation. Check the guide for other supported devices.',
  );
  return parts.join('\n\n');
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

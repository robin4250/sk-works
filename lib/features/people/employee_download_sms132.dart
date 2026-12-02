import '../referrals/app_installation_invitation.dart';

/// Installation support never issues a code or changes an existing account.
String employeeDownloadSms132(String invitationId, {required bool english}) {
  final link = skoInvitationGuideLink(invitationId);
  if (link == null) throw const FormatException('Invalid invitation ID');
  return english
      ? '【Download SKO】\n\nOpen the guide below, choose your language and device, and install SKO.\n\n$link\n\nAlready registered on the web? In the app, choose regular sign-in and use the same phone number and password. Continue from where you stopped; do not register again. If you have not set a password, use the code in your latest initial invitation. Do not send your password in a reply.'
      : '【SKOダウンロードのご案内】\n\n下の案内を開き、言語・機種を選んでSKOを入れてください。\n\n$link\n\nWEBで登録済みの方は、アプリで通常ログインを選び、登録した電話番号・パスワードを入力してください。登録し直さず、途中から続けられます。まだパスワードを設定していない方は、最新の初回案内のコードを使ってください。パスワードを返信する必要はありません。';
}

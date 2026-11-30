/// The approval is issued by the existing protected review RPC, never by UI.
String registrationApprovalMessage123(
  String code,
  String link, {
  bool workPass = false,
}) {
  if (!RegExp(r'^[a-f0-9]{48}$').hasMatch(code)) {
    throw const FormatException('登録承認コードを確認できません。');
  }
  return '${workPass ? 'ワークパス' : 'SKO管理者'}の初回登録 / First registration\n\n'
      '登録承認コード / Registration approval code\n\n'
      '$code\n\n'
      'ご案内 / Registration guide\n$link\n\n'
      '初回登録の「登録承認コード」欄に入力してください。ログイン用パスワードとは別です。\n'
      'Enter this in Registration approval code during first registration. This is not your sign-in password.';
}

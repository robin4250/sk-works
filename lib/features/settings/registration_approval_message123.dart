import '../referrals/app_installation_invitation.dart';

/// The approval is issued by the existing protected review RPC, never by UI.
String registrationApprovalMessage123(
  String code,
  String link, {
  bool workPass = false,
}) {
  if (!RegExp(r'^[a-f0-9]{48}$').hasMatch(code)) {
    throw const FormatException('登録承認コードを確認できません。');
  }
  return skoInitialCodeMessage131(code, link);
}

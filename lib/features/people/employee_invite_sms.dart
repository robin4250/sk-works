import '../referrals/app_installation_invitation.dart';
import 'employee_invite_repository.dart';

const employeeInviteGuideUrl =
    'https://skojapan.com/install/employee/start.html';

String get employeeAppGuideSms =>
    '【SKO 従業員登録のご案内 / Employee registration】\n\n'
    '${skoBilingualGuideLinks(employeeInviteGuideUrl)}\n\n'
    'SKOを利用中の方は、登録済みの方法でログインしてください。'
    '初回ログイン情報が届いていない場合は、会社の担当者にご確認ください。\n'
    'Already using SKO? Sign in with your existing method. '
    'If you have not received your first sign-in details, contact your company.';

const employeeInviteWorkGuide =
    '出勤はメニューの「本日の出勤」から確認します。\n'
    '給与は「給与明細」で公開された自分の明細を確認します。\n'
    '請求書は、閲覧権限のある方が「請求書」から確認できます。\n\n'
    'Use Today\'s attendance in the menu for clock-in.\n'
    'View your published payslips in Payslips.\n'
    'Invoices are available only to people with invoice-viewing permission.';

/// Opens device selection before the verified employee-only form. Never put credentials in URLs.
Uri employeeInvitationDeviceSelectionLink(String inviteId) {
  if (!RegExp(
    r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$',
  ).hasMatch(inviteId)) {
    throw ArgumentError('Invalid employee invitation ID');
  }
  return Uri.parse(skoInvitationGuideUrl).replace(fragment: 'invite=$inviteId');
}

String employeeInviteSms(
  EmployeeInviteResult invite, {
  bool isViewerInvitation = false,
}) {
  final guide = employeeInvitationDeviceSelectionLink(
    invite.inviteId,
  ).toString();
  return '${skoBilingualGuideLinks(guide)}\n\n'
      '初回ログインパスワード / First sign-in password\n\n'
      '${invite.temporaryPassword}';
}

String employeeExistingAccountInviteMessage(String code) =>
    '【SKO 従業員招待 / Employee invitation】\n\n'
    '${skoBilingualGuideLinks(employeeInviteGuideUrl)}\n\n'
    'SKOに登録済みの方法でログインし、「従業員の招待を受け取る」を選んでください。\n'
    'Sign in with your existing SKO method and choose Receive employee invitation.\n'
    '招待コード / Invitation code\n\n$code\n\n';

/// Keeps one generated invitation while the sender cancels/reopens the OS composer.
/// Each instance is bound to the loaded actor and the exact preregistered worker.
class EmployeeInviteSmsDraft {
  EmployeeInviteSmsDraft({required this.actor, required this.employee});

  final String actor;
  final InitialRegistrationEmployee employee;
  EmployeeInviteResult? result;
  bool opening = false;

  Future<void> open({
    required bool Function() actorMatches,
    required Future<EmployeeInviteResult> Function(String workerId) create,
    required Future<void> Function(String phone, String message) compose,
  }) async {
    if (opening || !actorMatches()) return;
    if (actor.isEmpty ||
        employee.id.isEmpty ||
        employee.name.trim().isEmpty ||
        _phone(employee.phone).length < 10) {
      throw StateError('従業員の登録情報が変わりました。再読み込みしてください。');
    }
    opening = true;
    try {
      if (result == null) {
        final generated = await create(employee.id);
        if (!actorMatches()) return;
        if (_phone(generated.phone) != _phone(employee.phone) ||
            generated.name.trim() != employee.name.trim() ||
            generated.inviteId.isEmpty ||
            generated.temporaryPassword.isEmpty) {
          throw StateError('従業員の登録情報が変わりました。再読み込みしてください。');
        }
        result = generated;
      }
      if (!actorMatches()) return;
      final draft = result!;
      await compose(draft.phone, employeeInviteSms(draft));
    } finally {
      opening = false;
    }
  }

  static String _phone(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.startsWith('81') ? '0${digits.substring(2)}' : digits;
  }
}

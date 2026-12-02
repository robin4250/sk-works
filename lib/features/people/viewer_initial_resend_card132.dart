import 'package:flutter/material.dart';
import '../../international/countries/jp/japan_phone_rules.dart';
import '../referrals/app_installation_invitation.dart';
import 'employee_advice_sms77.dart';
import 'employee_download_sms132.dart';
import 'viewer_registration_repository71.dart';

String viewerInitialInvitationMessage132(
  String code,
  String invitationId, {
  required bool english,
}) {
  if (!RegExp(r'^[a-f0-9]{48}$').hasMatch(code)) {
    throw const FormatException('Invalid invitation code');
  }
  final link = skoInvitationGuideLink(invitationId);
  if (link == null) throw const FormatException('Invalid invitation ID');
  return english
      ? 'Code\n\n$code\n\nCopy the code first, then open the guide below.\n\n$link\n\nChoose your language and device, install SKO, then paste the code in the app. Enter your phone number and password to prepare registration. After final approval you can use SKO. Do not send your password in a reply.'
      : 'コード\n\n$code\n\n先にコードをコピーしてから、下の案内を開いてください。\n\n$link\n\n言語・機種を選んでSKOを入れ、アプリの初回画面にコードを貼り付けてください。電話番号・本パスワードを入力して登録準備を終えると、最後の承認後に利用できます。パスワードを返信する必要はありません。';
}

class ViewerInitialResendCard132 extends StatefulWidget {
  const ViewerInitialResendCard132({
    super.key,
    required this.row,
    required this.gateway,
    required this.english,
    this.openSmsComposer,
  });
  final ViewerRegistrationRow71 row;
  final ViewerRegistrationGateway71 gateway;
  final bool english;
  final Future<bool> Function(Uri)? openSmsComposer;
  @override
  State<ViewerInitialResendCard132> createState() =>
      _ViewerInitialResendCard132State();
}

class _ViewerInitialResendCard132State
    extends State<ViewerInitialResendCard132> {
  bool busy = false;
  String tr(String ja, String en) => widget.english ? en : ja;
  bool get initialAllowed =>
      !widget.row.registered &&
      const {
        'invited',
        'password_changed',
        'profile_pending',
        'approval_pending',
      }.contains(widget.row.invitationStatus);
  bool get supported =>
      JapanPhoneRules.isSupportedMobile(widget.row.phone) &&
      widget.row.invitationId != null;
  Future<void> revalidate() async {
    final expected = widget.row;
    final company = widget.gateway.companyId;
    if (company == null) throw StateError('Viewer scope unavailable');
    final rows = await widget.gateway.load();
    final current = rows
        .where((row) => row.workerId == expected.workerId)
        .toList();
    if (!mounted ||
        widget.gateway.companyId != company ||
        current.length != 1 ||
        current.single.name != expected.name ||
        current.single.phone != expected.phone ||
        current.single.userId != expected.userId ||
        current.single.invitationId != expected.invitationId ||
        current.single.registered != expected.registered) {
      throw StateError('Viewer scope changed');
    }
  }

  Future<void> send({required bool initial}) async {
    if (busy || !supported) return;
    final company = widget.gateway.companyId;
    if (company == null) return;
    setState(() => busy = true);
    try {
      String message;
      if (initial) {
        final gateway = widget.gateway;
        if (widget.row.registered ||
            gateway is! ViewerInvitationResendGateway132) {
          throw StateError('Initial invitation unavailable');
        }
        final issued = await (gateway as ViewerInvitationResendGateway132)
            .resendInitial132(widget.row);
        if (!mounted) return;
        message = viewerInitialInvitationMessage132(
          issued.temporaryPassword,
          issued.inviteId,
          english: widget.english,
        );
      } else {
        await revalidate();
        message = employeeDownloadSms132(
          widget.row.invitationId!,
          english: widget.english,
        );
      }
      if (!mounted || widget.gateway.companyId != company) return;
      await showRegistrationAdviceSms77(
        context,
        name: widget.row.name,
        phone: widget.row.phone,
        message: message,
        beforeCompose: revalidate,
        compose: widget.openSmsComposer,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                '登録状態を確認できません。一覧を再読み込みしてください。',
                'Registration could not be verified. Reload the list.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signed = widget.row.hasSignedIn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(
            'ログイン：${signed == true
                ? 'あり'
                : signed == false
                ? 'まだ'
                : '未確認'}',
            'Sign-in: ${signed == true
                ? 'Yes'
                : signed == false
                ? 'Not yet'
                : 'Unknown'}',
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton.icon(
              key: ValueKey('viewer-initial-resend-${widget.row.workerId}'),
              onPressed:
                  !busy &&
                      supported &&
                      initialAllowed &&
                      widget.gateway is ViewerInvitationResendGateway132
                  ? () => send(initial: true)
                  : null,
              icon: const Icon(Icons.sms_outlined),
              label: Text(tr('初回案内を再送', 'Resend initial invitation')),
            ),
            OutlinedButton.icon(
              key: ValueKey('viewer-download-sms-${widget.row.workerId}'),
              onPressed: !busy && supported ? () => send(initial: false) : null,
              icon: const Icon(Icons.download_outlined),
              label: Text(tr('DL用SMS', 'Download SMS')),
            ),
          ],
        ),
        if (widget.row.registered)
          Text(
            tr(
              '登録済みの方は、DL案内から同じアカウントでログインしてください。',
              'Registered users should download SKO and use the same account.',
            ),
          ),
      ],
    );
  }
}

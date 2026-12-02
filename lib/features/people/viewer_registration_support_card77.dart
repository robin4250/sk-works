import 'package:flutter/material.dart';
import '../../widgets/invitation_deadline107.dart';
import 'package:flutter/services.dart';

import 'employee_advice_sms77.dart';
import 'viewer_initial_resend_card132.dart';
import '../../international/countries/jp/japan_phone_rules.dart';
import 'registration_progress_gauge.dart';
import 'employee_registration_progress.dart';
import 'viewer_registration_repository71.dart';
import 'viewer_registration_support77.dart';

bool viewerAdviceSmsAllowed77(ViewerRegistrationRow71 row) =>
    !row.registered &&
    (row.progress == EmployeeRegistrationProgress.inProgress ||
        row.progress == EmployeeRegistrationProgress.awaitingApproval) &&
    row.invitationId != null &&
    {
      'invited',
      'password_changed',
      'profile_pending',
      'approval_pending',
    }.contains(row.invitationStatus) &&
    JapanPhoneRules.isSupportedMobile(row.phone);

Future<void> revalidateViewerAdvice77(
  ViewerRegistrationGateway71 gateway,
  ViewerRegistrationRow71 expected,
) async {
  final company = gateway.companyId;
  if (company == null || !viewerAdviceSmsAllowed77(expected)) {
    throw StateError('Viewer advice unavailable');
  }
  final rows = await gateway.load();
  final matches = rows
      .where((r) => r.workerId == expected.workerId)
      .toList(growable: false);
  if (gateway.companyId != company || matches.length != 1) {
    throw StateError('Viewer advice context changed');
  }
  final current = matches.single;
  if (!viewerAdviceSmsAllowed77(current) ||
      current.name != expected.name ||
      current.phone != expected.phone ||
      current.invitationId != expected.invitationId ||
      current.invitationStatus != expected.invitationStatus ||
      current.progress != expected.progress ||
      current.userId != expected.userId ||
      current.initialPasswordExpired != expected.initialPasswordExpired ||
      current.expiresAt != expected.expiresAt) {
    throw StateError(
      'Viewer registration changed; reload before composing advice',
    );
  }
}

String viewerRecipientAdvice77(
  ViewerRegistrationRow71 row, {
  required bool english,
}) {
  final support = ViewerRegistrationSupport77.from(row, english: english);
  final greeting = english
      ? 'This is guidance for your SKO viewer registration.'
      : 'SKOの閲覧者登録についてのご案内です。';
  String tr(String ja, String en) => english ? en : ja;
  final message = support.isComplete
      ? tr(
          '登録は完了しています。通常のログインからSKOを開き、ホームに表示される許可済みの閲覧カードを確認してください。表示されない場合は会社の管理者へご相談ください。初回登録をやり直す必要はありません。',
          'Registration is complete. Use normal SKO sign-in and check the permitted viewer cards shown on Home. If none are shown, ask your company administrator. Initial registration does not need to be repeated.',
        )
      : row.initialPasswordExpired == true
      ? tr(
          'お手元の招待は期限切れです。会社側で既存の招待を確認し、必要な場合に初回パスワードを再発行します。古い案内での再試行や新規アカウントの作成はせず、会社の管理者へご連絡ください。',
          'Your invitation has expired. The company should check the existing invitation and reissue its initial password if needed. Contact the administrator instead of retrying the old guide or creating another account.',
        )
      : row.progress == EmployeeRegistrationProgress.awaitingApproval
      ? tr(
          '登録申請は会社に届いており、登録関係の承認担当者が確認する段階です。再申請や別アカウントの作成は不要です。',
          'Your registration request has reached the company and is waiting for the assigned approver. You do not need to submit again or create another account.',
        )
      : {'password_changed', 'profile_pending'}.contains(row.invitationStatus)
      ? tr(
          '本人の初回登録画面から内容を確認し、登録申請を送ってください。申請送信前は会社の承認一覧にはまだ表示されません。送信できない場合は、その画面に表示された内容をサポート担当へお知らせください。',
          'Review the initial registration screen and submit the request. It is not shown in the company’s approval list before submission. If you cannot submit, tell your supporter what the screen says.',
        )
      : tr(
          'お手元の招待案内を開き、初回ログインから登録を進めてください。途中で止まる場合は、表示された画面をサポート担当と一緒に確認し、同じ招待から続けてください。',
          'Open your existing invitation guide and continue from initial sign-in. If blocked, check the displayed screen with your supporter and continue from the same invitation.',
        );
  return '$greeting\n$message';
}

class ViewerRegistrationSupportCard77 extends StatelessWidget {
  const ViewerRegistrationSupportCard77({
    super.key,
    required this.row,
    required this.english,
    required this.gateway,
    this.openSmsComposer,
  });
  final ViewerRegistrationRow71 row;
  final ViewerRegistrationGateway71 gateway;
  final bool english;

  /// Test boundary: production only opens an OS composer, never a send API.
  final Future<bool> Function(Uri)? openSmsComposer;
  String tr(String ja, String en) => english ? en : ja;
  Future<void> copyAdvice(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('アドバイスをコピーしました', 'Advice copied'))),
      );
    }
  }

  Future<void> smsAdvice(BuildContext context) async {
    if (!viewerAdviceSmsAllowed77(row)) return;
    try {
      await showRegistrationAdviceSms77(
        context,
        name: row.name,
        phone: row.phone,
        message: viewerRecipientAdvice77(row, english: english),
        beforeCompose: () => revalidateViewerAdvice77(gateway, row),
        compose: openSmsComposer,
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                '現在の登録状況を確認できません。再読み込みしてから案内してください。',
                'Current registration could not be verified. Reload before sending advice.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ViewerRegistrationSupport77.from(row, english: english);
    final labels = s.currentRegistrationOnly
        ? [tr('登録完了', 'Registered')]
        : english
        ? [
            'Invitation prepared',
            'Request submitted',
            'Company approval',
            'Registered',
          ]
        : ['招待作成', '登録申請', '管理者承認', '登録完了'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        RegistrationProgressGauge(
          english: english,
          steps: [
            for (var i = 0; i < labels.length; i++)
              RegistrationGaugeStep(
                label: labels[i],
                complete: s.completed.contains(i),
                current: s.current == i,
                unknown: s.unknown.contains(i),
              ),
          ],
        ),
        const SizedBox(height: 10),
        ViewerInitialResendCard132(
          row: row,
          gateway: gateway,
          english: english,
          openSmsComposer: openSmsComposer,
        ),
        InvitationDeadline107(
          expiresAt: row.expiresAt,
          issued: row.invitationId != null,
          consumed:
              row.registered ||
              const {
                'password_changed',
                'profile_pending',
                'approval_pending',
                'approved',
              }.contains(row.invitationStatus),
        ),
        Text(
          tr('サポートする方へ', 'For the supporter'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(
          '${tr('担当', 'Responsible')}: ${s.actor}\n${tr('次の画面', 'Next screen')}: ${s.screen}\n${tr('操作', 'Action')}: ${s.action}',
        ),
        const SizedBox(height: 6),
        Text(s.note, style: Theme.of(context).textTheme.bodySmall),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            TextButton.icon(
              key: ValueKey('viewer-advice-copy-${row.workerId}'),
              onPressed: () =>
                  copyAdvice(context, s.copyText(english: english)),
              icon: const Icon(Icons.copy_outlined),
              label: Text(tr('アドバイスをコピー', 'Copy advice')),
            ),
            if (!row.registered)
              TextButton.icon(
                key: ValueKey('viewer-advice-sms-${row.workerId}'),
                onPressed: viewerAdviceSmsAllowed77(row)
                    ? () => smsAdvice(context)
                    : null,
                icon: const Icon(Icons.sms_outlined),
                label: Text(tr('アドバイスをSMSで送る', 'Send advice by SMS')),
              ),
          ],
        ),
        if (!row.registered && !viewerAdviceSmsAllowed77(row))
          Text(
            tr(
              '状態未確認・取消済み・電話番号を確認できない場合は、管理者が現在の登録状況を確認してください。',
              'If status, cancellation or phone details are unverified, the administrator should check the current registration.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }
}

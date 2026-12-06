import 'package:flutter/material.dart';
import '../../widgets/invitation_deadline107.dart';

import '../../international/language_controller.dart';
import 'employee_invite_repository.dart';
import 'employee_registration_advice77.dart';
import '../tutorial/tutorial_progress.dart' as tutorial;
import 'registration_initial_setup.dart';
import 'registration_progress_gauge.dart';

/// The employee's details own the phone width. Distribution actions move below
/// them on phones and when accessibility text needs the available horizontal room.
class EmployeeRegistrationListCard extends StatelessWidget {
  const EmployeeRegistrationListCard({
    super.key,
    required this.employee,
    required this.onSendSms,
    required this.onOpenGuide,
    this.onSendAdvice,
    this.onSendDownload,
    this.onResendInitial,
  });
  final InitialRegistrationEmployee employee;
  final VoidCallback? onSendSms,
      onOpenGuide,
      onSendAdvice,
      onSendDownload,
      onResendInitial;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final english = SkoLanguageController.isEnglish;
    final journey = EmployeeRegistrationJourney.from(
      progress: employee.progress,
      invitation: employee.invitationStatus,
      expired: employee.initialPasswordExpired,
      basis: employee.registrationBasis,
      english: english,
      facts: employee.registrationFacts,
    );
    return Card(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final separateActions =
              constraints.maxWidth < 600 ||
              MediaQuery.textScalerOf(context).scale(14) > 18;
          final actions = Wrap(
            spacing: 4,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (employee.invitationId != null &&
                  employee.workerActive != false &&
                  employee.invitationStatus !=
                      EmployeeInvitationStatus.approved &&
                  employee.invitationStatus !=
                      EmployeeInvitationStatus.cancelled)
                OutlinedButton.icon(
                  key: ValueKey('employee-initial-resend-${employee.id}'),
                  onPressed: onResendInitial,
                  icon: const Icon(Icons.sms_outlined),
                  label: Text(
                    english ? 'Resend initial invitation' : '初回案内を再送',
                  ),
                ),
              if (employee.invitationId != null &&
                  employee.workerActive != false)
                OutlinedButton.icon(
                  key: ValueKey('employee-download-sms-${employee.id}'),
                  onPressed: onSendDownload,
                  icon: const Icon(Icons.download_outlined),
                  label: Text(english ? 'Send download SMS' : 'DL案内SMS'),
                ),
              if (!employee.invited)
                FilledButton(
                  key: ValueKey('employee-registration-sms-${employee.id}'),
                  onPressed: employee.workerActive == false ? null : onSendSms,
                  child: Text(
                    SkoLanguageController.tr('登録SMSを送る'),
                    textAlign: TextAlign.center,
                  ),
                ),
              IconButton(
                key: ValueKey('employee-registration-guide-${employee.id}'),
                tooltip: SkoLanguageController.tr('招待案内'),
                onPressed: employee.workerActive == false ? null : onOpenGuide,
                icon: const Icon(Icons.qr_code_2),
              ),
            ],
          );
          final details = ListTile(
            key: ValueKey('employee-registration-${employee.id}'),
            leading: CircleAvatar(
              child: Icon(switch (employee.progress) {
                EmployeeRegistrationProgress.registered =>
                  Icons.verified_user_outlined,
                EmployeeRegistrationProgress.awaitingApproval =>
                  Icons.pending_actions_outlined,
                EmployeeRegistrationProgress.inProgress => Icons.hourglass_top,
                EmployeeRegistrationProgress.needsReview => Icons.warning_amber,
                EmployeeRegistrationProgress.unverified => Icons.help_outline,
                EmployeeRegistrationProgress.notInvited => Icons.sms_outlined,
              }),
            ),
            title: Text(
              employee.name,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            subtitle: Text(
              '${employee.phone}\n${employee.progress.label(english)}\n${journey.label}\n'
              '${english ? 'Next: ' : '次の担当：'}${journey.nextActor}\n${journey.nextAction}'
              '${journey.note.isEmpty ? '' : '\n${journey.note}'}',
            ),
            isThreeLine: true,
            trailing: separateActions ? null : actions,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              details,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(switch (employee.hasSignedIn) {
                  true =>
                    english
                        ? 'Signed in before · Recommended: Send download SMS'
                        : 'ログイン済み · おすすめ：DL案内SMS',
                  false =>
                    employee.invitationStatus ==
                            EmployeeInvitationStatus.approved
                        ? (english
                              ? 'No sign-in recorded · Recommended: Send download SMS'
                              : '未ログイン · おすすめ：DL案内SMS')
                        : (english
                              ? 'No sign-in recorded · Recommended: Resend initial invitation'
                              : '未ログイン · おすすめ：初回案内を再送'),
                  null =>
                    english
                        ? 'Sign-in status unavailable · Check with the recipient before choosing an SMS'
                        : 'ログイン状況を確認できません · 本人に確認して送る案内を選んでください',
                }),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: InvitationDeadline107(
                  expiresAt: employee.registrationFacts?.expiresAt,
                  issued: employee.invitationId != null,
                  consumed:
                      employee.registrationFacts?.passwordChangedAt != null ||
                      employee.registrationFacts?.approvedAt != null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: EmployeeRegistrationTimeline(
                  journey: journey,
                  english: english,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          english ? 'For the person helping' : 'サポートする方へ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          employeeRegistrationAdvice77(
                            progress: employee.progress,
                            invitation: employee.invitationStatus,
                            expired: employee.initialPasswordExpired,
                            facts: employee.registrationFacts,
                            english: english,
                          ),
                        ),
                        if (employeeRegistrationSms77(
                              name: employee.name,
                              progress: employee.progress,
                              invitation: employee.invitationStatus,
                              expired: employee.initialPasswordExpired,
                              english: english,
                            ) !=
                            null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: OutlinedButton.icon(
                              key: ValueKey(
                                'employee-advice-sms-${employee.id}',
                              ),
                              onPressed: onSendAdvice,
                              icon: const Icon(Icons.sms_outlined),
                              label: Text(
                                english ? 'Send advice by SMS' : 'アドバイスをSMSで送る',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (employee.registrationFacts != null)
                RegistrationSupportDetails(
                  facts: employee.registrationFacts!,
                  english: english,
                ),
              if (separateActions)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: actions,
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Five current readiness stages. Green is verified readiness, not login history.
class EmployeeRegistrationTimeline extends StatelessWidget {
  const EmployeeRegistrationTimeline({
    super.key,
    required this.journey,
    required this.english,
  });
  final EmployeeRegistrationJourney journey;
  final bool english;
  @override
  Widget build(BuildContext context) {
    final labels = english
        ? [
            'Invitation',
            'Initial password setup',
            'Personal details',
            'Registration request',
            'Administrator approval',
            'Company membership',
            'Account ready',
            'Registration and preparation complete',
          ]
        : [
            '招待',
            '初回パスワード設定',
            '本人情報',
            '登録申請',
            '管理者承認',
            '所属反映',
            '利用可能',
            '登録・初期設定完了',
          ];
    final short = english
        ? [
            'Invite',
            'Setup',
            'Details',
            'Submit',
            'Approve',
            'Member',
            'Ready',
            'Prepared',
          ]
        : ['招待', '初回設定', '本人情報', '申請', '承認', '所属', '利用可', '初期準備'];
    return RegistrationProgressGauge(
      english: english,
      steps: [
        for (var i = 0; i < labels.length; i++)
          RegistrationGaugeStep(
            label: labels[i],
            shortLabel: short[i],
            complete: journey.completed.contains(i),
            current: journey.current == i,
            unknown: journey.current == null && !journey.completed.contains(i),
          ),
      ],
      note: english
          ? 'Current registration readiness · Sign-in records and work activity are separate.'
          : '登録・準備の現在状況です。ログインや実際の業務稼働の履歴とは別です。',
    );
  }
}

class RegistrationSupportDetails extends StatelessWidget {
  const RegistrationSupportDetails({
    super.key,
    required this.facts,
    required this.english,
  });
  final EmployeeRegistrationFacts facts;
  final bool english;
  String tr(String ja, String en) => english ? en : ja;
  String stamp(DateTime value) {
    final local = value.toUtc().add(const Duration(hours: 9));
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')} JST';
  }

  @override
  Widget build(BuildContext context) {
    final dates = <String, DateTime?>{
      tr('招待作成', 'Invitation created'): facts.invitedAt,
      tr('初回パスワード期限', 'First password expires'): facts.expiresAt,
      tr('初回設定', 'Initial setup'): facts.passwordChangedAt,
      tr('本人からの申請', 'Request submitted'): facts.submittedAt,
      tr('管理者承認', 'Administrator approved'): facts.approvedAt,
      if (facts.authActivityVisible)
        tr('最終サインイン（認証記録）', 'Last sign-in (authentication record)'):
            facts.lastSignInAt,
    };
    return ExpansionTile(
      title: Text(tr('工程・初期設定の詳細', 'Registration and preparation details')),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      children: [
        for (final entry in dates.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(entry.key),
            subtitle: Text(
              entry.value == null
                  ? tr('記録なし・未確認', 'No record · Unverified')
                  : stamp(entry.value!),
            ),
          ),
        Text(
          tr(
            'サインイン記録は、実際に業務で使ったことの証明ではありません。',
            'A sign-in record does not prove work activity.',
          ),
        ),
        const SizedBox(height: 12),
        RegistrationInitialSetupDetails(
          setup: facts.initialSetup,
          english: english,
        ),
      ],
    );
  }
}

class RegistrationInitialSetupDetails extends StatelessWidget {
  const RegistrationInitialSetupDetails({
    super.key,
    required this.setup,
    required this.english,
  });
  final RegistrationInitialSetup? setup;
  final bool english;
  @override
  Widget build(BuildContext context) {
    String tr(String ja, String en) => english ? en : ja;
    final value = setup;
    if (value == null ||
        value.applicable == null ||
        value.unknownReason.isNotEmpty) {
      return Text(
        tr('初期準備ガイドの状況は未確認です。', 'Preparation-guide status is unverified.'),
      );
    }
    if (value.isNotApplicable) {
      return Text(
        tr(
          '閲覧者は初期準備ガイドの対象外です。',
          'The preparation guide does not apply to viewers.',
        ),
      );
    }
    final workspace = value.workspace!;
    final required = workspace.progress.required;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr('準備ガイドの必須項目', 'Required preparation-guide items'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(
          tr(
            '確認済み ${required.completed}/${required.total}・不足 ${required.missing}・未確認 ${required.unknown}',
            'Saved ${required.completed}/${required.total} · Missing ${required.missing} · Unverified ${required.unknown}',
          ),
        ),
        for (final progress in workspace.progress.tasks.where(
          (e) => e.task.requirement == tutorial.TutorialRequirement.required,
        )) ...[
          const SizedBox(height: 8),
          Text(
            SkoLanguageController.tr(progress.task.title),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          for (final checkpoint
              in workspace.tasksById[progress.task.id]!.checkpoints)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  switch (checkpoint.state.name) {
                    'saved' => Icons.check_circle,
                    'notApplicable' => Icons.remove_circle_outline,
                    'missing' => Icons.radio_button_unchecked,
                    _ => Icons.help_outline,
                  },
                  size: 18,
                  color: checkpoint.state.name == 'saved'
                      ? Colors.green.shade700
                      : Colors.grey,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${SkoLanguageController.tr(checkpoint.label.isEmpty ? checkpoint.key : checkpoint.label)}${checkpoint.statusLabel == null ? '' : ' · ${SkoLanguageController.tr(checkpoint.statusLabel!)}'}',
                  ),
                ),
              ],
            ),
        ],
        const SizedBox(height: 8),
        Text(
          tr(
            '推奨・任意の項目は完了条件に含めません。',
            'Recommended and optional items are excluded from completion.',
          ),
        ),
      ],
    );
  }
}

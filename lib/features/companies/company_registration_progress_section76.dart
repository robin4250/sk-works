import '../../branding/company_logo_text113.dart';
import 'package:flutter/material.dart';
import '../../widgets/invitation_deadline107.dart';

import '../people/registration_progress_gauge.dart';
import 'company_registration_progress76.dart';

/// Inline within the unified company directory; no employee or general SKO invites.
class CompanyRegistrationProgressSection76 extends StatelessWidget {
  const CompanyRegistrationProgressSection76({
    super.key,
    required this.rows,
    required this.english,
    required this.loading,
    required this.onReload,
    this.error,
    this.onOpenRegistration,
    this.onPreparedInvitationAction,
    this.preparedActionBusy = false,
    this.truncated = false,
  });
  final List<CompanyRegistrationProgress76> rows;
  final bool english, loading, truncated;
  final bool preparedActionBusy;
  final String? error;
  final VoidCallback onReload;
  final ValueChanged<CompanyRegistrationProgress76>? onOpenRegistration;
  final void Function(CompanyRegistrationProgress76 row, String action)?
  onPreparedInvitationAction;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: CompanyLogoText113(
              english ? 'Company invitations' : '会社招待の進み具合',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton(
            onPressed: loading ? null : onReload,
            tooltip: english ? 'Reload' : '再読み込み',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      CompanyLogoText113(
        english
            ? 'Existing company invitations only. Employee and general SKO invitations have separate lists.'
            : '連携会社への招待だけを表示します。従業員招待・一般のSKO招待とは別の一覧です。',
      ),
      if (loading) const LinearProgressIndicator(),
      if (error != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: CompanyLogoText113(
            english
                ? 'Invitation progress could not be verified. Reload to check.'
                : '招待の進み具合を確認できません。再読み込みしてください。',
            key: const ValueKey('company-progress-unavailable'),
          ),
        ),
      if (!loading && error == null && rows.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: CompanyLogoText113(
            english ? 'No company invitations yet.' : '会社招待はまだありません。',
          ),
        ),
      if (error == null)
        RegistrationProgressGroups<CompanyRegistrationProgress76>(
          items: rows,
          isComplete: (r) => r.isComplete,
          english: english,
          countSuffix: english ? '' : '社',
          itemBuilder: (row) => _CompanyProgressCard76(
            row: row,
            english: english,
            onOpenRegistration: onOpenRegistration,
            onPreparedInvitationAction: onPreparedInvitationAction,
            preparedActionBusy: preparedActionBusy,
          ),
        ),
      if (truncated)
        CompanyLogoText113(
          english
              ? 'Only the first 1,000 companies are shown.'
              : '会社が多いため、先頭1,000社を表示しています。',
        ),
      const Divider(height: 28),
    ],
  );
}

class _CompanyProgressCard76 extends StatelessWidget {
  const _CompanyProgressCard76({
    required this.row,
    required this.english,
    this.onOpenRegistration,
    this.onPreparedInvitationAction,
    this.preparedActionBusy = false,
  });
  final CompanyRegistrationProgress76 row;
  final bool english;
  final bool preparedActionBusy;
  final ValueChanged<CompanyRegistrationProgress76>? onOpenRegistration;
  final void Function(CompanyRegistrationProgress76 row, String action)?
  onPreparedInvitationAction;
  String get stateLabel => switch (row.state) {
    'awaiting_owner' =>
      english ? 'Waiting for the owner to receive' : '本人の受領待ち',
    'claimed' => english ? 'Received by the owner' : '本人受領済み',
    'accepted' => english ? 'Invitation accepted' : '招待承認済み',
    'expired' => english ? 'Invitation expired' : '招待の期限切れ',
    'cancelled' => english ? 'Cancelled' : '取消済み',
    'disconnected' => english ? 'Link ended' : '連携終了',
    'needs_review' => english ? 'Check the company binding' : '会社の対応を要確認',
    'testing' || 'test_offered' =>
      english ? 'Test preparation; not owner receipt' : 'テスト準備中・本人受領は未完了',
    'reserved' || 'prepared' => english ? 'Company being prepared' : '会社を準備中',
    _ => english ? 'Waiting for the recipient' : '招待先の受領待ち',
  };
  @override
  Widget build(BuildContext context) {
    final done = [
      row.issued,
      row.received,
      row.linked,
      row.initialSetupComplete == true,
    ];
    final first = done.indexOf(false);
    final labels = english
        ? [
            'Invitation prepared',
            'Owner registration / receipt',
            'Company linked',
            'Initial setup',
          ]
        : ['案内作成', '本人登録・受領', '会社連携', '初期設定'];
    return Card(
      key: ValueKey('company-invitation-${row.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CompanyLogoText113(
              row.companyName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            CompanyLogoText113(
              '${row.path == 'prepared' ? (english ? 'Prepared company' : '準備済み会社の受領') : (english ? 'New company invitation' : '通常の会社招待')} · $stateLabel',
            ),
            if (row.path == 'prepared' &&
                row.state == 'awaiting_owner' &&
                onPreparedInvitationAction != null) ...[
              if (row.preparedCodeState != null)
                CompanyLogoText113(
                  english
                      ? 'Registration: ${row.preparedCodeState}'
                      : switch (row.preparedCodeState) {
                          'pending_approval' => '本人の登録準備済み・最後の承認待ち',
                          'pending_registration' => 'コード発行済み・本人の登録準備待ち',
                          'expired' => 'コードの期限切れ・初回案内を再送してください',
                          _ => '登録状態を確認してください',
                        },
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    key: ValueKey('prepared-resend-${row.id}'),
                    onPressed: preparedActionBusy
                        ? null
                        : () => onPreparedInvitationAction!(row, 'resend'),
                    icon: const Icon(Icons.sms_outlined),
                    label: CompanyLogoText113(
                      english ? 'Resend initial invitation' : '初回案内を再送',
                    ),
                  ),
                  for (final action in const {
                    'display': ('コード表示', 'Show code'),
                    'copy': ('コードコピー', 'Copy code'),
                    'sms': ('SMS送信', 'Send SMS'),
                    'share': ('SMS招待文を共有', 'Share SMS invitation'),
                  }.entries)
                    OutlinedButton(
                      key: ValueKey('prepared-${action.key}-${row.id}'),
                      onPressed:
                          !preparedActionBusy && row.preparedCodeAvailable
                          ? () => onPreparedInvitationAction!(row, action.key)
                          : null,
                      child: CompanyLogoText113(
                        english ? action.value.$2 : action.value.$1,
                      ),
                    ),
                ],
              ),
              if (!row.preparedCodeAvailable)
                CompanyLogoText113(
                  english
                      ? 'Resend creates a new code; display and copy keep the current code.'
                      : '初回案内の再送で新しいコードを発行します。表示・コピーでは変更しません。',
                ),
            ] else if (row.path == 'prepared' &&
                row.state == 'awaiting_owner' &&
                onOpenRegistration != null)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: ValueKey(
                    'prepared-registration-entry-${row.tradeCompanyId}',
                  ),
                  onPressed: () => onOpenRegistration!(row),
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: CompanyLogoText113(
                    english ? 'Owner registration invitation' : '本人登録の案内',
                  ),
                ),
              ),
            InvitationDeadline107(
              expiresAt: row.expiresAt,
              consumed: row.received || row.deadlineState == 'used',
              issued: row.deadlineState != 'unissued',
            ),
            const SizedBox(height: 12),
            RegistrationProgressGauge(
              english: english,
              steps: [
                for (var i = 0; i < 4; i++)
                  RegistrationGaugeStep(
                    label: labels[i],
                    complete: done[i],
                    current: i == first && !row.needsReview,
                    unknown:
                        row.needsReview ||
                        (i == 3 && row.initialSetupComplete == null),
                  ),
              ],
              note: row.isComplete
                  ? (english
                        ? 'All green · Company registration and initial setup complete'
                        : 'All Green・会社の登録・初期設定が完了')
                  : row.state == 'awaiting_owner'
                  ? (english
                        ? 'Preparation by the sender does not mean the owner has received it.'
                        : '招待元での準備だけでは、本人が受領したことにはなりません。')
                  : row.initialSetupComplete == null && row.received
                  ? (english
                        ? 'Initial setup has not been verified.'
                        : '初期設定の完了はまだ確認できません。')
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

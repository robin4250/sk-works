import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import '../../international/language_switcher.dart';

/// This screen contains no company records. Pending accounts remain outside
/// every company scope until the server grants the final approval.
class InvitationApprovalWaiting131 extends StatelessWidget {
  const InvitationApprovalWaiting131({
    super.key,
    required this.onRefresh,
    required this.onSignOut,
    this.reviewState,
  });
  final String? reviewState;
  final VoidCallback onRefresh;
  final Future<void> Function() onSignOut;
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('登録承認待ち', 'Awaiting registration approval')),
        bottom: skoLanguageAppBarBottom(context),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.hourglass_top_outlined, size: 56),
                  const SizedBox(height: 20),
                  Text(
                    t(
                      reviewState == 'expired'
                          ? '招待の期限が切れました'
                          : reviewState == 'rejected'
                          ? '招待元へ確認してください'
                          : '登録準備ができました',
                      reviewState == 'expired'
                          ? 'Invitation expired'
                          : reviewState == 'rejected'
                          ? 'Contact your inviter'
                          : 'Your registration is ready',
                    ),
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t(
                      reviewState == 'expired'
                          ? '招待元にコードの再発行を依頼してください。登録済みの情報は保持されています。'
                          : reviewState == 'rejected'
                          ? '登録承認について招待元へお問い合わせください。登録済みの情報は保持されています。'
                          : '招待元の最終承認をお待ちください。承認後は、設定した電話番号とパスワードで利用できます。',
                      reviewState == 'expired'
                          ? 'Ask your inviter for a new code. Your existing information is preserved.'
                          : reviewState == 'rejected'
                          ? 'Contact your inviter about registration approval. Your existing information is preserved.'
                          : 'Please wait for final approval from your inviter. After approval, use your phone number and password to sign in.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    key: const ValueKey('invitation-approval-refresh131'),
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh),
                    label: Text(t('承認状況を確認', 'Check approval status')),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: onSignOut,
                    child: Text(t('ログアウト', 'Sign out')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

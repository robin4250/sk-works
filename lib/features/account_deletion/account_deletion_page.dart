import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../international/language_controller.dart';
import 'account_deletion_repository.dart';
import 'account_deletion_status.dart';

class AccountDeletionPage extends StatefulWidget {
  const AccountDeletionPage({super.key, this.loadStatus, this.openRequest});
  final Future<AccountDeletionStatus> Function()? loadStatus;
  final Future<bool> Function()? openRequest;
  @override
  State<AccountDeletionPage> createState() => _AccountDeletionPageState();
}

class _AccountDeletionPageState extends State<AccountDeletionPage> {
  AccountDeletionStatus? _status;
  bool _loading = true;
  bool _failed = false;

  Future<void> _openRequest() async {
    try {
      final opened =
          await (widget.openRequest?.call() ??
              launchUrl(
                Uri.parse('https://skojapan.com/account-deletion/'),
                mode: LaunchMode.externalApplication,
              ));
      if (opened || !mounted) return;
    } catch (_) {
      if (!mounted) return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          SkoLanguageController.isEnglish
              ? 'Could not open the request page. Visit https://skojapan.com/account-deletion/ in your browser.'
              : '受付ページを開けませんでした。ブラウザーで https://skojapan.com/account-deletion/ を開いてください。',
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
      _status = null;
    });
    try {
      final loader =
          widget.loadStatus ?? AccountDeletionRepository.maybeCreate()?.load;
      if (loader == null) {
        throw StateError('status_unavailable');
      }
      final status = await loader();
      if (mounted) {
        setState(() {
          _status = status;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  String _label(AccountDeletionState state) => switch (state) {
    AccountDeletionState.noRequest => '削除申請はありません',
    AccountDeletionState.requested => '削除申請受付済み（削除未完了）',
    AccountDeletionState.processing => '削除処理中（削除未完了）',
    AccountDeletionState.failed => '削除処理の確認が必要です',
    AccountDeletionState.completed => '削除処理完了',
    AccountDeletionState.unknown => '削除申請の状態を確認できません',
  };

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: SkoLanguageController.pack,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: Text(SkoLanguageController.tr('アカウント削除'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            SkoLanguageController.isEnglish
                ? 'Request deletion of your SKO account and associated personal data from the support page.'
                : '受付ページから、SKOアカウントと関連する個人データの削除を依頼できます。',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('account-deletion-request-link'),
            onPressed: _openRequest,
            icon: const Icon(Icons.open_in_new),
            label: Text(
              SkoLanguageController.isEnglish
                  ? 'Request account and data deletion'
                  : 'アカウント・関連データの削除を依頼',
            ),
          ),
          const SizedBox(height: 12),
          Text(
            SkoLanguageController.isEnglish
                ? 'Support verifies your identity, explains any company records that must be retained, and contacts you about processing. Opening the page does not delete your account.'
                : '窓口で本人確認を行い、削除の対象と会社が保持する必要のある記録を確認して、処理についてご連絡します。ページを開くだけでは削除されません。',
          ),
          const SizedBox(height: 24),
          Text(
            SkoLanguageController.isEnglish
                ? 'Previous requests through the app'
                : '以前のアプリ内申請の状況',
          ),
          const SizedBox(height: 12),
          Text(
            SkoLanguageController.isEnglish
                ? 'Automatic intake is paused. Support requests are handled separately and are not reflected in this status.'
                : '自動受付は停止しています。上の受付ページからのご依頼は、以下の状況とは別に窓口で対応します。',
          ),
          const SizedBox(height: 24),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_failed)
            Text(SkoLanguageController.tr('削除申請の状態を確認できません'))
          else if (_status != null)
            Text(SkoLanguageController.tr(_label(_status!.state))),
          if (_status?.dueAt != null) ...[
            const SizedBox(height: 8),
            Text(SkoLanguageController.tr('処理予定日は完了を保証するものではありません。')),
          ],
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: _loading ? null : _load,
            child: Text(SkoLanguageController.tr('再読み込み')),
          ),
        ],
      ),
    ),
  );
}

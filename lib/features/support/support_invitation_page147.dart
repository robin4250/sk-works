import '../../international/language_switcher.dart';
import 'support_text147.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/supabase_backend.dart';
import '../auth/secure_onboarding_pages.dart';
import '../auth/secondary_protected_page.dart';
import '../companies/company_invitation_tab.dart';
import '../auth/invitation_installation_destination.dart';
import '../shared/trade_document_form_session.dart';
import 'support_sub_id_page142.dart';

class SupportInvitationGuide147 extends StatefulWidget {
  const SupportInvitationGuide147({
    super.key,
    required this.token,
    required this.onContinue,
  });
  final String token;
  final void Function(SecureAuthEntry entry) onContinue;
  @override
  State<SupportInvitationGuide147> createState() =>
      _SupportInvitationGuide147State();
}

class _SupportInvitationGuide147State extends State<SupportInvitationGuide147> {
  Map? _data;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final value = await SupabaseBackend.client
          .rpc('support_invite_context147', params: {'p_token': widget.token})
          .timeout(const Duration(seconds: 8));
      if (value is Map &&
          value['protocol'] == 'sko-support-guide-v1' &&
          value['company_name'] is String &&
          value['issued_name'] is String &&
          const [
            'company_read_only',
            'company_full_support',
            'company_selected',
          ].contains(value['requested_access_profile']) &&
          const [
            'available',
            'claimed',
            'expired',
            'paused',
          ].contains(value['status']) &&
          DateTime.tryParse(value['expires_at']?.toString() ?? '') != null) {
        if (mounted) setState(() => _data = value);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final usable =
        data != null && const ['available', 'claimed'].contains(data['status']);
    return Scaffold(
      appBar: AppBar(
        title: Text(supportText147('サポート招待')),
        actions: const [SkoLanguageSwitcher()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (_loading)
            const LinearProgressIndicator()
          else if (data == null)
            Text(supportText147('招待を確認できません。会社から届いたリンクを開き直してください。'))
          else ...[
            Text(
              supportChoice147(
                '${data['company_name']}からの招待',
                'Invitation from ${data['company_name']}',
              ),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(
              '${supportChoice147('サブID', 'Sub ID')}: ${data['issued_name']}',
            ),
            Text(
              data['requested_access_profile'] == 'company_full_support'
                  ? supportText147('会社業務のフルアクセス')
                  : data['requested_access_profile'] == 'company_selected'
                  ? supportText147('会社が選択したカードごとの閲覧・編集')
                  : supportText147('会社が選択したカードの閲覧'),
            ),
            const SizedBox(height: 20),
            Text(
              supportChoice147(
                '最初に、ご自身のSKO本IDを登録またはログインします。新規登録ではご自身の会社情報を登録してください。\n次に、この会社のサブIDを本IDへ紐付け、サブID専用のパスワードを設定します。会社の最終承認後に利用できます。',
                'Register or sign in with your own SKO main ID. New users should enter their own company information. Then link this company’s sub ID and set its separate password. Company approval is required before access.',
              ),
            ),
            if (!usable)
              Text(supportText147('招待の期限切れ、または会社側で停止されています。会社へお問い合わせください。')),
            FilledButton(
              onPressed: usable
                  ? () => widget.onContinue(
                      SecureAuthEntry.administratorRegistration,
                    )
                  : null,
              child: Text(supportText147('SKOを初めて登録する')),
            ),
            OutlinedButton(
              onPressed: usable
                  ? () => widget.onContinue(SecureAuthEntry.signIn)
                  : null,
              child: Text(supportText147('登録済みのSKOでログイン')),
            ),
            const SizedBox(height: 12),
            Text(
              supportText147(
                'アプリを入れる場合は、テスト配布の利用資格を確認してください。インストール後は元のSMSリンクを開き直します。',
              ),
            ),
            for (final destination in [
              InvitationInstallationDestination.apple,
              InvitationInstallationDestination.android,
            ])
              OutlinedButton(
                onPressed: () => launchUrl(
                  destination == InvitationInstallationDestination.android
                      ? Uri.parse('https://skojapan.com/install/invite/')
                      : destination.url,
                  mode: LaunchMode.externalApplication,
                ),
                child: Text(
                  supportChoice147(
                    destination == InvitationInstallationDestination.android
                        ? 'Androidの参加・ダウンロード案内'
                        : destination.label,
                    destination == InvitationInstallationDestination.apple
                        ? 'Install with TestFlight'
                        : 'Android enrollment and installation guide',
                  ),
                ),
              ),
            if (usable)
              OutlinedButton(
                onPressed: () => launchUrl(
                  Uri(
                    scheme: 'com.skworks.sko',
                    host: 'login-callback',
                    path: '/support-invite',
                    queryParameters: {'token': widget.token},
                  ),
                  mode: LaunchMode.externalApplication,
                ),
                child: Text(supportText147('インストール済みのSKOで開く')),
              ),
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse('https://app.skojapan.com/sko-support-guide147.pdf'),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(supportText147('案内PDFを開く')),
            ),
          ],
        ],
      ),
    );
  }
}

class SupportInvitationClaim147 extends StatefulWidget {
  const SupportInvitationClaim147({
    super.key,
    required this.token,
    required this.onSignOut,
    required this.onOpenMain,
  });
  final String token;
  final VoidCallback onSignOut, onOpenMain;
  @override
  State<SupportInvitationClaim147> createState() =>
      _SupportInvitationClaim147State();
}

class _SupportInvitationClaim147State extends State<SupportInvitationClaim147> {
  bool _busy = false, _linked = false, _failed = false;
  Future<void> _claim() async {
    if (_busy) return;
    setState(() => _busy = true);
    final client = SupabaseBackend.client;
    final actor = client.auth.currentUser?.id;
    final lease = TradeDocumentFormSession(client);
    try {
      await lease.ready();
      final value = await lease.rpc('claim_support_invite147', {
        'p_token': widget.token,
      });
      await lease.ready();
      if (value is! Map ||
          value['protocol'] != 'sko-support-claim-v1' ||
          value['actor_id'] != actor ||
          value['access_effective'] != false) {
        throw StateError('Unverified claim');
      }
      writeCompanyInvitationTab('');
      if (mounted) setState(() => _linked = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      lease.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_linked) {
      return SecondaryProtectedPage(
        title: supportText147('サブID管理'),
        child: SupportSubIdPage142(onOpenMain: widget.onOpenMain),
      );
    }
    final user = SupabaseBackend.client.auth.currentUser;
    return Scaffold(
      appBar: AppBar(title: Text(supportText147('サポートIDの受け取り'))),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            '${supportChoice147('ログイン中の本ID', 'Signed-in main ID')}: ${user?.phone?.isNotEmpty == true ? user!.phone : user?.email ?? ''}',
          ),
          Text(
            supportChoice147(
              'この本IDに招待されたサブIDを紐付けます。会社の承認担当者には、登録名と連絡先が表示されます。\n受け取った後も、専用パスワードの設定と会社の承認が済むまで業務データは開けません。',
              'Link the invited sub ID to this main ID. Your registered name and contact details will be shown to the company for approval. Business data remains unavailable until password setup and company approval.',
            ),
          ),
          if (_failed)
            Text(
              supportText147('受け取れませんでした。招待の期限、会社の利用状態、ログイン中の本IDを確認してください。'),
            ),
          FilledButton(
            onPressed: _busy ? null : _claim,
            child: Text(supportText147('この本IDでサブIDを受け取る')),
          ),
          TextButton(
            onPressed: _busy ? null : widget.onSignOut,
            child: Text(supportText147('別の本IDでログインする')),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../settings/registration_approval_actions123.dart';
import 'app_installation_invitation.dart';
import '../settings/company_review_access_page.dart';
import 'dart:async';
import 'invitation_code107.dart';
import '../../widgets/invitation_deadline107.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/language_controller.dart';
import '../auth/secondary_reset_session_guard.dart';
import '../people/registration_initial_setup.dart';
import '../people/employee_registration_progress.dart';
import '../people/registration_progress_gauge.dart';
import '../people/employee_download_sms132.dart';

class AppInvitationSupportItem76 {
  AppInvitationSupportItem76.fromJson(Object? raw) {
    if (raw is! Map ||
        !registrationUuid(raw['id']) ||
        raw['name'] is! String ||
        raw['created_at'] is! String ||
        DateTime.tryParse(raw['created_at']) == null ||
        raw['registration_confirmed'] is! bool ||
        (raw['account_active'] != null && raw['account_active'] is! bool)) {
      throw const FormatException('Invitation progress is invalid.');
    }
    if ((raw['approval_request_id'] != null &&
            !registrationUuid(raw['approval_request_id'])) ||
        (raw['approval_state'] != null &&
            !const {
              'pending_registration',
              'pending_approval',
              'approved',
              'unlinked',
              'pending',
              'rejected',
              'registered',
              'expired',
              'not_stored',
              'available',
            }.contains(raw['approval_state']))) {
      throw const FormatException('Invitation approval routing is invalid.');
    }
    finalInvitationId = registrationUuid(raw['final_invitation_id'])
        ? raw['final_invitation_id'] as String
        : null;
    id = raw['id'] as String;
    approvalRequestId = registrationUuid(raw['approval_request_id'])
        ? raw['approval_request_id'] as String
        : null;
    approvalState = raw['approval_state'] is String
        ? raw['approval_state'] as String
        : 'unlinked';
    expiresAt = DateTime.parse(
      raw['created_at'] as String,
    ).toUtc().add(const Duration(days: 14));
    name = raw['name'] as String;
    registrationConfirmed = raw['registration_confirmed'] as bool;
    accountActive = raw['account_active'] as bool?;
    initialSetup = RegistrationInitialSetup.fromJson(raw['initial_setup']);
    if (!registrationConfirmed && accountActive != null) {
      throw const FormatException('Invitation registration is inconsistent.');
    }
  }
  late final String id, name;
  late final String? approvalRequestId;
  late final String? finalInvitationId;
  late final String approvalState;
  late final DateTime expiresAt;
  late final bool registrationConfirmed;
  late final bool? accountActive;
  late final RegistrationInitialSetup initialSetup;
  bool get isComplete =>
      registrationConfirmed && accountActive == true && initialSetup.isComplete;

  String nextAction(bool en) {
    if (!registrationConfirmed) {
      return en
          ? 'Awaiting a verified link to the recipient’s registration. Opening an SMS does not confirm delivery or registration.'
          : '本人の登録との紐付けを確認待ちです。SMS作成画面を開いただけでは、送信・配達・登録の完了とはなりません。';
    }
    if (accountActive != true) {
      return en
          ? 'Check whether the recipient can use SKO.'
          : '本人のSKO利用状態を確認してください。';
    }
    if (isComplete) {
      return en
          ? 'All green · Required initial preparation is complete.'
          : 'All Green・登録・初期設定完了';
    }
    if (initialSetup.workspace == null ||
        initialSetup.unknownReason.isNotEmpty) {
      return en
          ? 'Ready to use SKO. Initial preparation has not yet been verified.'
          : '利用可能。初期設定の完了状況はまだ確認できません。';
    }
    return en
        ? 'Recipient: complete the required items in the existing preparation guide.'
        : '本人：準備ガイドの必須項目を確認してください。';
  }

  List<RegistrationGaugeStep> steps(bool en) => [
    RegistrationGaugeStep(
      label: en ? 'Invitation prepared' : '招待案内',
      complete: true,
    ),
    RegistrationGaugeStep(
      label: en ? 'Recipient registration' : '本人登録',
      complete: registrationConfirmed,
      current: !registrationConfirmed,
      unknown: !registrationConfirmed,
    ),
    RegistrationGaugeStep(
      label: en ? 'Ready to use SKO' : '利用可能',
      complete: registrationConfirmed && accountActive == true,
      current: registrationConfirmed && accountActive != true,
      unknown: accountActive == null,
    ),
    RegistrationGaugeStep(
      label: en ? 'Initial preparation complete' : '登録・初期設定完了',
      complete: isComplete,
      current: registrationConfirmed && accountActive == true && !isComplete,
      unknown: initialSetup.workspace == null && !initialSetup.isNotApplicable,
    ),
  ];
}

/// Only the app invitation origin. No employee/company invitation fallback.
class AppInvitationSupportSection76 extends StatefulWidget {
  const AppInvitationSupportSection76({
    super.key,
    required this.client,
    required this.refreshGeneration,
    this.canManageApproval = false,
  });
  final SupabaseClient client;
  final int refreshGeneration;
  final bool canManageApproval;
  @override
  State<AppInvitationSupportSection76> createState() =>
      _AppInvitationSupportSection76State();
}

class _AppInvitationSupportSection76State
    extends State<AppInvitationSupportSection76>
    with WidgetsBindingObserver {
  SecondaryResetSessionGuard? _guard;
  List<AppInvitationSupportItem76> _items = const [];
  bool _loading = true, _retired = false;
  String? _error;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _guard = SecondaryResetSessionGuard(
      currentSession: () => widget.client.auth.currentSession,
      changes: widget.client.auth.onAuthStateChange,
      onInvalidated: _retire,
    );
    _load();
  }

  void _retire() {
    if (!mounted) {
      return;
    }
    setState(() {
      _retired = true;
      _items = const [];
      _loading = false;
      _generation++;
    });
  }

  Future<void> _load() async {
    final session = widget.client.auth.currentSession;
    if (_retired || _guard?.isCurrent != true || session == null) {
      _retire();
      return;
    }
    final generation = ++_generation;
    setState(() {
      _items = const [];
      _error = null;
      _loading = true;
    });
    try {
      final raw = await widget.client
          .rpc('app_invitation_support76')
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
      await _guard!.checkAfterQueuedEvents();
      if (!mounted ||
          _retired ||
          _guard?.isCurrent != true ||
          generation != _generation) {
        return;
      }
      if (raw is! Map ||
          raw['contract_version'] != 1 ||
          raw['source'] != 'app' ||
          raw['actor_id'] != session.user.id ||
          raw['items'] is! List ||
          raw['observed_at'] is! String ||
          DateTime.tryParse(raw['observed_at']) == null) {
        throw const FormatException('Invitation support scope is invalid.');
      }
      final items = [
        for (final row in raw['items'] as List)
          AppInvitationSupportItem76.fromJson(row),
      ];
      if (items.map((e) => e.id).toSet().length != items.length) {
        throw const FormatException('Duplicate invitation.');
      }
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _items = const [];
        _loading = false;
        _error = 'unavailable';
      });
    }
  }

  Future<void> _openApproval131(
    AppInvitationSupportItem76 item,
    String action,
  ) async {
    if (_retired || _guard?.isCurrent != true) return;
    if (item.finalInvitationId != null) {
      try {
        final raw = await widget.client.rpc(
          'invitation_sender_code131',
          params: {'p_invitation_id': item.finalInvitationId},
        );
        if (!mounted ||
            _retired ||
            _guard?.isCurrent != true ||
            raw is! Map ||
            raw['code'] is! String ||
            !RegExp(r'^[a-f0-9]{48}$').hasMatch(raw['code'])) {
          return;
        }
        final code = raw['code'] as String;
        final expiry = DateTime.tryParse(raw['expires_at']?.toString() ?? '');
        bool current() =>
            mounted &&
            !_retired &&
            _guard?.isCurrent == true &&
            expiry != null &&
            DateTime.now().isBefore(expiry);
        final message = skoInitialCodeMessage131(
          code,
          skoInvitationGuideLink(item.id)!.toString(),
        );
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(
              SkoLanguageController.isEnglish ? 'Invitation code' : '招待コード',
            ),
            content: SingleChildScrollView(
              child: RegistrationApprovalActions123(
                code: code,
                canUse: current,
                initialAction: action,
                copyCode: () => Clipboard.setData(ClipboardData(text: code)),
                composeSms: () async {
                  if (!await launchUrl(
                    Uri(
                      scheme: 'sms',
                      path: raw['phone'] as String,
                      query: 'body=${Uri.encodeComponent(message)}',
                    ),
                  )) {
                    throw StateError('SMS unavailable');
                  }
                },
                shareMessage: () async {
                  final box = dialogContext.findRenderObject() as RenderBox?;
                  await SharePlus.instance.share(
                    ShareParams(
                      text: message,
                      sharePositionOrigin: box == null
                          ? null
                          : box.localToGlobal(Offset.zero) & box.size,
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(SkoLanguageController.isEnglish ? 'Close' : '閉じる'),
              ),
            ],
          ),
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                SkoLanguageController.isEnglish
                    ? 'The code is unavailable. Check its state and expiry.'
                    : 'コードを使用できません。登録状態・期限を確認してください。',
              ),
            ),
          );
        }
      }
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CompanyReviewAccessPage(
          client: widget.client,
          requestId: item.approvalRequestId,
          invitationId: item.approvalRequestId == null ? item.id : null,
          approvalAction: action,
        ),
      ),
    );
    if (mounted && !_retired && _guard?.isCurrent == true) await _load();
  }

  Future<void> _shareDownload132(AppInvitationSupportItem76 item) async {
    if (_retired || _guard?.isCurrent != true) return;
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: employeeDownloadSms132(
            item.id,
            english: SkoLanguageController.isEnglish,
          ),
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted && !_retired && _guard?.isCurrent == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.isEnglish
                  ? 'Unable to open sharing. You can copy the invitation link.'
                  : '共有を開けませんでした。招待リンクをコピーして送れます。',
            ),
          ),
        );
      }
    }
  }

  @override
  void didUpdateWidget(covariant AppInvitationSupportSection76 old) {
    super.didUpdateWidget(old);
    if (old.client != widget.client) {
      _retire();
      return;
    }
    if (old.refreshGeneration != widget.refreshGeneration) _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    } else if (mounted) {
      setState(() {
        _items = const [];
        _generation++;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_guard?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final en = SkoLanguageController.isEnglish;
    if (_retired) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          en ? 'Invitation support' : '招待サポート',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  en ? 'Progress could not be verified.' : '招待の進捗を確認できません。',
                ),
              ),
              TextButton(
                onPressed: _load,
                child: Text(en ? 'Reload' : '再読み込み'),
              ),
            ],
          ),
        if (!_loading && _error == null && _items.isEmpty)
          Text(en ? 'No SKO app invitations yet.' : 'SKOアプリ招待の履歴はありません。'),
        RegistrationProgressGroups<AppInvitationSupportItem76>(
          items: _items,
          isComplete: (item) => item.isComplete,
          english: en,
          itemBuilder: (item) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  if ((widget.canManageApproval ||
                          item.finalInvitationId != null) &&
                      !item.registrationConfirmed) ...[
                    Text(
                      en
                          ? 'Registration code: ${item.approvalState}'
                          : '登録コード：${switch (item.approvalState) {
                              'pending' => '承認待ち',
                              'pending_registration' => 'コード発行済み・本人の登録準備待ち',
                              'pending_approval' => '本人の登録準備済み・最後の承認待ち',
                              'approved' => '最終承認済み',
                              'available' => '発行済み',
                              'expired' => '期限切れ',
                              'not_stored' => '再発行が必要',
                              _ => '申請の確認・関連付けが必要',
                            }}',
                    ),
                    if (item.finalInvitationId != null &&
                        item.approvalState != 'pending_registration')
                      const SizedBox.shrink()
                    else if (item.finalInvitationId == null &&
                        (item.approvalRequestId == null ||
                            item.approvalState != 'available'))
                      OutlinedButton(
                        onPressed: () => _openApproval131(item, 'display'),
                        child: Text(
                          en
                              ? 'Check the registration request'
                              : '本人確認して登録申請を確認',
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final action in const {
                            'display': ('コード表示', 'Show code'),
                            'copy': ('コードコピー', 'Copy code'),
                            'sms': ('SMS送信', 'Send SMS'),
                            'share': ('SMS招待文を共有', 'Share SMS invitation'),
                          }.entries)
                            OutlinedButton(
                              onPressed: () =>
                                  _openApproval131(item, action.key),
                              child: Text(
                                en ? action.value.$2 : action.value.$1,
                              ),
                            ),
                        ],
                      ),
                  ],
                  InvitationCode107(
                    code: item.id,
                    english: en,
                    isCurrent: () => !_retired && _guard?.isCurrent == true,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      key: ValueKey('app-download-share132-${item.id}'),
                      onPressed: () => _shareDownload132(item),
                      icon: const Icon(Icons.share_outlined),
                      label: Text(en ? 'Share download guide' : 'DL案内を共有'),
                    ),
                  ),
                  InvitationDeadline107(
                    expiresAt: item.expiresAt,
                    consumed: item.registrationConfirmed,
                  ),
                  RegistrationProgressGauge(
                    steps: item.steps(en),
                    english: en,
                    note: item.nextAction(en),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

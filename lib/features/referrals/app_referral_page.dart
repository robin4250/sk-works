import '../settings/company_registration_page.dart';
import '../../widgets/task_page.dart';
import 'app_invitation_support76.dart';
import 'app_referral_receipt_section76.dart';
import '../../international/language_controller.dart';
import 'app_referral_actor_scope.dart';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_referral_repository.dart';
import 'app_referral_composer.dart';
import 'app_installation_invitation.dart';

class AppReferralPage extends StatefulWidget {
  const AppReferralPage({
    super.key,
    required this.repository,
    this.master = false,
    this.friendInvite = false,
    this.initialName = '',
    this.initialPhone = '',
    this.invitationKind = 'app',
    this.guideKind = '',
    this.onInviteCompany,
    this.onApprovalCode,
  });
  final AppReferralRepository repository;
  final bool master;
  final bool friendInvite;
  final String initialName;
  final String initialPhone;
  final String invitationKind;
  final String guideKind;
  final VoidCallback? onInviteCompany;
  final void Function(String action)? onApprovalCode;
  @override
  State<AppReferralPage> createState() => _AppReferralPageState();
}

class _AppReferralPageState extends State<AppReferralPage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _url = TextEditingController();
  final _testflight = TextEditingController();
  final _web = TextEditingController();
  final _guide = TextEditingController();
  String _channel = 'testflight';
  bool _channelInitialized = false;
  bool get _usesDistribution => _snapshot?['distribution_channels'] is List;
  Map<String, dynamic>? _snapshot;
  String? _error;
  bool _busy = false;
  late final AppReferralComposer _composer;
  late final AppReferralActorScope _actorScope;
  int _loadGeneration = 0;
  @override
  void initState() {
    super.initState();
    _actorScope = AppReferralActorScope(
      widget.repository,
      onInvalidated: () {
        if (!mounted) return;
        _loadGeneration++;
        _name.clear();
        _phone.clear();
        _url.clear();
        _testflight.clear();
        _web.clear();
        _guide.clear();
        setState(() {
          _snapshot = null;
          _busy = false;
          _error = 'ログイン情報が変わりました。画面を開き直してください。';
        });
      },
    );
    _composer = AppReferralComposer(
      actorId: () => _actorScope.check() ? _actorScope.actor : null,
      prepare: (name, phone, friendInvite) => _usesDistribution
          ? widget.repository.prepareDistribution(
              name,
              phone,
              _channel,
              friendInvite ? 'friend' : widget.invitationKind,
            )
          : widget.repository.prepare(name, phone, friendInvite: friendInvite),
      openComposer: (uri) => launchUrl(uri),
      recordOpened: widget.repository.recordComposerOpened,
    );
    _name.text = widget.initialName;
    _phone.text = widget.initialPhone;
    _load();
  }

  @override
  void dispose() {
    _actorScope.dispose();
    _name.dispose();
    _phone.dispose();
    _url.dispose();
    _testflight.dispose();
    _web.dispose();
    _guide.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AppReferralPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.master != widget.master ||
        oldWidget.friendInvite != widget.friendInvite ||
        oldWidget.invitationKind != widget.invitationKind) {
      _actorScope.invalidate();
    }
  }

  Future<void> _load() async {
    if (!_actorScope.check()) {
      if (mounted) {
        setState(() {
          _snapshot = null;
          _error = 'ログイン情報が変わりました。画面を開き直してください。';
        });
      }
      return;
    }
    final generation = ++_loadGeneration;
    try {
      final data = await widget.repository.load(master: widget.master);
      if (!mounted || !_actorScope.check() || generation != _loadGeneration) {
        return;
      }
      setState(() {
        _snapshot = data;
        final links = data['distribution_links'];
        if (links is Map) {
          _testflight.text = links['testflight']?.toString() ?? '';
          _web.text = links['web']?.toString() ?? '';
          _guide.text = links['public']?.toString() ?? '';
        }
        if (!_channelInitialized && data['distribution_channels'] is List) {
          _channel = 'testflight';
          final channels = data['distribution_channels'] as List;
          if (!channels.any(
            (c) => c is Map && c['key'] == _channel && c['ready'] == true,
          )) {
            final ready = channels.whereType<Map>().where(
              (c) => c['ready'] == true,
            );
            if (ready.isNotEmpty) {
              _channel = ready.first['key'].toString();
            }
          }
          _channelInitialized = true;
        }
        _url.text = data['distribution_url']?.toString() ?? '';
        _error = null;
      });
    } catch (_) {
      if (mounted && _actorScope.check() && generation == _loadGeneration) {
        setState(() => _error = '招待機能を読み込めません。サーバー設定・利用権限を確認してください。');
      }
    }
  }

  Future<void> _send() async {
    if (!_actorScope.check() ||
        _busy ||
        (widget.friendInvite && !_usesDistribution)) {
      return;
    }
    setState(() => _busy = true);
    try {
      final outcome = await _composer.send(
        name: _name.text,
        phone: _phone.text,
        friendInvite: widget.friendInvite,
        distributionKey: _usesDistribution
            ? '$_channel:${widget.invitationKind}'
            : '',
        guideUrl: switch (widget.friendInvite ? 'friend' : widget.guideKind) {
          'friend' => '$skoInvitationGuideUrl#general',
          'client' || 'partner' => '$skoInvitationGuideUrl#company',
          'employee' => '$skoInvitationGuideUrl#employee',
          _ => skoInvitationGuideUrl,
        },
      );
      if (!mounted || !_actorScope.check()) {
        return;
      }
      final message = switch (outcome) {
        AppReferralComposeOutcome.launchFailed =>
          'SMS作成画面を開けませんでした。同じ入力で再試行すると準備済みの招待を使います。',
        AppReferralComposeOutcome.recordFailed =>
          'SMS作成画面は開きましたが履歴を更新できませんでした。「履歴を更新」で記録だけ再試行できます。送信・配達は未確認です。',
        AppReferralComposeOutcome.prepareFailed =>
          '招待を準備できません。名前・電話番号・配布URL・利用権限を確認してください。',
        AppReferralComposeOutcome.actorChanged => 'ログイン情報が変わりました。画面を開き直してください。',
        _ => null,
      };
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(SkoLanguageController.tr(message))),
        );
      }
    } finally {
      // Preparation may have saved a history row even if the local composer failed.
      if (mounted && _actorScope.check()) {
        await _load();
      }
      if (mounted && _actorScope.check()) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _saveLinks() async {
    if (!_actorScope.check() || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.repository.saveDistributionLinks(
        _testflight.text,
        _web.text,
        _guide.text,
      );
      await _load();
    } catch (_) {
      if (mounted && _actorScope.check()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("配布先URLを保存できませんでした。URL・利用権限を確認してください。"),
            ),
          ),
        );
      }
    } finally {
      if (mounted && _actorScope.check()) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_actorScope.check() || _busy || _snapshot == null) return;
    setState(() => _busy = true);
    try {
      final enabled = _snapshot!['enabled'] == true;
      final publicEnabled = _snapshot!['public_enabled'] == true;
      final notifyMaster = _snapshot!['notify_master'] == true;
      if (_usesDistribution) {
        await widget.repository.saveSettingsPreservingDistributionUrl(
          enabled: enabled,
          publicEnabled: publicEnabled,
          notifyMaster: notifyMaster,
        );
      } else {
        await widget.repository.saveSettings(
          enabled: enabled,
          publicEnabled: publicEnabled,
          notifyMaster: notifyMaster,
          url: _url.text,
        );
      }
      await _load();
    } catch (_) {
      if (mounted && _actorScope.check()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr(
                "設定を保存できませんでした。既存の配布URL・利用権限を確認し、再読み込みしてください。",
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted && _actorScope.check()) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final data = _snapshot;
    final rows = data?['invitations'] as List? ?? const [];
    final rankings = data?['rankings'] as List? ?? const [];
    final channels = (data?['distribution_channels'] as List? ?? const [])
        .whereType<Map>()
        .where((c) => c['key'] != 'public' || c['ready'] == true)
        .toList();
    final channelReady = _usesDistribution
        ? channels.any((c) => c['key'] == _channel && c['ready'] == true)
        : !widget.friendInvite && data?['distribution_url_ready'] == true;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.master
              ? SkoLanguageController.tr("SKO ID管理・紹介記録")
              : widget.friendInvite
              ? SkoLanguageController.tr("友達追加からSKOへ招待")
              : SkoLanguageController.tr("SKOアプリ招待"),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => showTaskPage<void>(
              context: context,
              builder: (context) => TaskPage(
                title: Text(SkoLanguageController.tr("SKOアプリ招待の使い方")),
                content: Text(
                  SkoLanguageController.isEnglish
                      ? 'Company administrators: choose Invite a company representative, enter the name and phone, then send the issued code by SMS or Share. Once the recipient prepares registration, the reviewer receives a notification for final approval. The recipient copies it, opens the single guide, chooses language/device, installs SKO and pastes the code in the app. Existing users use normal sign-in. The support list shows progress and expiry. Older invitations require selecting the matching registration request once. Installation guidance alone does not issue a code. Opening an SMS draft does not confirm sending or delivery.'
                      : '会社管理者は「会社の代表者を招待する」で氏名・電話番号を入力し、発行したコードをSMS・共有で渡してください。相手が登録準備を終えると承認者へ通知が届き、最後の登録承認後に利用できます。相手は先にコードをコピー→案内で言語・機種を選択→SKOを入れる→アプリに貼り付け、の順に進みます。登録済みの人は通常ログインを使います。サポート一覧で進捗・期限を確認できます。古い招待は対象申請を一度選んで関連付けます。「インストール案内だけ送る」ではコードは発行されません。SMS作成画面を開いても送信・配達の完了にはなりません。',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(SkoLanguageController.tr("戻る")),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.onInviteCompany != null)
              FilledButton.icon(
                onPressed: _actorScope.check()
                    ? () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CompanyRegistrationPage(
                              client: widget.repository.client,
                              invitationFlow: true,
                            ),
                          ),
                        );
                        if (mounted && _actorScope.check()) await _load();
                      }
                    : null,
                icon: const Icon(Icons.business_outlined),
                label: Text(SkoLanguageController.tr("会社の代表者を招待する")),
              ),
            if (widget.onApprovalCode != null)
              Card(
                key: const Key('sko-approval-actions127'),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        SkoLanguageController.isEnglish
                            ? 'Previously issued approval codes'
                            : '以前発行した承認コードの管理',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        SkoLanguageController.isEnglish
                            ? 'After identity verification, choose a recipient and display, copy, compose an SMS or share their approval code. Reissuing requires confirmation and invalidates the old code. The form below sends an installation invitation.'
                            : '本人確認後、対象者の行で承認コードの表示・コピー・SMS作成・共有を選びます。再発行は確認してから行い、前のコードは失効します。下の送信欄はインストール案内です。',
                      ),
                      OutlinedButton.icon(
                        key: const Key('sko-approval-manage130'),
                        icon: const Icon(Icons.verified_user_outlined),
                        onPressed: _actorScope.check()
                            ? () {
                                if (_actorScope.check()) {
                                  widget.onApprovalCode!('display');
                                }
                              }
                            : null,
                        label: Text(
                          SkoLanguageController.isEnglish
                              ? 'Manage approval codes by recipient'
                              : '対象者を選んで承認コードを管理',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_error != null) ...[
              Text(SkoLanguageController.trError(_error!)),
              TextButton(
                onPressed: _load,
                child: Text(SkoLanguageController.tr("再読み込み")),
              ),
            ],
            if (data == null && _error == null)
              const Center(child: CircularProgressIndicator()),
            if (data != null) ...[
              if (widget.master) ...[
                if (data['attribution_connected'] != true)
                  Text(
                    SkoLanguageController.tr(
                      "新規登録者の本人確認・紹介元確定・ポイント付与・登録完了通知は未接続です。登録済みとは表示しません。",
                    ),
                  ),
                for (final entry in {
                  'enabled': '招待機能',
                  'public_enabled': '一般ユーザーへ公開',
                  'notify_master': '登録完了をマスターへ通知',
                }.entries)
                  SwitchListTile(
                    title: Text(entry.value),
                    value: data[entry.key] == true,
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => data[entry.key] = value),
                  ),
                if (!_usesDistribution)
                  TextField(
                    controller: _url,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr(
                        "配布URL（TestFlight／公開後のストア）",
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(SkoLanguageController.tr("設定を保存")),
                ),
                if (_usesDistribution) ...[
                  TextField(
                    controller: _testflight,
                    enabled: !_busy,
                    decoration: const InputDecoration(
                      labelText: 'TestFlight URL',
                    ),
                  ),
                  TextField(
                    controller: _web,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("WEB版 URL"),
                    ),
                  ),
                  TextField(
                    controller: _guide,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("公開版の案内ページ URL"),
                    ),
                  ),
                  Text(
                    SkoLanguageController.tr(
                      "公開案内はApp Store・Google Play・WEB版の公開済み経路をまとめたページです。",
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : _saveLinks,
                    child: Text(SkoLanguageController.tr("配布先URLを保存")),
                  ),
                ],
              ] else if (data['can_invite'] == true) ...[
                ExpansionTile(
                  initiallyExpanded: widget.onInviteCompany == null,
                  title: Text(
                    SkoLanguageController.isEnglish
                        ? 'Send installation guidance only'
                        : 'インストール案内だけ送る',
                  ),
                  subtitle: Text(
                    SkoLanguageController.isEnglish
                        ? 'No registration code is issued here.'
                        : 'ここでは登録コードを発行しません。',
                  ),
                  children: [
                    if (_usesDistribution)
                      DropdownButtonFormField<String>(
                        initialValue: _channel,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr("送信する案内"),
                        ),
                        items: [
                          for (final channel in channels)
                            DropdownMenuItem<String>(
                              value: channel['key'].toString(),
                              enabled: channel['ready'] == true,
                              child: Text(channel['label'].toString()),
                            ),
                        ],
                        onChanged: _busy || _composer.needsRecordRetry
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _channel = value);
                                }
                              },
                      ),
                    TextField(
                      controller: _name,
                      enabled: !_busy && !_composer.needsRecordRetry,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("名前"),
                      ),
                    ),
                    TextField(
                      controller: _phone,
                      enabled: !_busy && !_composer.needsRecordRetry,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("電話番号"),
                      ),
                    ),
                    if (widget.friendInvite && !_usesDistribution)
                      Text(
                        SkoLanguageController.tr(
                          "配布先の案内を確認できないため、友達招待は送信できません。配布設定の更新をお待ちください。",
                        ),
                      ),
                    if (!channelReady)
                      Text(
                        SkoLanguageController.tr(
                          "配布URLが未登録、または公開前です。管理者へURL・公開設定の確認を依頼してください。",
                        ),
                      ),
                    FilledButton(
                      onPressed:
                          _busy ||
                              (!channelReady && !_composer.needsRecordRetry)
                          ? null
                          : _send,
                      child: Text(
                        _composer.needsRecordRetry
                            ? SkoLanguageController.tr("履歴を更新")
                            : SkoLanguageController.tr("送信"),
                      ),
                    ),
                    Text(
                      SkoLanguageController.tr(
                        "SMS作成画面を開きます。送信・配達を保証する表示ではありません。",
                      ),
                    ),
                  ],
                ),
              ] else
                Text(SkoLanguageController.tr("現在、招待機能は利用できません。")),
              const Divider(),
              if (!widget.master) ...[
                AppReferralReceiptSection76(client: widget.repository.client),
                const Divider(),
              ],
              if (!widget.master || widget.onApprovalCode != null)
                AppInvitationSupportSection76(
                  client: widget.repository.client,
                  refreshGeneration: _loadGeneration,
                  canManageApproval: widget.onApprovalCode != null,
                ),
              const Divider(),
              if (widget.master) ...[
                Text(SkoLanguageController.tr("招待履歴")),
                for (final row in rows)
                  ListTile(
                    title: Text(
                      '${row['recipient_name']}　${row['recipient_phone']}',
                    ),
                    subtitle: Text(
                      '${referralJapanTime(row['created_at'].toString())}\n${row['source_label']}／${row['state_label']}${row['distribution_label'] == null ? '' : '／${row['distribution_label']}'}'
                      '${widget.master ? SkoLanguageController.trParams("\n招待者: {value0}／{value1}", {"value0": row['inviter_name'], "value1": row['company_name']}) : ''}',
                    ),
                  ),
                if (rows.isEmpty) Text(SkoLanguageController.tr("招待履歴はありません。")),
              ] else
                ExpansionTile(
                  title: Text(SkoLanguageController.tr("招待履歴")),
                  children: [
                    for (final row in rows)
                      ListTile(
                        title: Text(
                          '${row['recipient_name']}　${row['recipient_phone']}',
                        ),
                        subtitle: Text(
                          '${referralJapanTime(row['created_at'].toString())}\n${row['source_label']}／${row['state_label']}${row['distribution_label'] == null ? '' : '／${row['distribution_label']}'}'
                          '${widget.master ? SkoLanguageController.trParams("\n招待者: {value0}／{value1}", {"value0": row['inviter_name'], "value1": row['company_name']}) : ''}',
                        ),
                      ),
                    if (rows.isEmpty)
                      Text(SkoLanguageController.tr("招待履歴はありません。")),
                  ],
                ),
              if (widget.master) ...[
                const Divider(),
                Text(SkoLanguageController.tr("紹介ランキング（ポイント利用方法・付与数は未設定）")),
                for (var i = 0; i < rankings.length; i++)
                  ListTile(
                    title: Text(
                      SkoLanguageController.trParams(
                        "{value0}位　{value1}　{value2}",
                        {
                          "value0": i + 1,
                          "value1": rankings[i]['name'],
                          "value2": rankings[i]['company_name'],
                        },
                      ),
                    ),
                    subtitle: Text(
                      SkoLanguageController.trParams(
                        "登録 {value0}人／ポイント {value1}",
                        {
                          "value0": rankings[i]['registration_count'],
                          "value1":
                              rankings[i]['points'] ??
                              SkoLanguageController.tr("未設定"),
                        },
                      ),
                    ),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

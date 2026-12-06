import 'support_extra_permissions170.dart';
import '../message_box/message_box_page172.dart';
import '../auth/secondary_protected_page.dart';
import '../people/viewer_registration_list_page71.dart';
import '../people/employee_invite_page.dart';
import '../people/member_permission_page.dart';
import 'support_invitation_sms159.dart';
import '../referrals/app_referral_repository.dart';
import '../../international/language_controller.dart';
import 'support_text147.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../people/member_card_permission.dart';
import 'issued_support_repository147.dart';
import 'support_sub_id_page142.dart';

class SupportSubManagement147 extends StatelessWidget {
  const SupportSubManagement147({
    super.key,
    required this.companyId,
    required this.canIssue,
  });
  final String? companyId;
  final bool canIssue;
  @override
  Widget build(BuildContext context) {
    if (companyId == null) return const SupportSubIdPage142();
    Widget messageBox(BuildContext _) => SecondaryProtectedPage(
      title: '伝言BOX',
      child: MessageBoxPage172(companyId: companyId!, showAppBar: false),
    );
    if (!canIssue) {
      return DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(supportText147('サブID管理')),
            bottom: TabBar(
              tabs: [
                Tab(text: supportText147('サポート会社一覧')),
                Tab(text: supportText147('伝言BOX')),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              const SupportSubIdPage142(showAppBar: false),
              messageBox(context),
            ],
          ),
        ),
      );
    }
    return SupportManagementTabs169(
      viewerList: (context, openInvite) => ViewerRegistrationListPage71(
        companyId: companyId,
        showAppBar: false,
        onInvite: openInvite,
        onEditRegistered: (userId) async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => MemberPermissionPage(
                companyId: companyId,
                initialViewerUserId: userId,
              ),
            ),
          );
        },
      ),
      viewerInvite: (_) => const EmployeeInvitePage.viewer(showAppBar: false),
      issuedIds: (_) => IssuedSupportPage147(
        repository: SupportIssuerRepository147(
          SupabaseBackend.client,
          companyId!,
        ),
      ),
      supportedCompanies: (_) => const SupportSubIdPage142(showAppBar: false),
      messageBox: messageBox,
    );
  }
}

/// Keeps the tab and swipe destinations identical without changing access checks.
class SupportManagementTabs169 extends StatelessWidget {
  const SupportManagementTabs169({
    super.key,
    required this.viewerList,
    required this.viewerInvite,
    required this.issuedIds,
    required this.supportedCompanies,
    this.messageBox,
  });
  final Widget Function(BuildContext, VoidCallback) viewerList;
  final WidgetBuilder viewerInvite, issuedIds, supportedCompanies;
  final WidgetBuilder? messageBox;
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return DefaultTabController(
      length: messageBox == null ? 4 : 5,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(supportText147('サブID管理')),
            bottom: TabBar(
              isScrollable: true,
              tabs: [
                for (final label in [
                  '閲覧者一覧',
                  '閲覧者招待',
                  '自社のサブID',
                  'サポート会社一覧',
                  if (messageBox != null) '伝言BOX',
                ])
                  Tab(text: supportText147(label)),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _SupportTab169(
                child: viewerList(
                  context,
                  () => DefaultTabController.of(context).animateTo(1),
                ),
              ),
              _SupportTab169(child: viewerInvite(context)),
              _SupportTab169(child: issuedIds(context)),
              _SupportTab169(child: supportedCompanies(context)),
              if (messageBox != null)
                _SupportTab169(child: messageBox!(context)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupportTab169 extends StatefulWidget {
  const _SupportTab169({required this.child});
  final Widget child;
  @override
  State<_SupportTab169> createState() => _SupportTab169State();
}

class _SupportTab169State extends State<_SupportTab169>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class IssuedSupportPage147 extends StatefulWidget {
  const IssuedSupportPage147({super.key, required this.repository});
  final SupportIssuerGateway147 repository;
  @override
  State<IssuedSupportPage147> createState() => _IssuedSupportPage147State();
}

class _IssuedSupportPage147State extends State<IssuedSupportPage147> {
  IssuedSupportWorkspace147? _data;
  StreamSubscription<void>? _identity;
  bool _busy = false, _failed = false;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _identity = widget.repository.identityChanges.listen((_) {
      _generation++;
      if (mounted) {
        setState(() {
          _data = null;
          _busy = false;
        });
      }
      unawaited(_load());
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    _generation++;
    _identity?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final gen = ++_generation;
    setState(() => _busy = true);
    try {
      final data = await widget.repository.load();
      if (mounted && gen == _generation) {
        setState(() {
          _data = data;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted && gen == _generation) setState(() => _failed = true);
    } finally {
      if (mounted && gen == _generation) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(supportText147(title)),
          content: Text(supportText147(body)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(supportText147('キャンセル')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(supportText147('確認して実行')),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    final gen = _generation;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && gen == _generation) await _load();
    } catch (_) {
      if (mounted && gen == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(supportText147('操作できませんでした。再読み込みして確認してください。')),
          ),
        );
      }
    } finally {
      if (mounted && gen == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _invite(SupportIssuedInvite147 invite, int gen) async {
    if (!mounted || gen != _generation) return;
    final draft = supportChoice147(
      '${_data!.companyName}からSKOのサポート招待です。\nサブID：${invite.name}\n${invite.url}\n'
          'SKOが初めての方は新規登録、登録済みの方はログインして連携してください。\n'
          'サブID用パスワードの設定後、会社が承認すると利用できます。\n案内PDF：https://app.skojapan.com/sko-support-guide147.pdf',
      'SKO support invitation from ${_data!.companyName}\nSub ID: ${invite.name}\n${invite.url}\n'
          'Register for SKO or sign in with your existing main ID to accept. Set the separate sub-ID password and wait for company approval.\n'
          'PDF guide: https://app.skojapan.com/sko-support-guide147.pdf',
    );
    final draftWithInstall =
        '$draft\n\n${supportChoice147("Androidの参加・ダウンロード案内", "Android enrollment and installation guide")}: https://skojapan.com/install/invite/';
    final actor = SupabaseBackend.client.auth.currentUser?.id;
    bool current() =>
        mounted &&
        gen == _generation &&
        actor != null &&
        SupabaseBackend.client.auth.currentUser?.id == actor;
    await showDialog<void>(
      context: context,
      builder: (_) => SupportInvitationSmsDialog159(
        draft: draftWithInstall,
        isCurrent: current,
        prepare: (name, phone) async {
          if (!current()) throw StateError('Issuer changed');
          final value = await AppReferralRepository(
            SupabaseBackend.client,
          ).prepare(name, phone);
          if (!current()) throw StateError('Issuer changed');
          return value;
        },
      ),
    );
  }

  Future<void> _create() async {
    final data = _data;
    if (data == null) return;
    final gen = _generation;
    final result =
        await showDialog<
          ({String name, bool full, Map<String, MemberCardAccess> cards})
        >(
          context: context,
          builder: (_) => CreateSupportDialog168(cards: data.cards),
        );
    if (result == null || !mounted || gen != _generation) return;
    final value = result.name;
    final full = result.full;
    final cards = result.cards;
    await _run(() async {
      final invite = full
          ? await widget.repository.create(value, true, {})
          : await widget.repository.createSelected(value, cards);
      await _invite(invite, gen);
    });
  }

  Future<void> _rename(IssuedSupport147 row) async {
    final gen = _generation;
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _SupportNameDialog147(initial: row.name),
    );
    final accepted = value != null;
    if (accepted == true &&
        value!.isNotEmpty &&
        mounted &&
        gen == _generation) {
      await _run(() => widget.repository.rename(row, value));
    }
  }

  String _state(String state) =>
      const {
        'active': '利用可能',
        'awaiting_recipient': '受け取り待ち',
        'awaiting_credentials': '認証設定待ち',
        'awaiting_approval': '会社の承認待ち',
        'paused': '停止中',
        'ended': '終了',
      }[state] ??
      state;
  @override
  Widget build(BuildContext context) {
    final data = _data;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            supportText147(
              'この会社の業務をサポートしてもらうためのIDです。相手の本IDに紐付け、会社ごとに権限とパスワードを分けます。',
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_failed) Text(supportText147('読み込めませんでした。再読み込みしてください。')),
          if (data != null) ...[
            SwitchListTile(
              title: Text(supportText147('サポート連携')),
              value: data.enabled,
              onChanged: _busy
                  ? null
                  : (enabled) async {
                      final gen = _generation;
                      if (await _confirm(
                            enabled ? 'サポート連携を再開' : 'サポート連携を停止',
                            enabled
                                ? '承認済みのIDが再び利用可能になります。'
                                : 'この会社のサポートIDから業務を開けなくなります。',
                          ) &&
                          mounted &&
                          gen == _generation) {
                        await _run(() => widget.repository.enable(enabled));
                      }
                    },
            ),
            if (data.seats != null)
              Text(
                '${supportChoice147('設定されたサブID数', 'Configured sub-ID limit')}: ${data.seats}',
              ),
            FilledButton.icon(
              onPressed: _busy || !data.enabled ? null : _create,
              icon: const Icon(Icons.add),
              label: Text(supportText147('自社のサブIDを作成')),
            ),
            for (final row in data.items)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(supportText147(_state(row.state))),
                      Text(
                        row.profile == 'company_full_support'
                            ? supportText147('フルアクセス')
                            : row.profile == 'company_selected'
                            ? supportText147('カードごとの閲覧・編集設定')
                            : supportText147('選択したカードの閲覧のみ'),
                      ),
                      if (row.profile == 'company_selected')
                        ExpansionTile(
                          title: Text(
                            supportChoice147('許可したカード', 'Allowed cards'),
                          ),
                          children: [
                            for (final entry in row.cardAccess.entries)
                              if (entry.value != MemberCardAccess.none)
                                ListTile(
                                  dense: true,
                                  title: Text(
                                    SkoLanguageController.tr(
                                      supportPermissionCards170
                                          .firstWhere((c) => c.key == entry.key)
                                          .label,
                                    ),
                                  ),
                                  trailing: Text(
                                    entry.value == MemberCardAccess.edit
                                        ? supportChoice147(
                                            '閲覧・編集',
                                            'Read and edit',
                                          )
                                        : supportChoice147('閲覧のみ', 'Read only'),
                                  ),
                                ),
                          ],
                        ),
                      if (row.recipientName != null)
                        Text(
                          '${supportChoice147('登録者', 'Registered name')}: ${row.recipientName}',
                        ),
                      if (row.recipientContact != null)
                        Text(
                          '${supportChoice147('連絡先', 'Contact')}: ${row.recipientContact}',
                        ),
                      if (row.state != 'ended')
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton(
                              onPressed: _busy ? null : () => _rename(row),
                              child: Text(supportText147('表示名')),
                            ),
                            if (row.state == 'active' &&
                                row.profile == 'company_read_only')
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        final gen = _generation;
                                        if (await _confirm(
                                              supportChoice147(
                                                'フルアクセスへ変更',
                                                'Change to full access',
                                              ),
                                              supportChoice147(
                                                '${row.name}を、会社業務の編集を含むフルアクセスへ変更します。再承認まで利用は一時停止します。IDとパスワードは変わりません。',
                                                'Request full business access, including editing, for ${row.name}. Access pauses until company reapproval. The ID and password stay the same.',
                                              ),
                                            ) &&
                                            mounted &&
                                            gen == _generation) {
                                          await _run(
                                            () => widget.repository.requestFull(
                                              row,
                                            ),
                                          );
                                        }
                                      },
                                child: Text(
                                  supportChoice147(
                                    'フルアクセスへ変更',
                                    'Change to full access',
                                  ),
                                ),
                              ),
                            if (row.canRotate)
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () {
                                        final gen = _generation;
                                        _run(() async {
                                          final invite = await widget.repository
                                              .rotate(row);
                                          await _invite(invite, gen);
                                        });
                                      },
                                child: Text(supportText147('招待を作り直す')),
                              ),
                            if (row.canApprove)
                              FilledButton(
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        final gen = _generation;
                                        if (await _confirm(
                                              'サポート利用を承認',
                                              '${row.recipientName ?? row.name}\n${row.recipientContact ?? ''}\n${supportChoice147('この登録者に上記の権限で会社データへのアクセスを許可します。', 'Allow this registered person to access company data with the permissions above.')}',
                                            ) &&
                                            mounted &&
                                            gen == _generation) {
                                          await _run(
                                            () =>
                                                widget.repository.approve(row),
                                          );
                                        }
                                      },
                                child: Text(supportText147('会社として承認')),
                              ),
                            for (final action in [
                              (row.companyState == 'paused'
                                  ? 'resume'
                                  : 'pause'),
                              'end',
                            ])
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        final gen = _generation;
                                        if (await _confirm(
                                              action == 'end'
                                                  ? '連携を終了'
                                                  : action == 'pause'
                                                  ? '連携を停止'
                                                  : '連携を再開',
                                              action == 'end'
                                                  ? 'このIDでのサポート利用を終了します。会社の書類や履歴は残ります。'
                                                  : supportChoice147(
                                                      '${row.name}の利用状態を変更します。',
                                                      'Change access availability for ${row.name}.',
                                                    ),
                                            ) &&
                                            mounted &&
                                            gen == _generation) {
                                          await _run(
                                            () => widget.repository.manage(
                                              row,
                                              action,
                                            ),
                                          );
                                        }
                                      },
                                child: Text(
                                  action == 'end'
                                      ? supportText147('終了')
                                      : action == 'pause'
                                      ? supportText147('停止')
                                      : supportText147('再開'),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
          TextButton(
            onPressed: _busy ? null : _load,
            child: Text(supportText147('再読み込み')),
          ),
        ],
      ),
    );
  }
}

class CreateSupportDialog168 extends StatefulWidget {
  const CreateSupportDialog168({super.key, required this.cards});
  final List<String> cards;
  @override
  State<CreateSupportDialog168> createState() => _CreateSupportDialog168State();
}

class _CreateSupportDialog168State extends State<CreateSupportDialog168> {
  final _name = TextEditingController();
  bool _full = false;
  final _cards = <String, MemberCardAccess>{};
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _label(MemberCardAccess value) => supportChoice147(
    switch (value) {
      MemberCardAccess.none => '表示しない',
      MemberCardAccess.read => '閲覧のみ',
      MemberCardAccess.edit => '閲覧・編集',
    },
    switch (value) {
      MemberCardAccess.none => 'Hidden',
      MemberCardAccess.read => 'Read only',
      MemberCardAccess.edit => 'Read and edit',
    },
  );
  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      (_full ||
          _cards.entries.any(
            (e) =>
                knownMemberCardKeys.contains(e.key) &&
                e.value != MemberCardAccess.none,
          ));
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(supportText147('自社のサブIDを作成')),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              maxLength: 80,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: supportText147('会社側の表示名'),
                hintText: supportText147('例：サポートID（山田先生）'),
              ),
            ),
            SwitchListTile(
              title: Text(supportText147('フルアクセス')),
              subtitle: Text(supportText147('会社業務の編集を含みます')),
              value: _full,
              onChanged: (v) => setState(() => _full = v),
            ),
            if (!_full) ...[
              Text(
                supportChoice147(
                  'カードごとに表示と操作範囲を選んでください。会社業務のカードを１枚以上選択してください。',
                  'Choose visibility and access for each card, including at least one company business card.',
                ),
              ),
              const SizedBox(height: 12),
              for (final key in widget.cards)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DropdownButtonFormField<MemberCardAccess>(
                    key: ValueKey('support-card-$key'),
                    initialValue: _cards[key] ?? MemberCardAccess.none,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr(
                        supportPermissionCards170
                            .firstWhere((c) => c.key == key)
                            .label,
                      ),
                      helperText:
                          supportPermissionCards170
                              .firstWhere((c) => c.key == key)
                              .supportsEditing
                          ? null
                          : supportChoice147(
                              '閲覧専用のカードです。',
                              'This card is read only.',
                            ),
                    ),
                    items: [
                      for (final mode in MemberCardAccess.values)
                        if (mode != MemberCardAccess.edit ||
                            supportPermissionCards170
                                .firstWhere((c) => c.key == key)
                                .supportsEditing)
                          DropdownMenuItem(
                            value: mode,
                            child: Text(_label(mode)),
                          ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _cards[key] = value);
                    },
                  ),
                ),
              Text(
                supportChoice147(
                  '閲覧のみ：${_cards.values.where((v) => v == MemberCardAccess.read).length}枚　閲覧・編集：${_cards.values.where((v) => v == MemberCardAccess.edit).length}枚',
                  'Read only: ${_cards.values.where((v) => v == MemberCardAccess.read).length} · Read and edit: ${_cards.values.where((v) => v == MemberCardAccess.edit).length}',
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(supportText147('招待の受け取りと認証設定の後に、会社側の承認が必要です。')),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(supportText147('キャンセル')),
      ),
      FilledButton(
        onPressed: !_valid
            ? null
            : () => Navigator.pop(context, (
                name: _name.text.trim(),
                full: _full,
                cards: Map<String, MemberCardAccess>.unmodifiable(_cards),
              )),
        child: Text(supportText147('招待を作成')),
      ),
    ],
  );
}

class _SupportNameDialog147 extends StatefulWidget {
  const _SupportNameDialog147({required this.initial});
  final String initial;
  @override
  State<_SupportNameDialog147> createState() => _SupportNameDialog147State();
}

class _SupportNameDialog147State extends State<_SupportNameDialog147> {
  late final _name = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(supportText147('会社側の表示名')),
    content: TextField(controller: _name, maxLength: 80),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(supportText147('キャンセル')),
      ),
      FilledButton(
        onPressed: () {
          final value = _name.text.trim();
          if (value.isNotEmpty) Navigator.pop(context, value);
        },
        child: Text(supportText147('保存')),
      ),
    ],
  );
}

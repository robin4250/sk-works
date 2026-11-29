import '../../widgets/task_page.dart';
import 'viewer_registration_list_page71.dart';
import 'package:flutter/material.dart';

import '../notifications/notification_bell.dart';
import 'employee_invite_page.dart';
import 'member_permission_repository.dart';
import '../../international/language_controller.dart';

class MemberPermissionPage extends StatefulWidget {
  const MemberPermissionPage({
    super.key,
    this.canInviteViewers = false,
    this.repository,
    this.companyId,
  });

  final bool canInviteViewers;
  final String? companyId;
  @visibleForTesting
  final MemberPermissionRepository? repository;

  @override
  State<MemberPermissionPage> createState() => _MemberPermissionPageState();
}

class _MemberPermissionPageState extends State<MemberPermissionPage> {
  late final _repository =
      widget.repository ?? MemberPermissionRepository.maybeCreate();

  List<MemberPermissionRecord> _items = const [];
  List<ApprovalAssigneeRecord> _approvalAssignees = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = '権限設定を利用できません。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final values = await Future.wait([
        repository.loadAll(),
        repository.loadApprovalAssignees(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = values[0] as List<MemberPermissionRecord>;
        _approvalAssignees = values[1] as List<ApprovalAssigneeRecord>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final selected = _approvalAssignees
        .where((item) => item.isAssignee)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          SkoLanguageController.tr('アプリ利用者の権限'),
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          if (widget.canInviteViewers && !_loading && _error == null)
            TextButton.icon(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => const EmployeeInvitePage.viewer(),
                ),
              ),
              icon: const Icon(Icons.person_add_outlined),
              label: Text(SkoLanguageController.tr('閲覧者招待')),
            ),
          const SkoNotificationBell(),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        SkoLanguageController.trError(_error!),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: Text(SkoLanguageController.tr('再読み込み')),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _items.length + 2,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.fact_check_outlined),
                        ),
                        title: Text(
                          SkoLanguageController.tr('承認担当者（1〜3名）'),
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        subtitle: Text(
                          selected.isEmpty
                              ? SkoLanguageController.tr("承認担当者を設定してください")
                              : selected
                                    .map((item) => item.displayName)
                                    .join(' / '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _editApprovalAssignees,
                      ),
                    );
                  }

                  if (index == 1) {
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.visibility_outlined),
                        title: Text(
                          SkoLanguageController.isEnglish ? 'Viewers' : '閲覧者一覧',
                        ),
                        subtitle: Text(
                          SkoLanguageController.isEnglish
                              ? 'Invitations, registration and card access'
                              : '招待中・登録済みとカードの許可を確認',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => ViewerRegistrationListPage71(
                                companyId: widget.companyId,
                                onEditRegistered: (userId) async {
                                  await _load();
                                  if (!mounted) return;
                                  final idx = _items.indexWhere(
                                    (item) =>
                                        item.userId == userId &&
                                        item.role == 'viewer',
                                  );
                                  if (idx < 0) {
                                    throw StateError('閲覧者の登録状態が変わりました。');
                                  }
                                  await _edit(idx);
                                },
                              ),
                            ),
                          );
                          if (mounted) _load();
                        },
                      ),
                    );
                  }
                  final item = _items[index - 2];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.manage_accounts_outlined),
                      ),
                      title: Text(
                        item.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(_roleLabel(item.role)),
                      trailing: item.role == 'owner'
                          ? const Icon(Icons.lock_outline)
                          : const Icon(Icons.chevron_right),
                      onTap: item.role == 'owner'
                          ? null
                          : () => _edit(index - 2),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _editApprovalAssignees() async {
    final repository = _repository;
    if (repository == null) return;

    var rows = List<ApprovalAssigneeRecord>.from(_approvalAssignees);

    await showTaskPage<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final selectedCount = rows.where((item) => item.isAssignee).length;

          return TaskPage(
            title: Text(SkoLanguageController.tr('承認担当者を設定')),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      SkoLanguageController.tr(
                        '管理者が、サブ管理者以上から1〜3名を設定します。'
                        '日報修正などの承認通知は設定された担当者へ届きます。'
                        '1名設定にも対応するため、個人事業主・一人親方でも利用できます。',
                      ),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      SkoLanguageController.trParams('現在 {count} / 3名', {
                        'count': '$selectedCount',
                      }),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    for (var index = 0; index < rows.length; index++)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(rows[index].displayName),
                        subtitle: Text(_roleLabel(rows[index].role)),
                        value: rows[index].isAssignee,
                        onChanged: (enabled) async {
                          final value = enabled ?? false;
                          final current = rows[index];

                          if (value &&
                              !current.isAssignee &&
                              selectedCount >= 3) {
                            await _showApprovalLimitDialog(
                              parentContext: dialogContext,
                              candidate: current,
                              rows: rows,
                              onChanged: (updated) {
                                rows = updated;
                                setDialogState(() {});
                              },
                            );
                            return;
                          }

                          if (!value &&
                              current.isAssignee &&
                              selectedCount <= 1) {
                            await showDialog<void>(
                              context: dialogContext,
                              builder: (context) => AlertDialog(
                                title: Text(
                                  SkoLanguageController.tr('承認担当者は1名以上必要です'),
                                ),
                                content: Text(
                                  SkoLanguageController.tr(
                                    '先に別の管理者またはサブ管理者を承認担当者へ追加してから、この担当者を外してください。',
                                  ),
                                ),
                                actions: [
                                  FilledButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(
                                      SkoLanguageController.tr('閉じる'),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            return;
                          }

                          try {
                            await repository.setApprovalAssignee(
                              userId: current.userId,
                              enabled: value,
                            );
                            rows[index] = ApprovalAssigneeRecord(
                              userId: current.userId,
                              displayName: current.displayName,
                              role: current.role,
                              isAssignee: value,
                            );
                            setDialogState(() {});
                          } catch (error) {
                            if (!dialogContext.mounted) return;
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  SkoLanguageController.trParams(
                                    '承認担当者を変更できませんでした: {error}',
                                    {'error': '$error'},
                                  ),
                                ),
                              ),
                            );
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(SkoLanguageController.tr('戻る')),
              ),
            ],
          );
        },
      ),
    );

    await _load();
  }

  Future<void> _showApprovalLimitDialog({
    required BuildContext parentContext,
    required ApprovalAssigneeRecord candidate,
    required List<ApprovalAssigneeRecord> rows,
    required ValueChanged<List<ApprovalAssigneeRecord>> onChanged,
  }) async {
    final repository = _repository;
    if (repository == null) return;
    final selected = rows.where((item) => item.isAssignee).toList();

    await showTaskPage<void>(
      context: parentContext,
      builder: (limitContext) => TaskPage(
        title: Text(SkoLanguageController.tr('承認担当者は最大3名です')),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                SkoLanguageController.trParams(
                  '{name}さんへ承認権限を付けるには、現在登録中の3名のうち誰か1名を外してください。',
                  {'name': candidate.displayName},
                ),
              ),
              const SizedBox(height: 12),
              for (final current in selected)
                Card(
                  child: ListTile(
                    title: Text(current.displayName),
                    subtitle: Text(_roleLabel(current.role)),
                    trailing: TextButton(
                      onPressed: () async {
                        try {
                          await repository.setApprovalAssignee(
                            userId: current.userId,
                            enabled: false,
                          );
                          await repository.setApprovalAssignee(
                            userId: candidate.userId,
                            enabled: true,
                          );
                          final updated = [
                            for (final row in rows)
                              ApprovalAssigneeRecord(
                                userId: row.userId,
                                displayName: row.displayName,
                                role: row.role,
                                isAssignee: row.userId == current.userId
                                    ? false
                                    : row.userId == candidate.userId
                                    ? true
                                    : row.isAssignee,
                              ),
                          ];
                          onChanged(updated);
                          if (limitContext.mounted) {
                            Navigator.pop(limitContext);
                          }
                        } catch (error) {
                          if (!limitContext.mounted) return;
                          ScaffoldMessenger.of(limitContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                SkoLanguageController.trParams(
                                  '入れ替えできませんでした: {error}',
                                  {'error': '$error'},
                                ),
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(SkoLanguageController.tr('この人を外す')),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(limitContext),
            child: Text(SkoLanguageController.tr('戻る')),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(int index) async {
    final current = _items[index];
    if (current.role == 'owner' || current.role == 'admin') return;
    final repository = _repository;
    if (repository == null) return;
    MemberCardGrantSnapshot snapshot;
    try {
      snapshot = await repository.readCardGrants(current.userId);
      if (snapshot.role != current.role) {
        await _load();
        return;
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr('カードの権限を読み込めませんでした。'))),
      );
      return;
    }
    if (!mounted) return;

    var role = snapshot.role;
    final cards = Map<String, MemberCardAccess>.from(snapshot.cards);
    final permissions = Map<String, bool>.from(current.permissions);

    final saved = await showTaskPage<MemberPermissionRecord>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return TaskPage(
            title: Text(current.displayName),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr('役割'),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'manager',
                          child: Text(SkoLanguageController.tr('サブ管理者')),
                        ),
                        DropdownMenuItem(
                          value: 'worker',
                          child: Text(SkoLanguageController.tr('一般ユーザー')),
                        ),
                        DropdownMenuItem(
                          value: 'viewer',
                          child: Text(SkoLanguageController.tr('閲覧者')),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null || role == value) return;
                        setDialogState(() {
                          permissions.updateAll((key, enabled) => false);
                          cards.updateAll(
                            (key, value) => MemberCardAccess.none,
                          );
                          role = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    if (role == 'worker')
                      Text(
                        SkoLanguageController.tr(
                          '一般ユーザーに変更すると、追加の利用権限は解除されます。',
                        ),
                      )
                    else ...[
                      for (final card in memberPermissionCards)
                        MemberCardAccessSelector(
                          card: card,
                          available: snapshot.cards.containsKey(card.key),
                          access: cards[card.key] ?? MemberCardAccess.none,
                          onChanged: snapshot.cards.containsKey(card.key)
                              ? (value) => setDialogState(
                                  () => cards[card.key] = value,
                                )
                              : null,
                        ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(SkoLanguageController.tr('キャンセル')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(
                  dialogContext,
                  current.copyWith(
                    role: role,
                    permissions: permissions,
                    taxRates: cards['company_tax_rates'],
                    cardGrantSnapshot: snapshot,
                    cardGrants: memberCardGrantsForSave(cards),
                  ),
                ),
                child: Text(SkoLanguageController.tr('保存')),
              ),
            ],
          );
        },
      ),
    );

    if (saved == null || !mounted) return;

    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(SkoLanguageController.tr('権限変更の確認')),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      SkoLanguageController.trParams(
                        '「{name}」さんの役割と利用権限を変更します。内容を確認してから確定してください。',
                        {'name': saved.displayName},
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${SkoLanguageController.tr('役割')}: '
                      '${_roleLabel(snapshot.role)} → ${_roleLabel(saved.role)}',
                    ),
                    const SizedBox(height: 12),
                    MemberCardChangeSummary(
                      before: snapshot.cards,
                      after: saved.cardGrants,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(SkoLanguageController.tr('戻る')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(SkoLanguageController.tr('変更を確定')),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;

    try {
      await _repository?.save(saved);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr('権限設定を保存しました'))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams('保存できませんでした: {error}', {
              'error': SkoLanguageController.trError('$error'),
            }),
          ),
        ),
      );
    }
  }

  static String _roleLabel(String role) =>
      SkoLanguageController.tr(switch (role) {
        'owner' => '管理者（初回登録）',
        'admin' => '管理者',
        'manager' => 'サブ管理者',
        'viewer' => '閲覧者',
        _ => '一般ユーザー',
      });
}

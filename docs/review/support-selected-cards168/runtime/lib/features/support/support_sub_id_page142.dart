import 'support_login_dialog146.dart';
import 'support_alias_dialog144.dart';
import 'support_credential_setup143.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import 'support_sub_id_repository142.dart';

class SupportSubIdPage142 extends StatefulWidget {
  const SupportSubIdPage142({
    super.key,
    this.repository,
    this.showAppBar = true,
    this.onOpenMain,
  });
  final SupportSubGateway142? repository;
  final bool showAppBar;
  final VoidCallback? onOpenMain;
  @override
  State<SupportSubIdPage142> createState() => _SupportSubIdPage142State();
}

class _SupportSubIdPage142State extends State<SupportSubIdPage142> {
  late final SupportSubGateway142? _repository =
      widget.repository ?? SupportSubRepository142.maybeCreate();
  StreamSubscription<void>? _identity;
  List<SupportSubId142> _items = [];
  String? _next;
  bool _loading = true, _failed = false;
  int _generation = 0;
  String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void initState() {
    super.initState();
    _identity = _repository?.identityChanges.listen((_) {
      _generation++;
      if (mounted) {
        setState(() {
          _items = [];
          _next = null;
        });
        unawaited(_load());
      }
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    _generation++;
    _identity?.cancel();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _failed = false;
      if (!more) {
        _items = [];
        _next = null;
      }
    });
    try {
      final r = _repository;
      if (r == null) throw StateError('Main sign-in required');
      final page = await r.load(after: more ? _next : null);
      if (!mounted || generation != _generation) return;
      final rows = more ? [..._items, ...page.items] : page.items;
      if (rows.map((x) => x.id).toSet().length != rows.length ||
          rows
                  .where((x) => x.state != 'ended')
                  .map((x) => x.companyId)
                  .toSet()
                  .length !=
              rows.where((x) => x.state != 'ended').length) {
        throw StateError('Support list changed');
      }
      setState(() {
        _items = rows;
        _next = page.nextAfter;
        _loading = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  Future<void> _editAlias(SupportSubId142 row) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => SupportAliasDialog144(
        issuedName: row.issuedName,
        alias: row.recipientAlias,
        onSave: (name) async {
          final r = _repository;
          if (r == null) throw StateError('Main sign-in required');
          await r.saveAlias(row, name);
        },
      ),
    );
    if (result == true && mounted) await _load();
  }

  Future<void> _leave(SupportSubId142 row) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t('サポート連携を解除', 'Leave support connection')),
        content: Text(
          t(
            '${row.companyName}のサブIDとの紐付けを解除します。会社の書類や出勤データは残ります。再度サポートする場合は、新しい招待が必要です。',
            'Disconnect the sub ID for ${row.companyName}. Company documents and attendance remain. A new invitation is required to connect again.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t('キャンセル', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t('連携を解除', 'Disconnect')),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    try {
      await _repository!.leave(row);
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                '連携を解除できませんでした。再読み込みして確認してください。',
                'Could not disconnect. Reload and check the connection.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: Text(t('サブID管理', 'Support sub IDs')),
              actions: [
                if (widget.onOpenMain != null)
                  TextButton(
                    onPressed: widget.onOpenMain,
                    child: Text(t('本IDのホーム', 'Main ID home')),
                  ),
                IconButton(
                  tooltip: t('再読み込み', 'Reload'),
                  onPressed: _loading ? null : () => _load(),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            t('サポートしている会社', 'Companies you support'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            t(
              '会社から預かったサブIDを、本IDに紐付けて管理します。会社ごとの権限とパスワードは別々です。',
              'Manage company-owned sub IDs linked to your main ID. Each company has separate permissions and credentials.',
            ),
          ),
          const SizedBox(height: 16),
          if (_loading) const LinearProgressIndicator(),
          if (_failed)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      t(
                        '本IDのサポート一覧を確認できませんでした。ログイン状態を確認して再読み込みしてください。',
                        'Could not verify your support list. Check your main sign-in and reload.',
                      ),
                    ),
                    TextButton(
                      onPressed: () => _load(),
                      child: Text(t('再読み込み', 'Reload')),
                    ),
                  ],
                ),
              ),
            ),
          if (!_loading && !_failed && _items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(t('登録されたサブIDはありません。', 'No sub IDs are registered.')),
            ),
          for (final row in _items)
            Card(
              key: ValueKey(row.id),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.companyName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(row.displayName),
                        IconButton(
                          tooltip: t('表示名を変更', 'Change display name'),
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _editAlias(row),
                        ),
                      ],
                    ),
                    if (row.recipientAlias != null)
                      Text('${t('発行元の名前', 'Issuer name')}: ${row.issuedName}'),
                    Text(
                      row.state == 'awaiting_approval'
                          ? t('会社の承認待ち', 'Waiting for company approval')
                          : row.state == 'active'
                          ? t('利用可能', 'Available')
                          : row.state == 'ended'
                          ? t('連携終了', 'Ended')
                          : row.state == 'paused'
                          ? t('一時停止', 'Paused')
                          : row.credentialsReady
                          ? t(
                              '認証設定済み・権限確認中',
                              'Credentials ready; verifying permissions',
                            )
                          : t('連携準備中', 'Preparing connection'),
                    ),
                    Text(
                      row.requestedAccess == 'company_selected'
                          ? t('カードごとの閲覧・編集設定', 'Card-specific read/edit access')
                          : row.fullAccessRequested
                          ? t(
                              '希望権限：フルアクセス',
                              'Requested access: full company support',
                            )
                          : t('希望権限：閲覧のみ', 'Requested access: read only'),
                    ),
                    if (row.companyApproved)
                      Text(t('発行会社の承認済み', 'Approved by issuing company')),
                    if (row.preparerApproved)
                      Text(
                        t(
                          '準備元管理者の承認済み',
                          'Approved by the preparing-company administrator',
                        ),
                      ),
                    if (row.canLogin)
                      FilledButton.icon(
                        icon: const Icon(Icons.login),
                        label: Text(t('会社を開く', 'Open company')),
                        onPressed: () => showDialog<bool>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => SupportLoginDialog146(
                            companyName: row.companyName,
                            onLogin: (password, current) =>
                                _repository!.login(row, password, current),
                          ),
                        ),
                      ),
                    if (row.linkState == 'approved' && row.state != 'ended')
                      TextButton(
                        onPressed: () => _leave(row),
                        child: Text(t('連携を解除', 'Disconnect')),
                      ),
                    if (row.canSetCredentials)
                      FilledButton(
                        onPressed: () async {
                          final result = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  SupportCredentialSetup143(sub: row),
                            ),
                          );
                          if (result == true && mounted) await _load();
                        },
                        child: Text(t('認証を設定', 'Set up credentials')),
                      ),
                    if (row.credentialsReady)
                      Text(
                        row.canLogin
                            ? t(
                                'この会社のサブID用パスワードでログインできます。',
                                'Sign in with this company sub ID password.',
                              )
                            : t(
                                '会社の承認と業務権限の確認を待っています。',
                                'Waiting for company approval and business access verification.',
                              ),
                      ),
                  ],
                ),
              ),
            ),
          if (_next != null && !_loading)
            TextButton(
              onPressed: () => _load(more: true),
              child: Text(t('さらに表示', 'Load more')),
            ),
        ],
      ),
    );
  }
}

import 'support_alias_dialog144.dart';
import 'support_credential_setup143.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import 'support_sub_id_repository142.dart';

class SupportSubIdPage142 extends StatefulWidget {
  const SupportSubIdPage142({super.key, this.repository});
  final SupportSubGateway142? repository;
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
          rows.map((x) => x.companyId).toSet().length != rows.length)
        throw StateError('Support list changed');
      setState(() {
        _items = rows;
        _next = page.nextAfter;
        _loading = false;
      });
    } catch (_) {
      if (mounted && generation == _generation)
        setState(() {
          _failed = true;
          _loading = false;
        });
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

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(t('サブID管理', 'Support sub IDs')),
        actions: [
          IconButton(
            tooltip: t('再読み込み', 'Reload'),
            onPressed: _loading ? null : () => _load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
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
                      row.state == 'ended'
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
                      row.fullAccessRequested
                          ? t(
                              '希望権限：フルアクセス',
                              'Requested access: full company support',
                            )
                          : t('希望権限：閲覧のみ', 'Requested access: read only'),
                    ),
                    if (row.preparerApproved)
                      Text(
                        t(
                          '準備元管理者の承認済み',
                          'Approved by the preparing-company administrator',
                        ),
                      ),
                    if (row.state == 'preparation_pending' &&
                        row.preparerApproved &&
                        !row.credentialsReady)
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
                        t(
                          '会社別の業務権限を確認しています。確認後にログインできます。',
                          'Company business permissions are being verified. Sign-in is available after verification.',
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

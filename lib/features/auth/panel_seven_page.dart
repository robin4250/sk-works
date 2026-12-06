import '../../international/language_controller.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'panel_seven_repository.dart';
import 'secondary_protected_page.dart';
import 'secondary_password_reset_page.dart';
import 'apple_account_link_card.dart';
import 'login_method_enrollment_card.dart';
import 'login_method_enrollment_repository.dart';

class PanelSevenPage extends StatefulWidget {
  const PanelSevenPage({super.key, required this.repository});
  final PanelSevenSource repository;

  @override
  State<PanelSevenPage> createState() => _PanelSevenPageState();
}

class _PanelSevenPageState extends State<PanelSevenPage>
    with WidgetsBindingObserver {
  StreamSubscription<AuthState>? _subscription;
  LoginMethodEnrollmentRepository? _enrollment;
  PanelSevenSnapshot? _snapshot;
  PanelSevenSnapshot? _primaryPasswordReceipt;
  bool _loading = true;
  bool _failed = false;
  int _generation = 0;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enrollment = LoginMethodEnrollmentRepository.maybeCreate();
    _subscription = widget.repository.changes.listen((event) {
      final receipt = _primaryPasswordReceipt;
      if (receipt != null &&
          (event.event == AuthChangeEvent.signedOut ||
              !widget.repository.isCurrent(receipt))) {
        setState(() => _primaryPasswordReceipt = null);
      }
      final snapshot = _snapshot;
      // Never use the event's session: a delayed logout event may carry B.
      if (_foreground &&
          (snapshot == null || !widget.repository.isCurrent(snapshot))) {
        _load();
      }
    });
    _load();
  }

  Future<void> _load() async {
    if (!_foreground || !mounted) return;
    final generation = ++_generation;
    setState(() {
      final receipt = _primaryPasswordReceipt;
      if (receipt != null && !widget.repository.isCurrent(receipt)) {
        _primaryPasswordReceipt = null;
      }
      _snapshot = null;
      _loading = true;
      _failed = false;
    });
    try {
      final snapshot = await widget.repository.load();
      if (!mounted || !_foreground || generation != _generation) return;
      if (!widget.repository.isCurrent(snapshot)) {
        throw StateError('session_changed');
      }
      setState(() {
        if (snapshot.primaryConfigured == false) {
          _primaryPasswordReceipt = null;
        }
        _snapshot = snapshot;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || !_foreground || generation != _generation) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _refreshRegistration() async {
    final generation = ++_generation;
    try {
      final snapshot = await widget.repository.load();
      if (!mounted ||
          !_foreground ||
          generation != _generation ||
          !widget.repository.isCurrent(snapshot)) {
        return;
      }
      setState(() {
        if (snapshot.primaryConfigured == false) {
          _primaryPasswordReceipt = null;
        }
        _snapshot = snapshot;
      });
    } catch (_) {
      // Keep the operation receipt visible; explicit reload remains available.
    }
  }

  void _recordPrimaryPasswordSave() {
    final snapshot = _snapshot;
    if (!mounted ||
        !_foreground ||
        snapshot == null ||
        !widget.repository.isCurrent(snapshot)) {
      return;
    }
    setState(() => _primaryPasswordReceipt = snapshot);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Apple’s system sheet briefly makes Flutter inactive. Keep the account
    // card mounted so it can receive the result when the sheet closes.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _foreground = false;
      _generation++;
      setState(() {
        _snapshot = null;
        _loading = true;
      });
    } else if (state == AppLifecycleState.resumed && !_foreground) {
      _foreground = true;
      _load();
    }
  }

  @override
  void dispose() {
    _generation++;
    _subscription?.cancel();
    _enrollment?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _primaryPasswordText(PanelSevenSnapshot snapshot) {
    if (snapshot.primaryConfigured == true) {
      return SkoLanguageController.tr('設定済み');
    }
    final receipt = _primaryPasswordReceipt;
    if (receipt != null &&
        widget.repository.isCurrent(receipt) &&
        receipt.actorId == snapshot.actorId) {
      return SkoLanguageController.tr('このログイン中に保存済み。登録状態は確認できません。');
    }
    return SkoLanguageController.tr(
      snapshot.primaryConfigured == false ? '未設定' : '確認できません（未設定とは限りません）',
    );
  }

  void _help() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(SkoLanguageController.tr("アカウント設定について")),
        content: SingleChildScrollView(
          child: Text(
            SkoLanguageController.tr(
              '第一パスワードはログイン用、第二パスワードは重要情報用です。\n'
              'メールでログインする場合は、確認済みメールと第一パスワードを使います。\n'
              '生体認証は端末内の本人確認です。Apple・Google連携とは別です。\n'
              '「確認できません」は未設定を意味しません。\n'
              'このログイン中の保存確認は、次回起動時の登録状態を示しません。\n'
              '第二パスワードの表示は、マスター管理の権限や専用パスワードの設定状況を示しません。',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(SkoLanguageController.tr("閉じる")),
          ),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(
      SkoLanguageController.tr(title),
      style: Theme.of(context).textTheme.titleMedium,
    ),
  );

  Widget _item(
    String title,
    String detail, {
    String? keyName,
    required IconData icon,
    VoidCallback? onTap,
  }) => Card(
    child: ListTile(
      key: keyName == null ? null : ValueKey(keyName),
      leading: Icon(icon),
      onTap: onTap,
      trailing: onTap == null ? null : const Icon(Icons.chevron_right),
      title: Text(SkoLanguageController.tr(title)),
      subtitle: Text(SkoLanguageController.tr(detail)),
    ),
  );

  String _provider(String provider) => switch (provider) {
    'google' => 'Google',
    'apple' => 'Apple',
    'phone' => SkoLanguageController.tr('電話番号'),
    'email' => SkoLanguageController.tr('メールアドレス'),
    _ => SkoLanguageController.tr('その他の連携方法'),
  };

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final snapshot = _snapshot;
    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr("アカウント設定")),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("使い方"),
            onPressed: _help,
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed || snapshot == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(SkoLanguageController.tr("本人のアカウント情報を確認できませんでした。")),
                  TextButton(
                    onPressed: _load,
                    child: Text(SkoLanguageController.tr("再読み込み")),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _section('ログイン情報'),
                _item(
                  'ログイン用の電話番号',
                  snapshot.phone?.isNotEmpty == true
                      ? '${snapshot.phone}\n${SkoLanguageController.tr(snapshot.phoneConfirmed ? "登録確認済み" : "未確認")}'
                      : '未登録',
                  icon: Icons.phone_outlined,
                  keyName: 'account-phone',
                ),
                _item(
                  'メールアドレス',
                  snapshot.email?.isNotEmpty == true
                      ? '${snapshot.email}\n${SkoLanguageController.tr(snapshot.emailConfirmed ? "登録確認済み" : "未確認")}'
                      : '未登録',
                  icon: Icons.mail_outline,
                ),
                _item(
                  '連携済みのログイン方法',
                  snapshot.providers.isEmpty
                      ? '確認できません'
                      : snapshot.providers
                            .where((p) => p != 'phone' && p != 'email')
                            .isEmpty
                      ? '未連携'
                      : snapshot.providers
                            .where((p) => p != 'phone' && p != 'email')
                            .map(_provider)
                            .join(SkoLanguageController.isEnglish ? ', ' : '・'),
                  icon: Icons.link,
                  keyName: 'account-providers',
                ),
                _section('パスワードと本人確認'),
                _item(
                  '第一パスワード（ログイン用）',
                  _primaryPasswordText(snapshot),
                  icon: Icons.password,
                  keyName: 'account-primary-password',
                ),
                _item(
                  '第二パスワード（重要情報用）',
                  snapshot.secondaryConfigured == null
                      ? '確認できません'
                      : snapshot.secondaryConfigured!
                      ? '設定済み'
                      : '未設定',
                  icon: Icons.lock_outline,
                  keyName: 'account-secondary-password',
                  onTap: snapshot.secondaryConfigured == null
                      ? null
                      : () async {
                          final route = snapshot.secondaryConfigured!
                              ? SecondaryPasswordResetPage(
                                  biometricAvailable:
                                      snapshot.biometricAvailable == true,
                                )
                              : SecondaryProtectedPage(
                                  title: '第二パスワードを設定',
                                  child: Center(
                                    child: Text(
                                      SkoLanguageController.tr(
                                        "第二パスワードを設定しました。",
                                      ),
                                    ),
                                  ),
                                );
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute(builder: (_) => route),
                          );
                          if (mounted) await _load();
                        },
                ),
                _item(
                  '生体認証',
                  snapshot.biometricAvailable == null ||
                          snapshot.biometricEnabled == null
                      ? '確認できません'
                      : !snapshot.biometricAvailable!
                      ? 'この端末では利用できません'
                      : snapshot.biometricEnabled!
                      ? '設定済み（この端末）'
                      : '未設定',
                  icon: Icons.fingerprint,
                  keyName: 'panel-seven-biometric',
                ),
                LoginMethodEnrollmentCard(
                  source: _enrollment,
                  compact: true,
                  onChanged: _refreshRegistration,
                  onPrimaryPasswordSaved: _recordPrimaryPasswordSave,
                ),
                AppleAccountLinkCard(
                  onLinked: _refreshRegistration,
                  hideUnavailable: true,
                ),
                TextButton(
                  onPressed: _load,
                  child: Text(SkoLanguageController.tr("最新の状態を確認")),
                ),
              ],
            ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../international/language_controller.dart';

class SupportLoginDialog146 extends StatefulWidget {
  const SupportLoginDialog146({
    super.key,
    required this.companyName,
    required this.onLogin,
  });
  final String companyName;
  final Future<void> Function(String password, bool Function() isCurrent)
  onLogin;
  @override
  State<SupportLoginDialog146> createState() => _SupportLoginDialog146State();
}

class _SupportLoginDialog146State extends State<SupportLoginDialog146> {
  final _password = TextEditingController();
  bool _busy = false, _failed = false, _obscure = true;
  String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void dispose() {
    _password.clear();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy || _password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.onLogin(_password.text, () => mounted && _busy);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _busy = false;
        });
      }
    } finally {
      if (mounted) _password.clear();
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.companyName),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            t(
              '認証設定で決めた、この会社専用の12文字以上のパスワードを入力してください。本IDのログイン用・第2パスワードとは別です。本IDに戻る際は、再度ログインしてください。',
              'Enter the company-specific password of at least 12 characters that you chose during credential setup. It is separate from your main sign-in and secondary passwords. Sign in again to return to your main ID.',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: _obscure,
            enabled: !_busy,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: t('サブIDのパスワード（12文字以上で設定したもの）', 'Sub ID password (set with 12+ characters)'),
              suffixIcon: IconButton(
                tooltip: _obscure
                    ? t('パスワードを表示', 'Show password')
                    : t('パスワードを隠す', 'Hide password'),
                onPressed: _busy
                    ? null
                    : () => setState(() => _obscure = !_obscure),
                icon: Icon(_obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
              ),
            ),
            onSubmitted: (_) => _login(),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_failed)
            Text(
              t(
                'ログインできませんでした。パスワードと連携状態を確認してください。',
                'Could not sign in. Check the password and support connection.',
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        child: Text(t('キャンセル', 'Cancel')),
      ),
      FilledButton(
        onPressed: _busy ? null : _login,
        child: Text(t('会社を開く', 'Open company')),
      ),
    ],
  );
}

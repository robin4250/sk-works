import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import '../shared/trade_document_form_session.dart';
import 'support_sub_id_repository142.dart';

class SupportCredentialSetup143 extends StatefulWidget {
  const SupportCredentialSetup143({super.key, required this.sub});
  final SupportSubId142 sub;
  @override
  State<SupportCredentialSetup143> createState() =>
      _SupportCredentialSetup143State();
}

class _SupportCredentialSetup143State extends State<SupportCredentialSetup143> {
  final _main = TextEditingController(),
      _secondary = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController();
  final _visible = <TextEditingController>{};
  bool _busy = false;
  String? _error;
  String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void dispose() {
    _main.clear();
    _secondary.clear();
    _password.clear();
    _confirm.clear();
    _main.dispose();
    _secondary.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_password.text.length < 12 ||
        _password.text != _confirm.text ||
        _main.text.isEmpty ||
        _secondary.text.isEmpty) {
      setState(
        () => _error = t(
          'すべての項目を入力し、12文字以上の新しいパスワードを確認してください。',
          'Complete all fields and confirm a new password of at least 12 characters.',
        ),
      );
      return;
    }
    if (_password.text == _main.text || _password.text == _secondary.text) {
      setState(
        () => _error = t(
          '本ID・第2パスワードとは別のパスワードを設定してください。',
          'Use a password different from your main and secondary passwords.',
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final client = SupabaseBackend.client;
    final actor = client.auth.currentUser?.id;
    final lease = TradeDocumentFormSession(client);
    try {
      await lease.ready();
      final token = client.auth.currentSession?.accessToken;
      if (actor == null || token == null) throw StateError('Sign-in required');
      final response = await client.functions.invoke(
        'support-sub-enrollment143',
        headers: {'Authorization': 'Bearer $token'},
        body: {
          'sub_id': widget.sub.id,
          'main_password': _main.text,
          'secondary_password': _secondary.text,
          'new_password': _password.text,
        },
      );
      await lease.ready();
      final data = response.data;
      if (client.auth.currentUser?.id != actor ||
          data is! Map ||
          data['protocol'] != 'sko-support-enrollment-v1' ||
          data['actor_id'] != actor ||
          data['sub_id'] != widget.sub.id ||
          data['company_id'] != widget.sub.companyId ||
          data['credential_state'] != 'ready' ||
          data['access_effective'] != false) {
        throw StateError('Setup not verified');
      }
      _main.clear();
      _secondary.clear();
      _password.clear();
      _confirm.clear();
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            '認証設定を確認できませんでした。入力内容とログイン状態を確認してください。すでに送信した場合は一覧を再読み込みしてください。',
            'Could not verify credential setup. Check your credentials and sign-in. Reload the list if already submitted.',
          ),
        );
      }
    } finally {
      lease.dispose();
      _visible.clear();
      _main.clear();
      _secondary.clear();
      _password.clear();
      _confirm.clear();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t('サブIDの認証設定', 'Set up sub-ID credentials')),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.sub.companyName,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(widget.sub.displayName),
            const SizedBox(height: 16),
            Text(
              t(
                '本IDへの紐付けを確認し、この会社専用のパスワードを設定します。代表者用の登録コードは使用しません。',
                'Confirm the link to your main ID and set a separate password for this company. The representative registration code remains unused.',
              ),
            ),
            const SizedBox(height: 16),
            for (final field in [
              (_main, t('本IDの現在のパスワード', 'Current main-ID password')),
              (_secondary, t('本IDの第2パスワード', 'Main-ID secondary password')),
              (
                _password,
                t(
                  'この会社用の新しいパスワード（12文字以上）',
                  'New company-sub password (12+ characters)',
                ),
              ),
              (_confirm, t('新しいパスワード（確認）', 'Confirm new password')),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TextField(
                  controller: field.$1,
                  enabled: !_busy,
                  obscureText: !_visible.contains(field.$1),
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: field.$2,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: _visible.contains(field.$1)
                          ? t('パスワードを隠す', 'Hide password')
                          : t('パスワードを表示', 'Show password'),
                      onPressed: _busy ? null : () => setState(() {
                        if (!_visible.add(field.$1)) _visible.remove(field.$1);
                      }),
                      icon: Icon(_visible.contains(field.$1)
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                ),
              ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(
                _busy
                    ? t('設定中…', 'Setting up…')
                    : t('紐付けを承認して認証を設定', 'Approve link and set credentials'),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t(
                '業務権限の確認が完了すると、サブID管理からこの会社へログインできます。',
                'After business permissions are verified, you can sign in to this company from sub-ID management.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

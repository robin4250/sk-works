import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../international/language_controller.dart';
import '../../international/language_switcher.dart';
import 'secure_onboarding_repository.dart';
import 'first_access_policy131.dart';

class InvitedFirstAccessPage131 extends StatefulWidget {
  const InvitedFirstAccessPage131({
    super.key,
    required this.onAuthenticated,
    required this.onExistingUser,
    this.repository,
    this.initialCode,
    this.onTradeInvitation,
  });
  final VoidCallback onAuthenticated;
  final VoidCallback onExistingUser;
  final SecureOnboardingRepository? repository;
  final String? initialCode;
  final void Function(String code, String kind)? onTradeInvitation;
  @override
  State<InvitedFirstAccessPage131> createState() =>
      _InvitedFirstAccessPage131State();
}

class _InvitedFirstAccessPage131State extends State<InvitedFirstAccessPage131> {
  final _code = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void initState() {
    super.initState();
    _code.text = widget.initialCode ?? '';
  }

  @override
  void dispose() {
    _code.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final value = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || _busy || value?.text == null) return;
    setState(() {
      _code.text = extractFirstAccessCode131(value!.text!);
      _error = null;
    });
  }

  Future<void> _submit() async {
    final code = extractFirstAccessCode131(_code.text);
    final credential = classifyFirstAccess131(code);
    if (credential == FirstAccessCredential131.unavailable) {
      setState(
        () => _error = t(
          '招待した方から届いたコードを貼り付けてください。案内番号では登録できません。',
          'Paste the code from your inviter. A guide number cannot be used to register.',
        ),
      );
      return;
    }
    if (!SecureOnboardingRepository.isSupportedJapaneseMobileValue(
      _phone.text,
    )) {
      setState(
        () => _error = t(
          '招待を受けた携帯電話番号を入力してください。',
          'Enter the mobile number that received the invitation.',
        ),
      );
      return;
    }
    final password = _password.text;
    if (password.length < 8 || password.startsWith('SKO-B-')) {
      setState(
        () => _error = t(
          '今後使うパスワードを8文字以上で決めてください。',
          'Choose a password of at least 8 characters for future sign-ins.',
        ),
      );
      return;
    }
    final repository =
        widget.repository ?? SecureOnboardingRepository.maybeCreate();
    if (repository == null) {
      setState(
        () => _error = t(
          '接続を確認して、もう一度お試しください。',
          'Check your connection and try again.',
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.prepareInvitationRegistration131(
        phone: _phone.text,
        code: code,
        password: password,
      );
      await FirstAccessPresentation131.remember();
      if (mounted) widget.onAuthenticated();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            '登録準備を送信できませんでした。コード・電話番号・有効期限を確認してください。登録済みなら現在のパスワードを使うか、下のログインへ進んでください。',
            'Registration could not be submitted. Check your code, phone number and expiry. Existing users can use their current password or sign in below.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(t('SKOを使い始める', 'Get started with SKO')),
        bottom: skoLanguageAppBarBottom(context),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      t('コピーしたコードを貼り付けてください。', 'Paste the code you copied.'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const ValueKey('first-access-code'),
                      controller: _code,
                      enabled: !_busy,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: t('コードを貼り付け', 'Paste code'),
                        suffixIcon: IconButton(
                          key: const ValueKey('first-access-paste'),
                          tooltip: t('貼り付け', 'Paste'),
                          onPressed: _busy ? null : _paste,
                          icon: const Icon(Icons.content_paste),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const ValueKey('first-access-phone'),
                      controller: _phone,
                      enabled: !_busy,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: InputDecoration(
                        labelText: t('電話番号', 'Phone number'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const ValueKey('first-access-password'),
                      controller: _password,
                      enabled: !_busy,
                      obscureText: _obscure,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: t('今後使うパスワード', 'Your new password'),
                        helperText: t(
                          '8文字以上。登録済みなら現在のパスワード',
                          'At least 8 characters. Existing users: current password',
                        ),
                        helperMaxLines: 2,
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          tooltip: t('パスワードの表示を切り替え', 'Show or hide password'),
                          icon: Icon(
                            _obscure ? Icons.visibility : Icons.visibility_off,
                          ),
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const ValueKey('first-access-submit'),
                      onPressed: _busy ? null : _submit,
                      child: Text(
                        _busy
                            ? t('確認中…', 'Checking…')
                            : t('登録準備を送信', 'Submit registration'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      key: const ValueKey('first-access-existing'),
                      onPressed: _busy ? null : widget.onExistingUser,
                      child: Text(
                        t(
                          '登録済み・入れ直した方はログイン',
                          'Already registered or reinstalled? Sign in',
                        ),
                      ),
                    ),
                    ExpansionTile(
                      title: Text(t('コードがない場合', 'No code?')),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            t(
                              '招待した方にコードを送ってもらってください。登録済みの方はログインできます。',
                              'Ask your inviter to send your code. Existing users can sign in.',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

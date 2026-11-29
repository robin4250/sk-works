import '../../branding/company_logo_text113.dart';
import '../../international/language_switcher.dart';
import '../../international/language_controller.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../branding/product_brand.dart';
import 'auth_error_message.dart';
import 'employee_invite_scanner_page.dart';
import 'employee_bootstrap_identity.dart';
import 'registered_apple_login.dart';
import 'secure_onboarding_repository.dart';
import 'existing_google_login.dart';
import 'invitation_flow_header.dart';
import 'employee_registration_continuation_hint.dart';

enum SecureAuthEntry { signIn, administratorRegistration, employeeRegistration }

class SecureAuthPage extends StatefulWidget {
  const SecureAuthPage({
    super.key,
    required this.onAuthenticated,
    this.repository,
    this.googleLogin,
    this.companyInvitationCode,
    this.employeeInvitationOnly = false,
    this.entry = SecureAuthEntry.signIn,
  });

  final VoidCallback onAuthenticated;
  final SecureOnboardingRepository? repository;
  final ExistingGoogleLogin? googleLogin;
  final String? companyInvitationCode;
  final bool employeeInvitationOnly;
  final SecureAuthEntry entry;

  @override
  State<SecureAuthPage> createState() => _SecureAuthPageState();
}

class _SecureAuthPageState extends State<SecureAuthPage>
    with WidgetsBindingObserver {
  bool get _isEmployeeEntry =>
      widget.employeeInvitationOnly ||
      widget.entry == SecureAuthEntry.employeeRegistration;
  bool get _isFirstTimeForm => _registerMode || _isEmployeeEntry;
  bool _completionNotified = false;

  void _notifyAuthenticated() {
    if (!mounted || _completionNotified) return;
    _completionNotified = true;
    widget.onAuthenticated();
  }

  Future<void> _openInitialRegistration() async {
    if (_busy || _googlePending || _isFirstTimeForm || _passwordResetMode)
      return;
    final navigator = Navigator.of(context);
    final origin = ModalRoute.of(context);
    final invitation = SkoInvitationFlowScope.maybeOf(context);
    final choice = InitialRegistrationChoicePage(
      repository: _repository,
      onAuthenticated: () {
        if (!mounted || _completionNotified) return;
        navigator.popUntil((route) => route == origin);
        _notifyAuthenticated();
      },
    );
    await navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => invitation?.wrapRoute(choice) ?? choice,
      ),
    );
  }

  bool get _canUseGoogle =>
      widget.googleLogin != null || ExistingGoogleLogin.supportedPlatform;

  String get _primaryRecoveryMessage {
    final googleGuidance = _canUseGoogle
        ? SkoLanguageController.tr(
            'Googleでログインできる方は「通常ログインへ戻る」からログインし、アカウント設定で第一パスワードを設定・変更できます。',
          )
        : SkoLanguageController.tr(
            'この環境ではGoogleログインは利用できません。Googleでログインしていた方は、対応する登録済み端末のSKOでアカウント設定を確認してください。',
          );
    return [
      SkoLanguageController.tr('本パスワードはログイン用で、第2パスワードとは別です。'),
      SkoLanguageController.tr('Face IDによる第2パスワードの再設定では、本パスワードは変わりません。'),
      googleGuidance,
      SkoLanguageController.tr(
        '登録済みの電話番号または確認済みメールと、保存した本パスワードを使います。Google用のパスワードとは別です。',
      ),
      SkoLanguageController.tr('この画面からの再設定・SMS復旧は利用できません。'),
    ].join('\n');
  }

  ExistingGoogleLogin? _google;
  StreamSubscription<AuthState>? _googleSubscription;
  int _googleGeneration = 0;
  bool _googlePending = false;
  bool _googleIsApple = false;
  bool _googleChecking = false;
  Session? _googleResult;

  @override
  void initState() {
    super.initState();
    _registerMode =
        widget.companyInvitationCode != null ||
        widget.entry == SecureAuthEntry.administratorRegistration;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Observe this route, without adding a global auth/navigation listener.
    // A route can become current again without an OS lifecycle transition.
    final isCurrent = ModalRoute.of(context)?.isCurrent == true;
    if (isCurrent && _googlePending) {
      final generation = _googleGeneration;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && generation == _googleGeneration) _completeGoogle();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _completeGoogle();
  }

  void _cancelGoogle() {
    _googleGeneration++;
    _googleSubscription?.cancel();
    _googleSubscription = null;
    _googleResult = null;
    _googleChecking = false;
    _googlePending = false;
  }

  Future<void> _startApple() async {
    if (_busy || _googlePending) return;
    if (RegisteredAppleLogin.usesAndroidOAuth) {
      await _startGoogle(provider: OAuthProvider.apple);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await RegisteredAppleLogin.signIn(
        isCurrent: () => mounted && ModalRoute.of(context)?.isCurrent == true,
      );
      if (mounted) _notifyAuthenticated();
    } on AppleRegistrationProbeResult catch (result) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: CompanyLogoText113(SkoLanguageController.tr("Apple認証の検証結果")),
          content: CompanyLogoText113(SkoLanguageController.tr(result.message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: CompanyLogoText113(SkoLanguageController.tr("閉じる")),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _message = '連携済みのAppleアカウントでログインできませんでした。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startGoogle({
    OAuthProvider provider = OAuthProvider.google,
  }) async {
    if (_busy || _googlePending) return;
    final google = provider == OAuthProvider.google
        ? widget.googleLogin ?? ExistingGoogleLogin.maybeCreate()
        : ExistingGoogleLogin.maybeCreate(provider: provider);
    if (google == null) return;
    if (google.currentSession != null) {
      setState(
        () => _message = 'ログイン状態が残っています。会社登録を確認できない場合は、新規登録をせずサポートへ確認してください。',
      );
      return;
    }
    _google = google;
    _googleIsApple = provider == OAuthProvider.apple;
    final generation = ++_googleGeneration;
    _password.clear();
    _passwordConfirm.clear();
    setState(() {
      _googlePending = true;
      _message = null;
    });
    _googleSubscription = google.changes.listen(
      (event) {
        if (!mounted || generation != _googleGeneration || !_googlePending)
          return;
        if (event.event == AuthChangeEvent.signedOut) {
          setState(_cancelGoogle);
          return;
        }
        if (event.event != AuthChangeEvent.signedIn || event.session == null)
          return;
        _googleResult = event.session;
        _completeGoogle();
      },
      onError: (Object _) {
        if (!mounted || generation != _googleGeneration) return;
        setState(() {
          _cancelGoogle();
          _message = _googleIsApple
              ? 'Appleログインを完了できませんでした。もう一度お試しください。'
              : 'Googleログインを完了できませんでした。もう一度お試しください。';
        });
      },
    );
    try {
      final launched = await google.launch();
      if (!mounted || generation != _googleGeneration) return;
      if (!launched) {
        setState(() {
          _cancelGoogle();
          _message = _googleIsApple
              ? 'Appleログインを開けませんでした。'
              : 'Googleログインを開けませんでした。';
        });
      }
      // Browser launch is not authentication. Only the SDK signedIn event may complete.
    } catch (_) {
      if (!mounted || generation != _googleGeneration) return;
      setState(() {
        _cancelGoogle();
        _message = _googleIsApple
            ? 'Appleログインを開けませんでした。'
            : 'Googleログインを開けませんでした。';
      });
    }
  }

  Future<void> _completeGoogle() async {
    final google = _google;
    final session = _googleResult;
    if (!mounted ||
        !_googlePending ||
        _googleChecking ||
        google == null ||
        session == null)
      return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final generation = _googleGeneration;
    _googleChecking = true;
    try {
      final permitted = await google.hasExistingMembership(session);
      if (!mounted || generation != _googleGeneration || !_googlePending)
        return;
      final current = google.currentSession;
      if (current?.user.id != session.user.id ||
          current?.accessToken != session.accessToken) {
        setState(() {
          _cancelGoogle();
          _message = 'ログイン状態が変わりました。もう一度確認してください。';
        });
        return;
      }
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          ModalRoute.of(context)?.isCurrent != true) {
        _googleChecking = false;
        return;
      }
      if (!permitted) {
        setState(() {
          _cancelGoogle();
          _message = _googleIsApple
              ? 'このアカウントの既存の会社登録を確認できません。連携済みのAppleアカウントか確認してください。'
              : 'このアカウントの既存の会社登録を確認できません。登録済みのGoogleアカウントか確認してください。';
        });
        return;
      }
      _cancelGoogle();
      _notifyAuthenticated();
    } catch (_) {
      if (!mounted || generation != _googleGeneration) return;
      setState(() {
        _cancelGoogle();
        _message = '既存の会社登録を確認できませんでした。ログイン状態は残る場合があります。新規登録をせず、サポートへ確認してください。';
      });
    }
  }

  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirm = TextEditingController();
  final _registrationApproval = TextEditingController();

  bool _registerMode = false;
  bool _emailLogin = false;
  String? _scannedInviteId;
  final _loginPhoneField = GlobalKey();
  bool _employeePasswordPasted = false;
  bool _passwordResetMode = false;
  bool _busy = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _message;

  SecureOnboardingRepository? get _repository =>
      widget.repository ?? SecureOnboardingRepository.maybeCreate();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelGoogle();
    _phone.dispose();
    _password.dispose();
    _passwordConfirm.dispose();
    _registrationApproval.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_passwordResetMode) return;
    final repository = _repository;
    if (repository == null || _googlePending) return;

    if (_emailLogin &&
        !SecureOnboardingRepository.isSupportedEmailValue(_phone.text)) {
      setState(() => _message = '登録済みのメールアドレスを入力してください。');
      return;
    }
    if (!_emailLogin &&
        !SecureOnboardingRepository.isSupportedJapaneseMobileValue(
          _phone.text,
        )) {
      setState(() => _message = '070 / 080 / 090から始まる携帯電話番号を入力してください。');
      return;
    }

    if (_password.text.length < 8) {
      setState(() => _message = '8文字以上のパスワードを入力してください。');
      return;
    }

    if (_registerMode && _password.text != _passwordConfirm.text) {
      setState(() => _message = '確認用パスワードが一致していません。');
      return;
    }

    if (_registerMode && _password.text.startsWith('SKO-B-')) {
      setState(() => _message = '従業員の初回パスワードは、ログインから入力してください。');
      return;
    }

    final approvalCode =
        widget.companyInvitationCode ??
        _registrationApproval.text.trim().toLowerCase();
    if (_registerMode && !RegExp(r'^[a-f0-9]{48}$').hasMatch(approvalCode)) {
      setState(() => _message = 'SKO管理者から届いた登録承認コードを入力してください。');
      return;
    }
    await _run(() async {
      if (_registerMode) {
        await repository.registerApprovedPhone(
          phone: _phone.text,
          password: _password.text,
          approvalCode: approvalCode,
        );
        if (!mounted) return;
        _registrationApproval.clear();
        await repository.signInWithPhone(
          phone: _phone.text,
          password: _password.text,
        );
        if (mounted) _notifyAuthenticated();
      } else if (_emailLogin) {
        await repository.signInWithEmail(
          email: _phone.text,
          password: _password.text,
        );
        if (!mounted) return;
        _notifyAuthenticated();
      } else {
        await repository.signInWithPhone(
          phone: _phone.text,
          password: _password.text,
          employeeInviteId: _scannedInviteId,
        );
        _notifyAuthenticated();
      }
    });
  }

  Future<void> _pasteEmployeePassword() async {
    ClipboardData? data;
    try {
      data = await Clipboard.getData(Clipboard.kTextPlain);
    } catch (_) {}
    if (!mounted || _busy || _registerMode || _passwordResetMode) return;
    final password = data?.text?.trim() ?? '';
    if (password.isEmpty ||
        password.contains(RegExp(r'\s')) ||
        password.length > 72) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.tr(
              "招待メッセージからパスワードだけをコピーするか、パスワード欄を長押しして貼り付けてください。",
            ),
          ),
        ),
      );
      return;
    }
    setState(() {
      if (_emailLogin) _phone.clear();
      _emailLogin = false;
      _scannedInviteId = null;
      _password.text = password;
      _employeePasswordPasted = true;
      _message = null;
    });
    final field = _loginPhoneField.currentContext;
    if (field != null && field.mounted) {
      await Scrollable.ensureVisible(
        field,
        duration: const Duration(milliseconds: 250),
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: CompanyLogoText113(
          SkoLanguageController.tr("貼り付けました。電話番号を確認して「④ ログイン」を押してください。"),
        ),
      ),
    );
  }

  Future<void> _scanEmployeeInvite() async {
    final invitation = SkoInvitationFlowScope.maybeOf(context);
    const scanner = EmployeeInviteScannerPage();
    final credentials = await Navigator.of(context)
        .push<EmployeeInviteCredentials>(
          MaterialPageRoute(
            builder: (_) => invitation?.wrapRoute(scanner) ?? scanner,
          ),
        );
    if (credentials == null || !mounted) return;

    setState(() {
      _registerMode = false;
      _emailLogin = false;
      _passwordResetMode = false;
      _employeePasswordPasted = false;
      _scannedInviteId = credentials.inviteId;
      _phone.text = credentials.phone;
      _password.text = credentials.password;
      _passwordConfirm.clear();
      _message = '従業員登録QRを読み取りました。「ログイン」を押してください。';
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(
        () => _message = friendlyAuthErrorSource(
          error.message,
          emailLogin: _emailLogin,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = '処理に失敗しました: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_isEmployeeEntry) {
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const CompanyLogoText113(ProductBrand.displayName),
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
                    key: const ValueKey('employee-direct-login'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: _loginPhoneField,
                        controller: _phone,
                        enabled: !_busy,
                        keyboardType: TextInputType.phone,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('電話番号'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _password,
                        enabled: !_busy,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _busy ? null : _submit(),
                        decoration: InputDecoration(
                          labelText:
                              employeeRegistrationContinuationHint(
                                Uri.base,
                                verifiedEmployeeGuide:
                                    widget.employeeInvitationOnly,
                              )
                              ? (SkoLanguageController.isEnglish
                                    ? 'Your password'
                                    : '設定済みパスワード')
                              : SkoLanguageController.tr('初回ログインパスワード'),
                        ),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 12),
                        CompanyLogoText113(
                          SkoLanguageController.tr(_message!),
                          semanticsLabel: SkoLanguageController.tr(_message!),
                          style: TextStyle(color: scheme.error),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 54,
                        child: FilledButton(
                          key: const ValueKey('employee-direct-login-submit'),
                          onPressed: _busy ? null : _submit,
                          child: _busy
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : CompanyLogoText113(SkoLanguageController.tr('ログイン')),
                        ),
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

    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),

        toolbarHeight: 72,
        centerTitle: SkoLanguageControlScope.provided(context),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        title: const CompanyLogoText113(
          ProductBrand.displayName,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CompanyLogoText113(
                        _passwordResetMode
                            ? SkoLanguageController.tr("ログイン用パスワードを忘れた場合")
                            : _registerMode
                            ? SkoLanguageController.tr("管理者の初回登録")
                            : _isEmployeeEntry
                            ? SkoLanguageController.tr("従業員の初回ログイン")
                            : SkoLanguageController.tr("ログイン"),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      CompanyLogoText113(
                        _passwordResetMode
                            ? _primaryRecoveryMessage
                            : _registerMode
                            ? SkoLanguageController.tr(
                                "携帯電話番号と、SKO管理者から届いた登録承認コードで登録します。",
                              )
                            : _isEmployeeEntry
                            ? SkoLanguageController.tr(
                                "届いたSMSの電話番号と初回パスワードを使います。",
                              )
                            : SkoLanguageController.tr(
                                "登録済みの方法でログインしてください。初めて使う方は下の初回登録へ進んでください。",
                              ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (!_isEmployeeEntry &&
                          _canUseGoogle &&
                          !_registerMode &&
                          !_passwordResetMode) ...[
                        const SizedBox(height: 16),
                        OutlinedButton(
                          key: const ValueKey('login-method-google'),
                          onPressed: _busy || _googlePending
                              ? null
                              : _startGoogle,
                          child: CompanyLogoText113(
                            SkoLanguageController.tr("登録済みのGoogleでログイン"),
                          ),
                        ),
                        CompanyLogoText113(
                          SkoLanguageController.tr(
                            "SKOで使用していたGoogleアカウントを選んでください。別のアカウントを選ぶと新規登録される場合があります。",
                          ),
                        ),
                      ],
                      if (!_isEmployeeEntry &&
                          !_registerMode &&
                          !_passwordResetMode) ...[
                        const SizedBox(height: 12),
                        OutlinedButton(
                          key: const ValueKey('login-method-apple'),
                          onPressed:
                              _busy ||
                                  _googlePending ||
                                  !RegisteredAppleLogin.available
                              ? null
                              : _startApple,
                          child: CompanyLogoText113(
                            RegisteredAppleLogin.available
                                ? (RegisteredAppleLogin.registrationProbe
                                      ? SkoLanguageController.tr(
                                          "未連携Appleの登録拒否を検証",
                                        )
                                      : SkoLanguageController.tr(
                                          "登録済みのAppleでログイン",
                                        ))
                                : SkoLanguageController.tr("Appleでログイン（準備中）"),
                          ),
                        ),
                      ],
                      if (_googlePending) ...[
                        CompanyLogoText113(
                          SkoLanguageController.tr(
                            _googleIsApple
                                ? "Appleでの認証完了を待っています。"
                                : "Googleでの認証完了を待っています。",
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            _cancelGoogle();
                            _message = '画面での待機を中止しました。開いているGoogle認証画面も閉じてください。';
                          }),
                          child: CompanyLogoText113(
                            SkoLanguageController.tr(
                              _googleIsApple ? "Appleログインを中止" : "Googleログインを中止",
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (!_isEmployeeEntry &&
                          !_registerMode &&
                          !_passwordResetMode) ...[
                        CompanyLogoText113(
                          _emailLogin
                              ? SkoLanguageController.tr("メールアドレスでログイン")
                              : SkoLanguageController.tr("電話番号でログイン"),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        for (final useEmail in [false, true])
                          OutlinedButton.icon(
                            key: ValueKey(
                              useEmail
                                  ? 'login-method-email'
                                  : 'login-method-phone',
                            ),
                            icon: Icon(
                              useEmail
                                  ? Icons.email_outlined
                                  : Icons.phone_iphone_outlined,
                            ),
                            onPressed: _busy || _googlePending
                                ? null
                                : () {
                                    if (_emailLogin == useEmail) return;
                                    setState(() {
                                      _emailLogin = useEmail;
                                      _scannedInviteId = null;
                                      _phone.clear();
                                      _password.clear();
                                      _passwordConfirm.clear();
                                      _message = null;
                                    });
                                  },
                            label: CompanyLogoText113(
                              useEmail
                                  ? SkoLanguageController.tr("登録済みのメールでログインする")
                                  : SkoLanguageController.tr("電話番号でログインする"),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        if (_emailLogin) ...[
                          CompanyLogoText113(
                            SkoLanguageController.tr(
                              "確認済みメールと、SKOに保存した第一パスワードでログインします。電話番号の登録は不要です。",
                            ),
                          ),
                          ExpansionTile(
                            title: CompanyLogoText113(
                              SkoLanguageController.tr("？ メールでログインするには"),
                            ),
                            children: [
                              Padding(
                                padding: EdgeInsets.all(8),
                                child: CompanyLogoText113(
                                  SkoLanguageController.tr(
                                    "Googleで使っている同じSKOアカウントでも、アカウント設定の「第一パスワードを設定・変更」で保存すれば、確認済みメールでログインできます。Google用のパスワードとは別です。現在ログイン中ならログアウトせずに設定できます。次回のログインで「登録済みのメールでログインする」を選びます。メールが未確認の場合は、先にメールの所有確認が必要です。",
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                      ],
                      if (!_passwordResetMode) ...[
                        TextField(
                          key: _loginPhoneField,
                          controller: _phone,
                          onChanged: (_) => _scannedInviteId = null,
                          keyboardType: _emailLogin
                              ? TextInputType.emailAddress
                              : TextInputType.phone,
                          autofillHints: _emailLogin
                              ? const [AutofillHints.email]
                              : const [AutofillHints.telephoneNumber],
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: _emailLogin
                                ? SkoLanguageController.tr("登録済みメールアドレス")
                                : SkoLanguageController.tr("携帯電話番号（ID）"),
                            hintText: _emailLogin
                                ? 'name@example.com'
                                : '09012345678',
                            prefixIcon: Icon(
                              _emailLogin
                                  ? Icons.email_outlined
                                  : Icons.phone_iphone_outlined,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _PasswordField(
                          controller: _password,
                          label: _isEmployeeEntry
                              ? '初回パスワード'
                              : _registerMode
                              ? '本パスワード'
                              : '本パスワード（ログイン用）',
                          obscure: _obscurePassword,
                          onToggle: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          onSubmitted: (_) =>
                              _registerMode || _busy ? null : _submit(),
                        ),
                        if (_registerMode) ...[
                          if (widget.companyInvitationCode == null) ...[
                            const SizedBox(height: 14),
                            TextField(
                              key: const ValueKey('registration-approval-code'),
                              controller: _registrationApproval,
                              enabled: !_busy,
                              obscureText: true,
                              autocorrect: false,
                              enableSuggestions: false,
                              decoration: InputDecoration(
                                labelText: SkoLanguageController.tr("登録承認コード"),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          _PasswordField(
                            controller: _passwordConfirm,
                            label: '本パスワード（確認）',
                            obscure: _obscureConfirm,
                            onToggle: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                            onSubmitted: (_) =>
                                _busy || _googlePending ? null : _submit(),
                          ),
                          const SizedBox(height: 10),
                          CompanyLogoText113(
                            SkoLanguageController.tr("8文字以上で設定してください。"),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (_message != null) ...[
                          const SizedBox(height: 14),
                          CompanyLogoText113(
                            SkoLanguageController.tr(_message!),
                            style: TextStyle(
                              color: scheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 54,
                          child: FilledButton.icon(
                            onPressed: _busy || _googlePending ? null : _submit,
                            icon: _busy
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    _registerMode
                                        ? Icons.person_add_alt_1
                                        : Icons.login,
                                  ),
                            label: CompanyLogoText113(
                              _registerMode
                                  ? SkoLanguageController.tr("承認コードで登録する")
                                  : _employeePasswordPasted && !_emailLogin
                                  ? SkoLanguageController.tr("④ ログイン")
                                  : _isEmployeeEntry
                                  ? SkoLanguageController.tr("従業員の初回ログイン")
                                  : SkoLanguageController.tr("ログイン"),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (!_isFirstTimeForm && !_passwordResetMode) ...[
                          const SizedBox(height: 24),
                          CompanyLogoText113(
                            SkoLanguageController.tr("初めて使う方"),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          CompanyLogoText113(SkoLanguageController.tr("初回登録は専用ページで進めます。")),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 50,
                            child: OutlinedButton.icon(
                              key: const ValueKey('initial-registration-entry'),
                              onPressed: _busy || _googlePending
                                  ? null
                                  : _openInitialRegistration,
                              icon: const Icon(Icons.person_add_alt_1),
                              label: CompanyLogoText113(
                                SkoLanguageController.tr("初回登録へ進む"),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (_isEmployeeEntry &&
                            !_registerMode &&
                            !_passwordResetMode) ...[
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              const Expanded(child: Divider()),
                              Expanded(
                                flex: 4,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: CompanyLogoText113(
                                    SkoLanguageController.tr("従業員の初回登録"),
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: _busy || _googlePending
                                ? null
                                : _pasteEmployeePassword,
                            icon: const Icon(Icons.copy_outlined),
                            label: CompanyLogoText113(
                              SkoLanguageController.tr("③ 初回パスワードを貼り付け"),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: _busy || _googlePending
                                  ? null
                                  : _scanEmployeeInvite,
                              icon: const Icon(Icons.qr_code_scanner),
                              label: CompanyLogoText113(
                                SkoLanguageController.tr("従業員登録QRでログイン"),
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                      ...[
                        const SizedBox(height: 12),

                        if (!_isEmployeeEntry && !_registerMode)
                          TextButton(
                            onPressed: _busy || _googlePending
                                ? null
                                : () async {
                                    if (!mounted) return;
                                    setState(() {
                                      _passwordResetMode = !_passwordResetMode;
                                      _password.clear();
                                      _passwordConfirm.clear();
                                      _message = null;
                                    });
                                  },
                            child: CompanyLogoText113(
                              _passwordResetMode
                                  ? SkoLanguageController.tr("通常ログインへ戻る")
                                  : SkoLanguageController.tr("本パスワードを忘れた方"),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// First-use choices live on their own route, outside ordinary sign-in.
/// Dedicated invitation links bypass this choice and retain their existing form.
class InitialRegistrationChoicePage extends StatelessWidget {
  const InitialRegistrationChoicePage({
    super.key,
    required this.onAuthenticated,
    this.repository,
  });

  final VoidCallback onAuthenticated;
  final SecureOnboardingRepository? repository;

  void _open(BuildContext context, SecureAuthEntry entry) {
    final invitation = SkoInvitationFlowScope.maybeOf(context);
    final page = SecureAuthPage(
      entry: entry,
      repository: repository,
      onAuthenticated: onAuthenticated,
    );
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => invitation?.wrapRoute(page) ?? page),
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),
        title: CompanyLogoText113(SkoLanguageController.tr('初回登録')),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CompanyLogoText113(SkoLanguageController.tr('初めて利用する方はこちらから進んでください。')),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    key: const ValueKey('initial-choice-administrator'),
                    onPressed: () => _open(
                      context,
                      SecureAuthEntry.administratorRegistration,
                    ),
                    icon: const Icon(Icons.business_outlined),
                    label: CompanyLogoText113(
                      SkoLanguageController.tr('管理者として初めて登録する'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    key: const ValueKey('initial-choice-employee'),
                    onPressed: () =>
                        _open(context, SecureAuthEntry.employeeRegistration),
                    icon: const Icon(Icons.badge_outlined),
                    label: CompanyLogoText113(
                      SkoLanguageController.tr('従業員として初めて利用する'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  CompanyLogoText113(
                    SkoLanguageController.tr(
                      '会社から届いたSMSの初回パスワードや従業員登録QRは、従業員の初回登録で使います。',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SecondaryPasswordSetupPage extends StatefulWidget {
  const SecondaryPasswordSetupPage({
    super.key,
    required this.onContinue,
    required this.onDeferred,
    required this.onSignOut,
    this.repositoryForTesting,
  });

  final VoidCallback onContinue;
  final VoidCallback onDeferred;
  final Future<void> Function() onSignOut;

  @visibleForTesting
  final SecureOnboardingRepository? repositoryForTesting;

  @override
  State<SecondaryPasswordSetupPage> createState() =>
      _SecondaryPasswordSetupPageState();
}

class _SecondaryPasswordSetupPageState
    extends State<SecondaryPasswordSetupPage> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _localAuth = LocalAuthentication();

  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _busy = false;
  bool _saved = false;
  bool _biometricSupported = false;
  bool _useBiometric = false;
  String? _message;

  SecureOnboardingRepository? get _repository =>
      widget.repositoryForTesting ?? SecureOnboardingRepository.maybeCreate();

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!mounted) return;
      setState(() => _biometricSupported = supported && canCheck);
    } catch (_) {
      // Password-only setup remains available.
    }
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_password.text.length < 8) {
      setState(() => _message = '重要情報用パスワードは8文字以上で設定してください。');
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() => _message = '確認用パスワードが一致していません。');
      return;
    }

    final repository = _repository;
    if (repository == null) return;

    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      if (_useBiometric) {
        final ok = await _localAuth.authenticate(
          localizedReason: SkoLanguageController.tr('重要情報のロック解除に生体認証を使用します'),
          options: const AuthenticationOptions(
            biometricOnly: true,
            stickyAuth: true,
          ),
        );
        if (!ok) {
          throw StateError('生体認証を確認できませんでした。');
        }
      }

      await repository.setSecondaryPassword(_password.text);

      final userId = repository.currentUser?.id;
      if (userId != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(
          'sko_secondary_biometric_enabled_$userId',
          _useBiometric,
        );
      }

      if (!mounted) return;
      setState(() {
        _saved = true;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = '設定できませんでした: $error';
      });
    }
  }

  Future<void> _deferCompanySetup() async {
    final repository = _repository;
    if (repository == null) return;
    setState(() => _busy = true);
    try {
      await repository.setCompanySetupDeferred(true);
      widget.onDeferred();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = '後で登録の設定に失敗しました: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    if (_saved) {
      return Scaffold(
        appBar: AppBar(
          bottom: skoLanguageAppBarBottom(context),
          title: CompanyLogoText113(SkoLanguageController.tr("アプリ案内")),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(Icons.verified_user_outlined, size: 56),
                        const SizedBox(height: 16),
                        CompanyLogoText113(
                          SkoLanguageController.tr("セキュリティ設定が完了しました"),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 12),
                        CompanyLogoText113(
                          SkoLanguageController.tr(
                            "請求書・管理者用現場データなどの重要情報を開くときは、通常ログインとは別の追加認証を使用します。",
                          ),
                        ),
                        const SizedBox(height: 16),
                        const _InfoTile(
                          icon: Icons.lock_outline,
                          title: '通常ログイン',
                          body:
                              '登録済みのGoogle・Apple、または確認済みの電話番号・メールと本パスワードを使います。',
                        ),
                        const _InfoTile(
                          icon: Icons.shield_outlined,
                          title: '重要情報',
                          body: '第2パスワード。対応端末ではFace ID / Touch IDも利用できます。',
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _busy ? null : widget.onContinue,
                          icon: const Icon(Icons.business_outlined),
                          label: CompanyLogoText113(SkoLanguageController.tr("ユーザー・会社情報登録へ")),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _busy ? null : _deferCompanySetup,
                          child: CompanyLogoText113(SkoLanguageController.tr("会社情報は後で登録する")),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),
        title: CompanyLogoText113(SkoLanguageController.tr("重要情報用パスワード")),
        actions: [
          TextButton(
            onPressed: _busy ? null : widget.onSignOut,
            child: CompanyLogoText113(SkoLanguageController.tr("ログアウト")),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.admin_panel_settings_outlined, size: 52),
                      const SizedBox(height: 14),
                      CompanyLogoText113(
                        SkoLanguageController.tr("第2パスワードを設定"),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      CompanyLogoText113(
                        SkoLanguageController.tr(
                          "請求書・給与・管理者用現場データなどを守るため、通常ログインとは別のパスワードを設定します。",
                        ),
                      ),
                      const SizedBox(height: 20),
                      _PasswordField(
                        controller: _password,
                        label: '重要情報用パスワード',
                        obscure: _obscure,
                        onToggle: () => setState(() => _obscure = !_obscure),
                      ),
                      const SizedBox(height: 12),
                      _PasswordField(
                        controller: _confirm,
                        label: '重要情報用パスワード（確認）',
                        obscure: _obscureConfirm,
                        onToggle: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                        onSubmitted: (_) => _busy ? null : _save(),
                      ),
                      if (_biometricSupported) ...[
                        const SizedBox(height: 14),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: CompanyLogoText113(
                            SkoLanguageController.tr("Face ID / Touch IDも使用する"),
                          ),
                          subtitle: CompanyLogoText113(
                            SkoLanguageController.tr(
                              "端末側の生体認証を重要情報のロック解除に利用します。",
                            ),
                          ),
                          value: _useBiometric,
                          onChanged: _busy
                              ? null
                              : (value) =>
                                    setState(() => _useBiometric = value),
                        ),
                      ],
                      if (_message != null) ...[
                        const SizedBox(height: 10),
                        CompanyLogoText113(
                          SkoLanguageController.tr(_message!),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _busy ? null : _save,
                        icon: const Icon(Icons.lock_reset_outlined),
                        label: CompanyLogoText113(SkoLanguageController.tr("第2パスワードを登録")),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CompanyProfileSetupPage extends StatefulWidget {
  const CompanyProfileSetupPage({
    super.key,
    required this.onCompleted,
    required this.onDeferred,
    required this.onSignOut,
  });

  final VoidCallback onCompleted;
  final VoidCallback onDeferred;
  final Future<void> Function() onSignOut;

  @override
  State<CompanyProfileSetupPage> createState() =>
      _CompanyProfileSetupPageState();
}

class _CompanyProfileSetupPageState extends State<CompanyProfileSetupPage> {
  final _displayName = TextEditingController();
  final _companyName = TextEditingController();
  final _postalCode = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _fax = TextEditingController();
  final _email = TextEditingController();
  final _bankName = TextEditingController();
  final _bankBranch = TextEditingController();
  final _bankAccountNumber = TextEditingController();
  final _bankAccountHolder = TextEditingController();

  String _accountType = '普通';
  bool _busy = false;
  String? _message;

  SecureOnboardingRepository? get _repository =>
      SecureOnboardingRepository.maybeCreate();

  @override
  void initState() {
    super.initState();
    final user = _repository?.currentUser;
    _phone.text = user?.phone ?? '';
    _email.text = user?.email ?? '';
  }

  @override
  void dispose() {
    _displayName.dispose();
    _companyName.dispose();
    _postalCode.dispose();
    _address.dispose();
    _phone.dispose();
    _fax.dispose();
    _email.dispose();
    _bankName.dispose();
    _bankBranch.dispose();
    _bankAccountNumber.dispose();
    _bankAccountHolder.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_displayName.text.trim().isEmpty || _companyName.text.trim().isEmpty) {
      setState(() => _message = '本人氏名と会社名（屋号）は入力してください。');
      return;
    }

    final repository = _repository;
    if (repository == null) return;

    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      await repository.completeCompanyProfile(
        displayName: _displayName.text,
        companyName: _companyName.text,
        postalCode: _postalCode.text,
        address: _address.text,
        phone: _phone.text,
        fax: _fax.text,
        email: _email.text,
        bankName: _bankName.text,
        bankBranch: _bankBranch.text,
        bankAccountType: _accountType,
        bankAccountNumber: _bankAccountNumber.text,
        bankAccountHolder: _bankAccountHolder.text,
      );
      await repository.setCompanySetupDeferred(false);
      widget.onCompleted();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = '登録できませんでした: $error';
      });
    }
  }

  Future<void> _acceptEmployeeInvite() async {
    final repository = _repository;
    final actor = repository?.currentUser?.id;
    if (_busy || repository == null || actor == null) return;
    var input = '';
    final token = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("従業員の招待を受け取る")),
        content: TextField(
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: SkoLanguageController.tr("招待コード"),
          ),
          onChanged: (value) => input = value.trim(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: CompanyLogoText113(SkoLanguageController.tr("閉じる")),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(input),
            child: CompanyLogoText113(SkoLanguageController.tr("受け取る")),
          ),
        ],
      ),
    );
    if (!mounted || token == null || repository.currentUser?.id != actor) {
      return;
    }
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(token)) {
      setState(() => _message = '招待コードを確認してください。');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await repository.claimEmployeeInvite(token);
      if (mounted && repository.currentUser?.id == actor) widget.onCompleted();
    } catch (_) {
      if (mounted && repository.currentUser?.id == actor) {
        setState(() => _message = '招待を受け取れませんでした。招待コードとアカウントを確認してください。');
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
        bottom: skoLanguageAppBarBottom(context),
        title: CompanyLogoText113(SkoLanguageController.tr("ユーザー・会社登録")),
        actions: [
          TextButton(
            onPressed: _busy ? null : widget.onSignOut,
            child: CompanyLogoText113(SkoLanguageController.tr("ログアウト")),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CompanyLogoText113(
                      SkoLanguageController.tr("基本情報"),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    CompanyLogoText113(
                      SkoLanguageController.tr(
                        "会社・本人の基本情報を登録します。登録後も設定画面から修正できます。",
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (employeeExistingAccountClaimEnabled) ...[
              OutlinedButton.icon(
                onPressed: _busy ? null : _acceptEmployeeInvite,
                icon: const Icon(Icons.badge_outlined),
                label: CompanyLogoText113(SkoLanguageController.tr("従業員の招待を受け取る")),
              ),
              const SizedBox(height: 14),
            ],
            _SectionCard(
              title: '本人情報',
              children: [
                TextField(
                  controller: _displayName,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("本人氏名"),
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: '会社情報（請求書に記載）',
              children: [
                TextField(
                  controller: _companyName,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("会社名（屋号）"),
                    prefixIcon: Icon(Icons.business_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _postalCode,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("郵便番号"),
                    prefixIcon: Icon(Icons.local_post_office_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _address,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("住所"),
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("電話番号"),
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _fax,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("FAX（任意）"),
                    prefixIcon: Icon(Icons.print_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("メールアドレス"),
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: '振込先金融機関（請求書に記載）',
              children: [
                TextField(
                  controller: _bankName,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("銀行・郵便局名"),
                    prefixIcon: Icon(Icons.account_balance_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bankBranch,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("支店名"),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _accountType,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("預金種別"),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: '普通',
                      child: CompanyLogoText113(SkoLanguageController.tr("普通")),
                    ),
                    DropdownMenuItem(
                      value: '当座',
                      child: CompanyLogoText113(SkoLanguageController.tr("当座")),
                    ),
                    DropdownMenuItem(
                      value: '貯蓄',
                      child: CompanyLogoText113(SkoLanguageController.tr("貯蓄")),
                    ),
                    DropdownMenuItem(
                      value: 'その他',
                      child: CompanyLogoText113(SkoLanguageController.tr("その他")),
                    ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _accountType = value ?? '普通'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bankAccountNumber,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("口座番号"),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bankAccountHolder,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("口座名義（カナ）"),
                  ),
                ),
              ],
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              CompanyLogoText113(
                SkoLanguageController.tr(_message!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.check_circle_outline),
              label: CompanyLogoText113(
                _busy
                    ? SkoLanguageController.tr("登録中...")
                    : SkoLanguageController.tr("会社・本人情報を登録して次へ"),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class DeferredCompanySetupPage extends StatelessWidget {
  const DeferredCompanySetupPage({
    super.key,
    required this.onResume,
    required this.onSignOut,
  });

  final VoidCallback onResume;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),
        title: const CompanyLogoText113(ProductBrand.displayName),
        actions: [
          TextButton(
            onPressed: onSignOut,
            child: CompanyLogoText113(SkoLanguageController.tr("ログアウト")),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.business_center_outlined, size: 54),
                      const SizedBox(height: 14),
                      CompanyLogoText113(
                        SkoLanguageController.tr("ログインは完了しています"),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),
                      CompanyLogoText113(
                        SkoLanguageController.tr(
                          "会社情報を登録すると、現場・出勤・請求書などの会社機能を利用できます。",
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: onResume,
                        icon: const Icon(Icons.edit_outlined),
                        label: CompanyLogoText113(SkoLanguageController.tr("ユーザー・会社登録を続ける")),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.obscure,
    required this.onToggle,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool obscure;
  final VoidCallback onToggle;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return TextField(
      controller: controller,
      obscureText: obscure,
      autofillHints: const [AutofillHints.password],
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: SkoLanguageController.tr(label),
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: SkoLanguageController.tr(obscure ? '表示' : '非表示'),
          onPressed: onToggle,
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CompanyLogoText113(
              SkoLanguageController.tr(title),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Icon(icon)),
      title: CompanyLogoText113(
        SkoLanguageController.tr(title),
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: CompanyLogoText113(SkoLanguageController.tr(body)),
    );
  }
}

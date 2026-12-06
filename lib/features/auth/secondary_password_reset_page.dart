import '../../international/language_controller.dart';
import 'dart:async';
import 'package:flutter/material.dart';

import 'secure_onboarding_repository.dart';
import 'operation_reauthentication_repository.dart';
import 'secondary_reset_session_guard.dart';
import '../../data/supabase_backend.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class SecondaryPasswordResetAccess {
  String? get currentUserId;
  Future<bool> authenticate();
  Future<bool> authenticateWithPassword(String password);
  Future<void> save(String password);
}

class DeviceSecondaryPasswordResetAccess extends ChangeNotifier
    implements SecondaryPasswordResetAccess {
  DeviceSecondaryPasswordResetAccess({
    @visibleForTesting
    OperationReauthenticationRepository? reauthenticationRepository,
    @visibleForTesting String? Function()? currentActor,
    @visibleForTesting Session? Function()? currentSession,
    @visibleForTesting Stream<AuthState>? authChanges,
  }) : _injectedReauthentication = reauthenticationRepository,
       _currentActor = currentActor,
       _currentSession = currentSession,
       _authChanges = authChanges;
  final OperationReauthenticationRepository? _injectedReauthentication;
  final String? Function()? _currentActor;
  final Session? Function()? _currentSession;
  final Stream<AuthState>? _authChanges;
  OperationReauthenticationRepository? get _reauthentication =>
      _injectedReauthentication ??
      OperationReauthenticationRepository.maybeCreate();
  SecureOnboardingRepository? get _repository =>
      SecureOnboardingRepository.maybeCreate();
  Session? get _session => _currentSession != null
      ? _currentSession()
      : SupabaseBackend.isInitialized
      ? SupabaseBackend.client.auth.currentSession
      : null;
  Stream<AuthState> get _changes =>
      _authChanges ??
      (SupabaseBackend.isInitialized
          ? SupabaseBackend.client.auth.onAuthStateChange
          : const Stream<AuthState>.empty());
  bool? serverRequired;
  bool changeSupported = false;
  bool recoverySupported = false;
  bool preparing = false;
  bool usingSecondaryPassword = false;

  void selectRecovery(bool recover) {
    if (recover && !recoverySupported || !recover && !changeSupported) {
      throw StateError('secondary_password_recovery_preparing');
    }
    invalidateProof();
    usingSecondaryPassword = !recover;
  }

  String? _proof;
  int _generation = 0;
  bool _verified = false;
  bool _saveInProgress = false;
  SecondaryResetSessionGuard? _verification;

  void invalidateProof() {
    _generation++;
    _proof = null;
    _verified = false;
    final previous = _verification;
    _verification = null;
    if (previous != null) unawaited(previous.close());
  }

  (int, SecondaryResetSessionGuard) _beginVerification() {
    if (_saveInProgress) throw StateError('保存結果の確認が必要です。');
    invalidateProof();
    final actor = currentUserId;
    if (actor == null || _session?.user.id != actor) {
      throw StateError('ログイン状態を確認してください。');
    }
    final guard = SecondaryResetSessionGuard(
      currentSession: () => _session,
      changes: _changes,
      onInvalidated: () {
        _generation++;
        _proof = null;
        _verified = false;
        notifyListeners();
      },
    );
    _verification = guard;
    return (_generation, guard);
  }

  bool _current(int generation, SecondaryResetSessionGuard guard) =>
      generation == _generation &&
      identical(_verification, guard) &&
      guard.isCurrent;

  Future<bool> loadRequirement() async {
    final repository = _reauthentication;
    if (repository == null) throw StateError('Authentication required');
    final capabilities = await repository.capabilities();
    final enabled = capabilities['secondary_password'] == true;
    changeSupported =
        enabled && capabilities['secondary_password_change_supported'] == true;
    recoverySupported =
        enabled &&
        capabilities['secondary_password_recovery_supported'] == true;
    preparing = !changeSupported && !recoverySupported;
    usingSecondaryPassword = changeSupported;
    // A missing/OFF server never authorizes the old bearer-only reset fallback.
    serverRequired = true;
    return true;
  }

  @override
  String? get currentUserId =>
      _currentActor != null ? _currentActor() : _repository?.currentUser?.id;

  @override
  Future<bool> authenticate() async {
    throw StateError('第2パスワードの変更には現在のパスワードで本人確認してください。');
  }

  @override
  Future<bool> authenticateWithPassword(String password) async {
    if (serverRequired == null ||
        preparing ||
        !(usingSecondaryPassword ? changeSupported : recoverySupported)) {
      throw StateError('secondary_password_recovery_preparing');
    }
    final (generation, guard) = _beginVerification();
    final actor = currentUserId!;
    try {
      final repository = _reauthentication;
      if (repository == null) throw StateError('Authentication required');
      final proof = await repository.requestProof(
        password: password,
        operation: usingSecondaryPassword
            ? 'secondary_password.change'
            : 'secondary_password.replace',
        target: {'user_id': actor},
      );
      await guard.checkAfterQueuedEvents();
      if (!_current(generation, guard)) {
        throw StateError('Authentication changed');
      }
      _proof = proof;
      _verified = true;
      return true;
    } catch (_) {
      if (identical(_verification, guard)) {
        invalidateProof();
      } else {
        await guard.close();
      }
      rethrow;
    }
  }

  @override
  Future<void> save(String password) async {
    final guard = _verification;
    if (serverRequired == null ||
        !_verified ||
        guard == null ||
        _saveInProgress) {
      throw StateError('Reauthentication required');
    }
    final generation = _generation;
    _verified = false; // A verification authorizes at most one save attempt.
    _saveInProgress = true;
    try {
      await guard.checkAfterQueuedEvents();
      if (!_current(generation, guard)) {
        throw StateError('Authentication changed');
      }
      final proof = _proof;
      _proof = null;
      final repository = _reauthentication;
      if (proof == null || repository == null) {
        throw StateError('Reauthentication required');
      }
      if (usingSecondaryPassword) {
        await repository.changeSecondaryPassword(password, proof);
      } else {
        await repository.replaceSecondaryPassword(password, proof);
      }
      await guard.checkAfterQueuedEvents();
      if (!_current(generation, guard)) {
        throw StateError('Authentication changed');
      }
    } finally {
      _saveInProgress = false;
      if (identical(_verification, guard)) {
        invalidateProof();
      } else {
        await guard.close();
      }
    }
  }

  @override
  void dispose() {
    invalidateProof();
    super.dispose();
  }
}

class SecondaryPasswordResetPage extends StatefulWidget {
  const SecondaryPasswordResetPage({
    super.key,
    this.access,
    this.biometricAvailable = true,
  });
  final bool biometricAvailable;
  final SecondaryPasswordResetAccess? access;
  @override
  State<SecondaryPasswordResetPage> createState() => _ResetState();
}

class _ResetState extends State<SecondaryPasswordResetPage>
    with WidgetsBindingObserver {
  late final _access = widget.access ?? DeviceSecondaryPasswordResetAccess();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _primaryPassword = TextEditingController();
  late bool _usePassword = !widget.biometricAvailable;
  bool _nativePrompt = false;
  bool _requirementsLoading = false;
  bool _serverRequired = false;
  bool _secondaryChange = false;
  bool _recoverySupported = false;
  bool _knownSecondaryAvailable = false;
  bool _resetPreparing = false;
  bool _requirementsFailed = false;
  String? _actor;
  String? _pendingActor;
  String? _message;
  bool _authenticating = false;
  bool _saving = false;
  int _generation = 0;
  AppLifecycleState _lifecycle = AppLifecycleState.resumed;
  bool get _busy =>
      _authenticating ||
      _saving ||
      _requirementsLoading ||
      _requirementsFailed ||
      _resetPreparing;

  @override
  void initState() {
    super.initState();
    _lifecycle =
        WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    if (_access is DeviceSecondaryPasswordResetAccess) {
      _access.addListener(_verificationChanged);
      _requirementsLoading = true;
      _loadRequirement();
    }
  }

  void _verificationChanged() {
    if (!mounted) return;
    setState(() {
      _clear();
      _message = 'ログイン状態が変わりました。本人確認をやり直してください。';
    });
  }

  Future<void> _loadRequirement() async {
    try {
      final required = await (_access as DeviceSecondaryPasswordResetAccess)
          .loadRequirement();
      if (!mounted) return;
      setState(() {
        _serverRequired = required;
        final device = _access;
        _secondaryChange = device.usingSecondaryPassword;
        _knownSecondaryAvailable = device.changeSupported;
        _recoverySupported = device.recoverySupported;
        _resetPreparing = device.preparing;
        if (required) _usePassword = true;
        _requirementsLoading = false;
        _requirementsFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _requirementsLoading = false;
        _requirementsFailed = true;
        _message = '本人確認の設定を確認できませんでした。再読み込みしてください。';
      });
    }
  }

  void _clear() {
    if (_access is DeviceSecondaryPasswordResetAccess) {
      _access.invalidateProof();
    }
    _generation++;
    _actor = null;
    _pendingActor = null;
    _password.clear();
    _confirm.clear();
    _primaryPassword.clear();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    if (state == AppLifecycleState.resumed) {
      if (_pendingActor != null) {
        setState(() {
          _actor = _pendingActor == _access.currentUserId
              ? _pendingActor
              : null;
          _pendingActor = null;
        });
      }
      return;
    }
    // iOS biometric prompts themselves make the app inactive. A real
    // background transition still invalidates that in-flight authentication.
    if (state == AppLifecycleState.inactive && _nativePrompt) return;
    setState(() {
      _clear();
      _message = _saving
          ? '保存結果を確認できません。新しい第2パスワードで認証をお試しください。再設定する場合は本人確認からやり直してください。'
          : '本人確認からやり直してください。';
    });
  }

  Future<void> _authenticate() async {
    if (_busy || _lifecycle != AppLifecycleState.resumed) return;
    final actor = _access.currentUserId;
    if (actor == null) {
      setState(() => _message = 'ログイン状態を確認してください。');
      return;
    }
    final primary = _usePassword;
    final password = _primaryPassword.text;
    if (primary && password.isEmpty) {
      setState(() => _message = '本パスワードを入力してください。');
      return;
    }
    setState(() {
      _clear();
      _nativePrompt = !primary;
      _authenticating = true;
      _message = null;
    });
    final generation = _generation;
    try {
      final ok = primary
          ? await _access.authenticateWithPassword(password)
          : await _access.authenticate();
      if (!mounted || generation != _generation) return;
      setState(() {
        if (ok && actor == _access.currentUserId) {
          if (_lifecycle == AppLifecycleState.resumed) {
            _actor = actor;
          } else if (_lifecycle == AppLifecycleState.inactive) {
            _pendingActor = actor;
          }
        } else {
          _message = '本人確認を完了できませんでした。もう一度お試しください。';
        }
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _message = primary
              ? (_secondaryChange
                    ? '現在の第2パスワードで本人確認できませんでした。入力内容を確認してください。'
                    : '本パスワードで本人確認できませんでした。入力内容を確認してもう一度お試しください。')
              : '生体認証を利用できません。もう一度お試しください。',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _authenticating = false;
          _nativePrompt = false;
        });
      }
    }
  }

  Future<void> _save() async {
    if (_busy || _actor == null || _lifecycle != AppLifecycleState.resumed) {
      return;
    }
    final actor = _actor!;
    if (actor != _access.currentUserId) {
      setState(() {
        _clear();
        _message = 'ログイン状態が変わりました。本人確認をやり直してください。';
      });
      return;
    }
    if (_password.text.length < 8) {
      setState(() => _message = '第2パスワードは8文字以上で設定してください。');
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() => _message = '確認用の第2パスワードが一致していません。');
      return;
    }
    final generation = _generation;
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await _access.save(_password.text);
      if (!mounted || generation != _generation) return;
      if (actor != _access.currentUserId) {
        setState(() {
          _clear();
          _message = 'ログイン状態が変わりました。本人確認をやり直してください。';
        });
        return;
      }
      _clear();
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _clear();
          _message =
              '保存結果を確認できませんでした。新しい第2パスワードで認証をお試しください。再設定する場合は本人確認からやり直してください。';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_access is DeviceSecondaryPasswordResetAccess) {
      _access.removeListener(_verificationChanged);
    }
    _clear();
    if (widget.access == null &&
        _access is DeviceSecondaryPasswordResetAccess) {
      _access.dispose();
    }
    _password.dispose();
    _confirm.dispose();
    _primaryPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, result) {
      if (didPop) _clear();
    },
    child: Scaffold(
      appBar: AppBar(title: Text(SkoLanguageController.tr("第2パスワードを再設定"))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _resetPreparing
                      ? SkoLanguageController.tr("第2パスワードの再設定は準備中です。GoogleやFace IDによるログインは引き続き利用できます。")
                      : _secondaryChange
                      ? SkoLanguageController.tr("現在の第2パスワードで本人確認した後、2分以内に新しい第2パスワードを設定してください。")
                      : _serverRequired
                      ? SkoLanguageController.tr("ログイン用の本パスワードで本人確認した後、2分以内に新しい第2パスワードを設定してください。")
                      : SkoLanguageController.tr("本人確認した後、新しい第2パスワードを設定します。"),
                ),
                if (_requirementsFailed)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _requirementsLoading = true;
                        _requirementsFailed = false;
                      });
                      _loadRequirement();
                    },
                    child: Text(SkoLanguageController.tr("再読み込み")),
                  ),
                const SizedBox(height: 16),
                if (_actor == null && !_resetPreparing) ...[
                  if (!_serverRequired)
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(
                          value: false,
                          label: const Text('Face ID / Touch ID'),
                          enabled:
                              widget.biometricAvailable && !_serverRequired,
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text(SkoLanguageController.tr("本パスワード")),
                        ),
                      ],
                      selected: {_usePassword},
                      onSelectionChanged: _busy
                          ? null
                          : (selection) => setState(() {
                              _clear();
                              _usePassword = selection.single;
                              _message = null;
                            }),
                    ),
                  const SizedBox(height: 12),
                  if (_usePassword)
                    TextField(
                      key: const Key('primary-password'),
                      controller: _primaryPassword,
                      enabled: !_busy,
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: _secondaryChange
                            ? SkoLanguageController.tr("現在の第2パスワード")
                            : SkoLanguageController.tr("ログイン用の本パスワード"),
                      ),
                    ),
                  if (_serverRequired &&
                      _knownSecondaryAvailable &&
                      _access is DeviceSecondaryPasswordResetAccess)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () {
                              if (_secondaryChange && !_recoverySupported) {
                                setState(
                                  () => _message =
                                      '第2パスワードを忘れた場合の再設定は準備中です。GoogleやFace IDによるログインは引き続き利用できます。',
                                );
                                return;
                              }
                              setState(() {
                                _clear();
                                final device = _access;
                                device.selectRecovery(_secondaryChange);
                                _secondaryChange =
                                    device.usingSecondaryPassword;
                                _message = null;
                              });
                            },
                      child: Text(
                        _secondaryChange ? SkoLanguageController.tr("第2パスワードを忘れた場合") : SkoLanguageController.tr("現在の第2パスワードで変更する"),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _authenticate,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(SkoLanguageController.tr("本人確認する")),
                  ),
                ],
                if (_actor != null) ...[
                  TextField(
                    key: const Key('reset-password'),
                    controller: _password,
                    enabled: !_busy,
                    obscureText: true,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("新しい第2パスワード（8文字以上）"),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('reset-confirm'),
                    controller: _confirm,
                    enabled: !_busy,
                    obscureText: true,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("新しい第2パスワード（確認）"),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: Text(SkoLanguageController.tr("再設定する")),
                  ),
                ],
                if (_authenticating || _saving || _requirementsLoading)
                  const LinearProgressIndicator(),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(SkoLanguageController.tr(_message!)),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

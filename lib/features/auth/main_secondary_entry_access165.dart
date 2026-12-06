import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'apple_session_navigation_binding.dart';
import 'secondary_entry_access.dart';
import 'secondary_biometric_device113.dart';

/// UI lifetime of a server-owned main-secondary verification. No password or
/// main-session token is retained. Every server grant remains authoritative.
class MainSecondaryEntryAccess165 extends SecondaryEntryAccess {
  MainSecondaryEntryAccess165(this.client, {this.delegate}) {
    delegate?.addListener(_delegateChanged);
  }
  void _delegateChanged() => notifyListeners();
  final SupabaseClient client;
  final SecondaryEntryAccess? delegate;
  AppleSessionNavigationBinding? _binding;
  StreamSubscription<AuthState>? _auth;
  Timer? _timer;
  DateTime? _expiry;
  bool _configured = false, _linked = false, _suspended = false;
  int _epoch = 0;
  bool _closed = false;
  String? _company, _sub;
  @override
  bool get requiredByServer => true;
  @override
  bool? get configuredOverride => _configured;
  @override
  String? get passwordLabel => _linked ? '本IDの第2パスワード' : null;
  bool get _same =>
      !_closed &&
      _binding != null &&
      AppleSessionNavigationBinding.fromSession(client.auth.currentSession) ==
          _binding &&
      client.auth.currentSession?.isExpired == false;
  @override
  bool get isOpen =>
      _same &&
      !_suspended &&
      _expiry?.isAfter(DateTime.now()) == true &&
      (delegate == null || delegate!.isOpen);
  @override
  bool get canResumeAfterBackground => true;
  @override
  bool get isSuspended => _suspended;
  @override
  bool get supportsDeviceBiometric =>
      !_linked && SecondaryBiometricDevice113.supported;

  Future<Object?> _rpc(String name, [Map<String, dynamic>? params]) async {
    if (!_same) throw StateError('本IDでログインし直してください。');
    final epoch = _epoch, token = client.auth.currentSession!.accessToken;
    final raw = await client
        .rpc(name, params: params)
        .setHeader('Authorization', 'Bearer $token')
        .timeout(const Duration(seconds: 25));
    if (epoch != _epoch || !_same) throw StateError('ログイン状態が変わりました。');
    return raw;
  }

  void _accept(Object? raw) {
    if (raw is! Map ||
        raw['protocol'] != 'sko-main-secondary-v1' ||
        raw['actor_id'] != _binding?.actorId ||
        raw['session_id'] != _binding?.sessionId ||
        raw['uses_linked_main'] is! bool ||
        raw['configured'] is! bool ||
        raw['verified'] is! bool ||
        raw['binding_required'] is! bool) {
      throw StateError('本人確認の状態を確認できません。');
    }
    _linked = raw['uses_linked_main'] == true;
    final expectedSub =
        client.auth.currentUser?.appMetadata['sko_support_sub_id'];
    if (_linked != (expectedSub is String) ||
        (_linked && raw['sub_id'] != expectedSub) ||
        (_company != null && raw['company_id'] != _company) ||
        (_sub != null && raw['sub_id'] != _sub)) {
      throw StateError('連携先が変わりました。会社を開き直してください。');
    }
    _company = raw['company_id'] as String?;
    _sub = raw['sub_id'] as String?;
    if (raw['binding_required'] == true) {
      throw StateError('本IDでログインして、サブID管理から会社を開き直してください。');
    }
    if (_linked && (raw['company_id'] is! String || raw['sub_id'] is! String)) {
      throw StateError('連携会社の状態を確認できません。');
    }
    _configured = raw['configured'] == true;
    if (_linked && !_configured) {
      throw StateError('本IDの設定で第2パスワードを設定してから、会社を開き直してください。');
    }
    _timer?.cancel();
    _expiry = null;
    if (raw['verified'] == true) {
      final expiry = DateTime.tryParse(raw['expires_at']?.toString() ?? '');
      final now = DateTime.now();
      if (expiry == null ||
          !expiry.isAfter(now) ||
          expiry.isAfter(now.add(const Duration(seconds: 605)))) {
        throw StateError('本人確認の有効期限を確認できません。');
      }
      _expiry = expiry;
      _timer = Timer(expiry.difference(now), invalidate);
    }
  }

  Future<void> _openDelegate() async {
    if (_expiry?.isAfter(DateTime.now()) != true || delegate == null) return;
    final epoch = _epoch;
    await delegate!.prepare();
    if (epoch != _epoch || !_same) throw StateError('ログイン状態が変わりました。');
    if (delegate!.requiredByServer &&
        !await delegate!.unlockWithVerifiedMain165()) {
      throw StateError('このページの閲覧権限を確認できません。');
    }
    if (epoch != _epoch || !_same) throw StateError('ログイン状態が変わりました。');
  }

  @override
  Future<void> prepare() async {
    if (_closed) throw StateError('ページを開き直してください。');
    _epoch++;
    _expiry = null;
    _timer?.cancel();
    delegate?.invalidate();
    _binding = AppleSessionNavigationBinding.fromSession(
      client.auth.currentSession,
    );
    if (!_same) throw StateError('本IDでログインし直してください。');
    _auth ??= client.auth.onAuthStateChange.listen((_) {
      if (!_same) invalidate();
    }, onError: (_) => invalidate());
    _accept(await _rpc('secondary_session_context165'));
    await _openDelegate();
  }

  @override
  Future<bool> unlock(String password) async {
    if (password.isEmpty) return false;
    if (await _rpc('verify_secondary_password', {'p_password': password}) !=
        true) {
      return false;
    }
    _accept(await _rpc('secondary_session_context165'));
    await _openDelegate();
    return isOpen;
  }

  @override
  Future<bool> unlockWithDeviceBiometric(String reason) async {
    if (!supportsDeviceBiometric) return false;
    final epoch = _epoch;
    final raw = await SecondaryBiometricDevice113.openMain165(client, reason);
    if (epoch != _epoch || !_same) throw StateError('ログイン状態が変わりました。');
    _accept(raw);
    await _openDelegate();
    return isOpen;
  }

  @override
  void suspendForBackground() {
    _epoch++;
    _suspended = true;
    delegate?.suspendForBackground();
    notifyListeners();
  }

  @override
  Future<bool> resumeAfterBackground() async {
    final epoch = _epoch;
    try {
      _accept(await _rpc('secondary_session_context165'));
      await _openDelegate();
      if (epoch != _epoch || !_same) return false;
      _suspended = false;
      notifyListeners();
      return isOpen;
    } catch (_) {
      if (epoch == _epoch) invalidate();
      return false;
    }
  }

  @override
  void invalidate() {
    _epoch++;
    _expiry = null;
    _suspended = false;
    _timer?.cancel();
    delegate?.invalidate();
    notifyListeners();
  }

  @override
  Future<void> close() async {
    _closed = true;
    invalidate();
    await _auth?.cancel();
    delegate?.removeListener(_delegateChanged);
    await delegate?.close();
    // Closing a page does not revoke the company's ten-minute verification.
    // Logout, company switch and expiry revoke it on the server.
  }
}

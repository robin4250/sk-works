import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/secondary_entry_access.dart';
import '../auth/secondary_biometric_device113.dart';

/// One page, one company, one live server session. Only an opaque grant is
/// retained in memory. Neither the password nor the grant is persisted.
class AttendanceManagementEntryAccess extends SecondaryEntryAccess {
  AttendanceManagementEntryAccess(this._client, {String? expectedCompanyId})
    : _expectedCompany = expectedCompanyId;
  final SupabaseClient _client;
  final String? _expectedCompany;
  bool _prepared = false;
  bool _required = false;
  String? _actor;
  String? _sid;
  String? _company;
  String? _grant;
  DateTime? _expires;
  int _epoch = 0;
  StreamSubscription<AuthState>? _subscription;
  Timer? _timer;
  Future<bool>? _shiftAvailability;

  bool get prepared => _prepared;
  @override
  bool get requiredByServer => _required;
  @override
  bool get isOpen =>
      !_required ||
      (_grant != null &&
          _expires?.isAfter(DateTime.now()) == true &&
          _sameSession());

  String? _sessionId(Session? session) {
    try {
      final token = session?.accessToken.split('.');
      if (token == null || token.length != 3) return null;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(token[1]))),
      );
      final sid = payload is Map ? payload['session_id'] : null;
      return sid is String && RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(sid)
          ? sid
          : null;
    } catch (_) {
      return null;
    }
  }

  bool _sameSession() {
    final session = _client.auth.currentSession;
    return session != null &&
        !session.isExpired &&
        session.user.id == _actor &&
        _sessionId(session) == _sid;
  }

  void _check(int epoch) {
    if (epoch != _epoch || !_sameSession()) {
      throw StateError('ログイン状態が変わりました。勤怠管理を開き直してください。');
    }
  }

  Future<dynamic> _rpc(
    String name,
    Map<String, dynamic> params,
    int epoch,
  ) async {
    _check(epoch);
    final token = _client.auth.currentSession!.accessToken;
    final result = await _client
        .rpc(name, params: params)
        .setHeader('Authorization', 'Bearer $token')
        .timeout(const Duration(seconds: 30));
    await Future<void>.delayed(Duration.zero);
    _check(epoch);
    return result;
  }

  @override
  Future<void> prepare() async {
    await close();
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired || _sessionId(session) == null) {
      throw StateError('ログイン状態を確認して、勤怠管理を開き直してください。');
    }
    _actor = session.user.id;
    _sid = _sessionId(session);
    final epoch = _epoch;
    _subscription = _client.auth.onAuthStateChange.listen(
      (event) {
        if (event.event == AuthChangeEvent.signedOut ||
            event.session?.user.id != _actor ||
            _sessionId(event.session) != _sid ||
            !_sameSession()) {
          invalidate();
        }
      },
      onError: (Object _) {
        invalidate();
      },
    );
    dynamic raw;
    try {
      raw = await _rpc(
        'attendance_management_entry_capabilities',
        const {},
        epoch,
      );
    } on PostgrestException catch (error) {
      // Only a server without this additive API uses the existing entry flow.
      if (error.code != 'PGRST202') rethrow;
      _check(epoch);
      _prepared = true;
      _required = false;
      return;
    }
    if (raw is! Map ||
        raw['protocol'] != 'sko-attendance-entry-v1' ||
        raw['enabled'] is! bool ||
        raw['company_id'] is! String ||
        !RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(raw['company_id'] as String) ||
        raw['ttl_seconds'] != 900) {
      throw StateError('勤怠管理の入口認証を確認できませんでした。');
    }
    if (_expectedCompany != null && raw['company_id'] != _expectedCompany) {
      throw StateError('選択中の会社が変わりました。勤怠管理を開き直してください。');
    }
    _company = raw['company_id'] as String;
    _required = raw['enabled'] == true;
    _prepared = true;
  }

  @override
  bool get supportsDeviceBiometric => SecondaryBiometricDevice113.supported;
  @override
  Future<bool> unlockWithDeviceBiometric(String reason) =>
      _unlock(biometricReason: reason);
  @override
  Future<bool> unlock(String password) => _unlock(password: password);

  @override
  Future<bool> unlockWithVerifiedMain165() => _unlock(verifiedMain165: true);

  Future<bool> _unlock({
    String? password,
    String? biometricReason,
    bool verifiedMain165 = false,
  }) async {
    if (password == null && biometricReason == null && !verifiedMain165) {
      throw StateError('Authentication required');
    }
    if (!_prepared || !_required || (password != null && password.isEmpty)) {
      throw StateError('勤怠管理を開き直してください。');
    }
    final epoch = _epoch;
    final raw = verifiedMain165
        ? await _rpc('open_support_secondary_scope165', {
            'p_company_id': _company,
            'p_scope': 'attendance_management',
          }, epoch)
        : biometricReason != null
        ? await SecondaryBiometricDevice113.open(
            _client,
            _company!,
            'attendance_management',
            biometricReason,
          )
        : await _rpc('open_attendance_management_access', {
            'p_password': password,
            'p_expected_company_id': _company,
          }, epoch);
    _check(epoch);
    if (raw is Map &&
        raw['protocol'] == 'sko-attendance-entry-v1' &&
        raw['ok'] == false &&
        raw['error'] == 'invalid_password') {
      return false;
    }
    final expiry = raw is Map
        ? DateTime.tryParse(raw['expires_at']?.toString() ?? '')
        : null;
    if (raw is! Map ||
        raw['protocol'] != 'sko-attendance-entry-v1' ||
        raw['ok'] != true ||
        raw['company_id'] != _company ||
        raw['grant'] is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(raw['grant'] as String) ||
        expiry == null ||
        !expiry.isAfter(DateTime.now()) ||
        expiry.isAfter(DateTime.now().add(const Duration(seconds: 905)))) {
      throw StateError('勤怠管理の入口認証を完了できませんでした。');
    }
    _grant = raw['grant'] as String;
    _expires = expiry;
    _timer?.cancel();
    _timer = Timer(expiry.difference(DateTime.now()), invalidate);
    return true;
  }

  Future<int> manage({
    required String action,
    required List<Map<String, dynamic>> items,
  }) async {
    final epoch = _epoch;
    if (!_prepared || !_required || !isOpen) {
      invalidate();
      throw StateError('入口認証の有効期限が切れました。勤怠管理を開き直してください。');
    }
    try {
      final raw = await _rpc('force_manage_attendance_with_access', {
        'p_action': action,
        'p_items': jsonDecode(jsonEncode(items)),
        'p_access': _grant,
        'p_expected_company_id': _company,
      }, epoch);
      if (raw is! int) throw StateError('勤怠操作の結果を確認できませんでした。');
      return raw;
    } catch (_) {
      // An ambiguous request never silently reuses its page authorization.
      invalidate();
      rethrow;
    }
  }

  /// Same page grant as ordinary management; no password/grant is exposed.
  /// One optional capability lookup per entry/session, never a write permit.
  /// Missing/off/unknown is hidden until this management entry is reopened.
  Future<bool> shiftAppendAvailable() async {
    if (!_prepared || !isOpen || !_sameSession()) return false;
    return _shiftAvailability ??= _loadShiftAvailability(_epoch);
  }

  Future<bool> _loadShiftAvailability(int epoch) async {
    try {
      final raw = await _rpc('attendance_shift_append_availability', {
        'p_access': _grant,
      }, epoch);
      return raw is Map &&
          raw['contract_version'] == 1 &&
          raw['company_id'] == _company &&
          raw['enabled'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<dynamic> shiftRpc(String name, Map<String, dynamic> params) async {
    if (!const {
          'attendance_shift_append_snapshot',
          'submit_attendance_shift_append',
        }.contains(name) ||
        !_prepared ||
        !isOpen) {
      throw StateError('勤怠管理の入口認証を確認してください。');
    }
    final epoch = _epoch;
    try {
      return await _rpc(name, {...params, 'p_access': _grant}, epoch);
    } catch (_) {
      if (name == 'submit_attendance_shift_append') invalidate();
      rethrow;
    }
  }

  @override
  void invalidate() {
    final grant = _grant;
    final sameSession = _sameSession();
    final token = sameSession ? _client.auth.currentSession?.accessToken : null;
    _epoch++;
    _shiftAvailability = null;
    _grant = null;
    _expires = null;
    _timer?.cancel();
    _timer = null;
    if (grant != null && token != null) {
      unawaited(
        _client
            .rpc(
              'close_attendance_management_access',
              params: {'p_access': grant},
            )
            .setHeader('Authorization', 'Bearer $token')
            .timeout(const Duration(seconds: 10))
            .then<void>((_) {}, onError: (Object _) {}),
      );
    }
    notifyListeners();
  }

  @override
  Future<void> close() async {
    invalidate();
    await _subscription?.cancel();
    _subscription = null;
    _prepared = false;
  }
}

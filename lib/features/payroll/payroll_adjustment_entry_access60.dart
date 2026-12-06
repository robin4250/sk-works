import '../auth/secondary_biometric_device113.dart';
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/secondary_entry_access.dart';

/// Opaque server proof for the lifetime of the existing protected payroll adjustment page.
/// Passwords and grants are never persisted or written into payroll adjustment settings.
class PayrollAdjustmentEntryAccess extends SecondaryEntryAccess {
  PayrollAdjustmentEntryAccess(this.client, String? companyId)
    : _requestedCompany = companyId,
      _companyId = companyId;
  final SupabaseClient client;
  final String? _requestedCompany;
  String? _companyId;
  String get companyId =>
      _companyId ?? (throw StateError('Company context unavailable'));
  String? _identity, _token;
  DateTime? _expiry;
  Timer? _timer;
  StreamSubscription<AuthState>? _auth;
  int _epoch = 0;
  bool _prepared = false;
  String? get _current {
    final s = client.auth.currentSession;
    return s == null || s.isExpired ? null : '${s.user.id}/${s.accessToken}';
  }

  @override
  bool get requiredByServer => true;
  @override
  bool get isOpen =>
      _prepared &&
      _token != null &&
      _identity == _current &&
      _expiry?.isAfter(DateTime.now()) == true;
  String get access {
    if (!isOpen) {
      throw StateError('Secondary payroll adjustment entry required');
    }
    return _token!;
  }

  @override
  Future<void> prepare() async {
    await close();
    if (_current == null) throw StateError('Authentication required');
    _identity = _current;
    _auth = client.auth.onAuthStateChange.listen((event) {
      final changed = event.session;
      final eventIdentity = changed == null
          ? null
          : '${changed.user.id}/${changed.accessToken}';
      if (eventIdentity != _identity || _identity != _current) invalidate();
    }, onError: (_) => invalidate());
    _companyId = _requestedCompany;
    if (_companyId == null) {
      final epoch = _epoch,
          identity = _identity,
          token = client.auth.currentSession!.accessToken;
      final raw = await client
          .rpc('payroll_adjustment_entry_company60')
          .setHeader('Authorization', 'Bearer $token')
          .timeout(const Duration(seconds: 25));
      if (epoch != _epoch ||
          identity != _current ||
          raw is! Map ||
          raw['protocol'] != 'sko-payroll-adjustment-entry-v1' ||
          raw['company_id'] is! String ||
          !RegExp(
            r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
          ).hasMatch(raw['company_id'])) {
        throw StateError('Company context unavailable');
      }
      _companyId = raw['company_id'] as String;
    }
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
      throw StateError("Authentication required");
    }
    if (!_prepared ||
        _identity != _current ||
        (password != null && password.isEmpty)) {
      throw StateError('Reopen the payroll adjustment page');
    }
    final epoch = _epoch,
        identity = _identity,
        token = client.auth.currentSession!.accessToken;
    final raw = verifiedMain165
        ? await client
              .rpc(
                'open_support_secondary_scope165',
                params: {
                  'p_company_id': companyId,
                  'p_scope': 'payroll_adjustments',
                },
              )
              .setHeader('Authorization', 'Bearer $token')
              .timeout(const Duration(seconds: 25))
        : biometricReason != null
        ? await SecondaryBiometricDevice113.open(
            client,
            companyId,
            'payroll_adjustments',
            biometricReason,
          )
        : await client
              .rpc(
                'open_payroll_adjustment_card_access60',
                params: {'p_company_id': companyId, 'p_password': password},
              )
              .setHeader('Authorization', 'Bearer $token')
              .timeout(const Duration(seconds: 25));
    if (epoch != _epoch || identity != _current) {
      throw StateError('Payroll adjustment session changed');
    }
    if (raw is Map &&
        raw['protocol'] == 'sko-payroll-adjustment-entry-v1' &&
        raw['ok'] == false &&
        raw['error'] == 'invalid_password') {
      return false;
    }
    final expiry = raw is Map
        ? DateTime.tryParse(raw['expires_at']?.toString() ?? '')
        : null;
    if (raw is! Map ||
        raw['protocol'] != 'sko-payroll-adjustment-entry-v1' ||
        raw['ok'] != true ||
        raw['company_id'] != companyId ||
        raw['grant'] is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(raw['grant']) ||
        expiry == null ||
        !expiry.isAfter(DateTime.now()) ||
        expiry.isAfter(DateTime.now().add(const Duration(seconds: 905)))) {
      throw StateError('Secondary payroll adjustment proof unavailable');
    }
    _token = raw['grant'];
    _expiry = expiry;
    _timer = Timer(expiry.difference(DateTime.now()), invalidate);
    return true;
  }

  @override
  void invalidate() {
    final grant = _token,
        token = _identity == _current
            ? client.auth.currentSession?.accessToken
            : null;
    _epoch++;
    _token = null;
    _expiry = null;
    _timer?.cancel();
    _timer = null;
    if (grant != null && token != null) {
      unawaited(
        client
            .rpc(
              'close_payroll_adjustment_card_access60',
              params: {'p_access': grant},
            )
            .setHeader('Authorization', 'Bearer $token')
            .timeout(const Duration(seconds: 10))
            .then<void>((_) {}, onError: (_) {}),
      );
    }
    notifyListeners();
  }

  @override
  Future<void> close() async {
    invalidate();
    await _auth?.cancel();
    _auth = null;
    _prepared = false;
  }
}

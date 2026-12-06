import '../auth/secondary_biometric_device113.dart';
import 'dart:convert';
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/secondary_entry_access.dart';

/// Opaque server proof for the lifetime of the existing protected payroll page.
/// Passwords and grants are never persisted or written into payroll settings.
class CommonAllowanceEntryAccess extends SecondaryEntryAccess {
  CommonAllowanceEntryAccess(this.client, String? companyId)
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
  int _preparation = 0;
  bool _prepared = false;
  bool _suspended = false;
  String? get _current {
    final s = client.auth.currentSession;
    return s == null || s.isExpired ? null : '${s.user.id}/${s.accessToken}';
  }

  @override
  bool get requiredByServer => true;
  @override
  bool get isOpen =>
      !_suspended &&
      _prepared &&
      _token != null &&
      _identity == _current &&
      _expiry?.isAfter(DateTime.now()) == true;
  String get access {
    if (!isOpen) throw StateError('Secondary payroll entry required');
    return _token!;
  }

  @override
  Future<void> prepare() async {
    final preparation = ++_preparation;
    await _closeProof();
    if (preparation != _preparation) {
      throw StateError('Payroll preparation superseded');
    }
    final preparationEpoch = ++_epoch;
    if (_current == null) throw StateError('Authentication required');
    _identity = _current;
    _auth = client.auth.onAuthStateChange.listen(
      (event) {
        if (preparation != _preparation) {
          return;
        }
        final changed = event.session;
        final eventIdentity = changed == null
            ? null
            : '${changed.user.id}/${changed.accessToken}';
        if (eventIdentity != _identity || _identity != _current) invalidate();
      },
      onError: (_) {
        if (preparation == _preparation) {
          invalidate();
        }
      },
    );
    _companyId = _requestedCompany;
    if (_companyId == null) {
      final epoch = preparationEpoch,
          identity = _identity,
          token = client.auth.currentSession!.accessToken;
      final raw = await client
          .rpc('individual_common_allowance_entry_company')
          .setHeader('Authorization', 'Bearer $token')
          .timeout(const Duration(seconds: 25));
      if (epoch != _epoch ||
          identity != _current ||
          raw is! Map ||
          raw['protocol'] != 'sko-individual-common-entry-v1' ||
          raw['company_id'] is! String ||
          !RegExp(
            r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
          ).hasMatch(raw['company_id'])) {
        throw StateError('Company context unavailable');
      }
      _companyId = raw['company_id'] as String;
    }
    if (preparation != _preparation ||
        preparationEpoch != _epoch ||
        _identity != _current) {
      throw StateError('Payroll preparation superseded');
    }
    _prepared = true;
  }

  @override
  Future<void> prepareForPasswordAttempt() async {
    final attempt = _current;
    if (attempt == null) throw StateError('Reopen the payroll page');
    if (!_prepared || _identity != attempt) {
      // A newly submitted password may recover only this same account context.
      final actor = client.auth.currentUser?.id;
      if (_identity != null && !_identity!.startsWith('$actor/')) {
        throw StateError('Reopen the payroll page');
      }
      await prepare();
    }
    if (!_prepared || _identity != attempt || _current != attempt) {
      throw StateError('Reopen the payroll page');
    }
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
    if ((password != null && password.isEmpty)) {
      throw StateError('Reopen the payroll page');
    }
    if (!_prepared || _identity != _current) {
      await prepareForPasswordAttempt();
    }
    if (!_prepared || _identity != _current) {
      throw StateError('Reopen the payroll page');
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
                  'p_scope': 'common_allowance',
                },
              )
              .setHeader('Authorization', 'Bearer $token')
              .timeout(const Duration(seconds: 25))
        : biometricReason != null
        ? await SecondaryBiometricDevice113.open(
            client,
            companyId,
            'common_allowance',
            biometricReason,
          )
        : await client
              .rpc(
                'open_individual_common_allowance_access',
                params: {'p_company_id': companyId, 'p_password': password},
              )
              .setHeader('Authorization', 'Bearer $token')
              .timeout(const Duration(seconds: 25));
    if (epoch != _epoch || identity != _current) {
      throw StateError('Payroll session changed');
    }
    if (raw is Map &&
        raw['protocol'] == 'sko-individual-common-entry-v1' &&
        raw['ok'] == false &&
        raw['error'] == 'invalid_password') {
      return false;
    }
    final expiry = raw is Map
        ? DateTime.tryParse(raw['expires_at']?.toString() ?? '')
        : null;
    if (raw is! Map ||
        raw['protocol'] != 'sko-individual-common-entry-v1' ||
        raw['ok'] != true ||
        raw['company_id'] != companyId ||
        raw['grant'] is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(raw['grant']) ||
        expiry == null ||
        !expiry.isAfter(DateTime.now()) ||
        expiry.isAfter(DateTime.now().add(const Duration(seconds: 905)))) {
      throw StateError('Secondary payroll proof unavailable');
    }
    _token = raw['grant'];
    _expiry = expiry;
    _timer = Timer(expiry.difference(DateTime.now()), invalidate);
    return true;
  }

  @override
  bool get canResumeAfterBackground => true;
  @override
  bool get isSuspended => _suspended;

  @override
  void suspendForBackground() {
    if (_suspended &&
        _identity == _current &&
        _expiry?.isAfter(DateTime.now()) == true) {
      _epoch++;
      notifyListeners();
      return;
    }
    if (!isOpen) {
      invalidate();
      return;
    }
    _epoch++;
    _suspended = true;
    notifyListeners();
  }

  @override
  Future<bool> resumeAfterBackground() async {
    final expiry = _expiry, grant = _token;
    if (!_suspended ||
        !_prepared ||
        _identity != _current ||
        grant == null ||
        expiry?.isAfter(DateTime.now()) != true) {
      invalidate();
      return false;
    }
    final epoch = _epoch, identity = _identity;
    final session = client.auth.currentSession!;
    try {
      final payload =
          jsonDecode(
                utf8.decode(
                  base64Url.decode(
                    base64Url.normalize(session.accessToken.split('.')[1]),
                  ),
                ),
              )
              as Map;
      final sid = payload['session_id'];
      if (sid is! String || sid.isEmpty) {
        throw StateError('Session unavailable');
      }
      final raw = await client
          .rpc(
            'resume_individual_payroll_entry76',
            params: {'p_company_id': companyId, 'p_access': grant},
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .timeout(const Duration(seconds: 25));
      if (epoch != _epoch ||
          identity != _current ||
          !_suspended ||
          expiry!.isAfter(DateTime.now()) != true ||
          raw is! Map ||
          raw['protocol'] != 'sko-individual-payroll-resume-v1' ||
          raw['ok'] != true ||
          raw['actor_id'] != session.user.id ||
          raw['session_id'] != sid ||
          raw['company_id'] != companyId ||
          !const ['read', 'edit'].contains(raw['access']) ||
          DateTime.tryParse(raw['expires_at']?.toString() ?? '') != expiry) {
        throw StateError('Secondary entry changed');
      }
      _suspended = false;
      notifyListeners();
      return true;
    } catch (_) {
      // A late failed request must not revoke a newer proof or resume attempt.
      if (epoch == _epoch) invalidate();
      return false;
    }
  }

  @override
  void invalidate() {
    final grant = _token,
        token = _identity == _current
            ? client.auth.currentSession?.accessToken
            : null;
    _epoch++;
    _suspended = false;
    _token = null;
    _expiry = null;
    _timer?.cancel();
    _timer = null;
    if (grant != null && token != null) {
      unawaited(
        client
            .rpc(
              'close_individual_common_allowance_access',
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
    _preparation++;
    await _closeProof();
  }

  Future<void> _closeProof() async {
    // Detach before awaiting so an older cancellation cannot clear a newer
    // preparation's subscription or mark its prepared state false afterwards.
    final auth = _auth;
    _auth = null;
    _prepared = false;
    invalidate();
    await auth?.cancel();
  }
}

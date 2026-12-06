import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/app_auth_mutation_gateway.dart';
import '../auth/secondary_reset_session_guard.dart';

/// A single image operation never borrows a successor SDK session's credentials.
class ProfileImageUploadScope141 {
  ProfileImageUploadScope141(this.client, {this.isCurrent}) {
    final captured = client.auth.currentSession;
    final capturedIdentity = SecondaryResetSessionGuard.identityOf(captured);
    if (captured == null || capturedIdentity == null) {
      throw StateError('ログインが必要です。');
    }
    session = captured;
    actor = captured.user.id;
    identity = capturedIdentity;
    _owner = AppAuthMutationGateway.forClient(client);
    _guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
      onInvalidated: () => _invalidated = true,
    );
  }
  final SupabaseClient client;
  final bool Function()? isCurrent;
  late final Session session;
  late final String actor, identity;
  late final AppAuthMutationGateway _owner;
  late final SecondaryResetSessionGuard _guard;
  int? _epoch;
  bool _closed = false, _invalidated = false;
  String get authorization => 'Bearer ${session.accessToken}';
  Never _deny() {
    _invalidated = true;
    throw StateError('ログイン状態が変わりました。画面を開き直してください。');
  }

  void checkNow() {
    if (_closed ||
        _invalidated ||
        !_guard.isCurrent ||
        !identical(session, client.auth.currentSession) ||
        SecondaryResetSessionGuard.identityOf(client.auth.currentSession) !=
            identity ||
        (_epoch != null && !_owner.isExternalFlowCurrent(_epoch!))) {
      _deny();
    }
    try {
      if (isCurrent?.call() == false) _deny();
    } catch (_) {
      _deny();
    }
  }

  Future<void> ready() async {
    checkNow();
    final value = await _owner.externalFlowAdmission();
    if (value == null) _deny();
    _epoch = value;
    await check();
  }

  Future<void> check() async {
    checkNow();
    await _guard.checkAfterQueuedEvents();
    checkNow();
  }

  StorageFileApi bucket(String name) =>
      client.storage.from(name).setHeader('Authorization', authorization);
  bool ownsPath(String path) =>
      path.startsWith('$actor/') &&
      !path.contains('\\') &&
      !path.contains('\u0000') &&
      !path.split('/').any((p) => p.isEmpty || p == '.' || p == '..');
  Future<void> close() async {
    _closed = true;
    await _guard.close();
  }
}

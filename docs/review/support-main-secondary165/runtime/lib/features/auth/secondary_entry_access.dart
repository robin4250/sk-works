import 'package:flutter/foundation.dart';

/// Optional server authorization for one protected page lifetime.
/// It must never retain the password or use a local biometric boolean as a
/// server-side authorization credential.
abstract class SecondaryEntryAccess extends ChangeNotifier {
  bool get requiredByServer;
  bool get isOpen;
  bool get supportsDeviceBiometric => false;
  bool? get configuredOverride => null;
  String? get passwordLabel => null;
  Future<bool> unlockWithVerifiedMain165() async => false;
  Future<bool> unlockWithDeviceBiometric(String reason) async => false;
  Future<void> prepare();
  Future<bool> unlock(String password);
  Future<void> prepareForPasswordAttempt() async {}
  // Default remains destructive for protected pages without a server resume contract.
  bool get canResumeAfterBackground => false;
  bool get isSuspended => false;
  void suspendForBackground() => invalidate();
  Future<bool> resumeAfterBackground() async => false;
  void invalidate();
  Future<void> close();
}

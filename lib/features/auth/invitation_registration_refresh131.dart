import 'package:flutter/foundation.dart';

/// A notification asks the gate to reread server approval; it never unlocks it.
final invitationRegistrationRefresh131 = ValueNotifier<int>(0);
void requestInvitationRegistrationRefresh131() {
  invitationRegistrationRefresh131.value++;
}

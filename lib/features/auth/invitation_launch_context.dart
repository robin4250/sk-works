import '../support/support_invitation_route147.dart';
import 'invitation_installation_destination.dart';

/// Keeps only supported invitation routes across Flutter's initial hash cleanup.
/// A newly opened invitation always replaces a previously cached invitation.
String? resolveInvitationLaunchFragment(Uri launchUri, String? storedFragment) {
  bool supported(String fragment) =>
      supportInvitationToken147(
            Uri.https('app.skojapan.com', '/').replace(fragment: fragment),
          ) !=
          null ||
      RegExp(r'^/?[?]guide_invite=([0-9a-f-]{36})$').hasMatch(fragment) ||
      RegExp(
        r'^/?[?](customer|subcontractor|sko|work_pass)_invite=([a-f0-9]{48})$',
      ).hasMatch(fragment);
  if (supported(launchUri.fragment)) return launchUri.fragment;
  // An explicit malformed link must never revive another cached recipient.
  if (hasInvitationGuideRequest(launchUri) ||
      isSupportInvitationRoute147(launchUri)) {
    return null;
  }
  return storedFragment != null && supported(storedFragment)
      ? storedFragment
      : null;
}

/// Shared by routes created during one app launch, including auth-boundary resets.
class InvitationGuideLifecycle {
  InvitationGuideLifecycle({
    this.installationDestination,
    this.expiresAt,
    this.invitationUsed = false,
  });
  final DateTime? expiresAt;
  final bool invitationUsed;
  final InvitationInstallationDestination? installationDestination;
  bool completed = false;
}

/// Marks explicit guide attempts, including malformed/expired invitation codes.
bool hasInvitationGuideRequest(Uri uri) =>
    RegExp(r'(^|[?&])guide_invite(?:=|&|$)').hasMatch(uri.fragment);

bool validEmployeeGuideContext(Object? info) =>
    info is Map &&
    (info['kind'] == 'employee' || info['kind'] == 'admin') &&
    info['sender'] is String &&
    (info['sender'] as String).trim().isNotEmpty;

/// Separate path on the existing registered scheme; never consumes OAuth data.
Uri? employeeRegistrationLaunchUri(Uri uri) {
  if (uri.scheme != 'com.skworks.sko' ||
      uri.host != 'login-callback' ||
      uri.path != '/employee-registration' ||
      uri.fragment.isNotEmpty ||
      uri.queryParametersAll.keys.any(
        (k) => k != 'guide_invite' && k != 'lang',
      ) ||
      uri.queryParametersAll.values.any((v) => v.length != 1)) {
    return null;
  }
  final code = uri.queryParameters['guide_invite'];
  if (code == null ||
      !RegExp(
        r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$',
      ).hasMatch(code)) {
    return null;
  }
  final language = uri.queryParameters['lang'];
  if (language != null && language != 'ja' && language != 'en') return null;
  return Uri.https(
    'app.skojapan.com',
    '/',
    language == null ? null : {'lang': language},
  ).replace(fragment: '/?guide_invite=$code');
}

bool isEmployeeRegistrationLinkRoute(Uri uri) =>
    uri.scheme == 'com.skworks.sko' &&
    uri.host == 'login-callback' &&
    uri.path == '/employee-registration';

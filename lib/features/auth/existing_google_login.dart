import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/supabase_backend.dart';
import 'app_auth_mutation_gateway.dart';

/// Uses the existing provider and an allowlisted platform callback. This does not
/// create an application company, grant a role, link identities, or set passwords.
class ExistingGoogleLogin {
  ExistingGoogleLogin(this.client, {this.provider = OAuthProvider.google});

  final SupabaseClient client;
  final OAuthProvider provider;

  /// Source-only Mac entry; callback and Auth pre-write policy remain release gates.
  static const macEnabled = bool.fromEnvironment(
    'SKO_MAC_EXISTING_GOOGLE_LOGIN_ENABLED',
    defaultValue: false,
  );
  static const androidEnabled = bool.fromEnvironment(
    'SKO_ANDROID_EXISTING_GOOGLE_LOGIN_ENABLED',
    defaultValue: false,
  );
  static const webEnabled = bool.fromEnvironment(
    'SKO_WEB_EXISTING_GOOGLE_LOGIN_ENABLED',
    defaultValue: false,
  );
  static const androidAppleEnabled = bool.fromEnvironment(
    'SKO_ANDROID_REGISTERED_APPLE_LOGIN_ENABLED',
    defaultValue: false,
  );
  static const nativeRedirect = 'com.skworks.sko://login-callback/';
  static const webRedirect = 'https://app.skojapan.com/';
  static bool get supportedPlatform => kIsWeb
      ? webEnabled
      : (defaultTargetPlatform == TargetPlatform.iOS ||
            (defaultTargetPlatform == TargetPlatform.android &&
                androidEnabled) ||
            (defaultTargetPlatform == TargetPlatform.macOS && macEnabled));

  static ExistingGoogleLogin? maybeCreate({
    OAuthProvider provider = OAuthProvider.google,
  }) => SupabaseBackend.isInitialized
      ? ExistingGoogleLogin(SupabaseBackend.client, provider: provider)
      : null;

  Session? get currentSession => client.auth.currentSession;
  Stream<AuthState> get changes => client.auth.onAuthStateChange;

  Future<bool> launch() async {
    if (provider != OAuthProvider.google && provider != OAuthProvider.apple) {
      throw UnsupportedError('Unsupported existing-account provider');
    }
    if (provider == OAuthProvider.apple &&
        (kIsWeb ||
            defaultTargetPlatform != TargetPlatform.android ||
            !androidAppleEnabled)) {
      throw UnsupportedError('Verified Android Apple callback is required');
    }
    if (!supportedPlatform) {
      throw UnsupportedError('Verified Google callback is required');
    }
    final owner = AppAuthMutationGateway.forClient(client);
    final epoch = await owner.externalFlowAdmission();
    if (epoch == null || !owner.isExternalFlowCurrent(epoch)) {
      throw StateError('Authentication operation already in progress.');
    }
    final response = await client.auth.getOAuthSignInUrl(
      provider: provider,
      redirectTo: kIsWeb ? webRedirect : nativeRedirect,
      queryParams: provider == OAuthProvider.google
          ? const {'prompt': 'select_account'}
          : const {},
    );
    // Pinned SDK iOS launch semantics: platformDefault and _self. Recheck after
    // PKCE storage awaits, immediately before the native handoff.
    if (!owner.isExternalFlowCurrent(epoch)) {
      throw StateError('Authentication changed before browser launch.');
    }
    final launched = await launchUrl(
      Uri.parse(response.url),
      mode: kIsWeb || defaultTargetPlatform == TargetPlatform.iOS
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      webOnlyWindowName: '_self',
    );
    if (!owner.isExternalFlowCurrent(epoch)) {
      throw StateError('Authentication changed during browser launch.');
    }
    return launched;
  }

  Future<bool> hasExistingMembership(Session session) async {
    final owner = AppAuthMutationGateway.forClient(client);
    final epoch = await owner.externalFlowAdmission();
    bool current() =>
        epoch != null &&
        owner.isExternalFlowCurrent(epoch) &&
        currentSession?.user.id == session.user.id &&
        currentSession?.accessToken == session.accessToken;
    if (!current()) return false;
    final rows = await client
        .from('company_members')
        .select('company_id')
        .eq('user_id', session.user.id)
        .limit(1)
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    // The client-lifetime gateway observer stays subscribed through return,
    // avoiding a per-read cancellation await that could lose SDK A→B→A history.
    await Future<void>.value();
    return rows.isNotEmpty && current();
  }
}

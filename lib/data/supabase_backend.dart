import 'package:flutter/foundation.dart';
import '../branding/company_logo113.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../features/auth/app_auth_logout_persistence.dart';
import '../features/auth/app_auth_mutation_gateway.dart';

class SupabaseBackendConfig {
  const SupabaseBackendConfig._();

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}

class SupabaseBackend {
  const SupabaseBackend._();

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initializeIfConfigured({http.Client? httpClient}) async {
    if (_initialized || !SupabaseBackendConfig.isConfigured) {
      return;
    }

    await _initialize(
      url: SupabaseBackendConfig.url,
      publishableKey: SupabaseBackendConfig.publishableKey,
      httpClient: httpClient,
    );
  }

  /// Test SDK routing with the same persistence and auth guards, using only
  /// caller-provided synthetic endpoints and an intercepted HTTP transport.
  @visibleForTesting
  static Future<void> initializeForTesting({
    required String url,
    required String publishableKey,
    required http.Client httpClient,
  }) async {
    if (_initialized) return;
    await _initialize(url: url, publishableKey: publishableKey, httpClient: httpClient);
  }

  static Future<void> _initialize({
    required String url,
    required String publishableKey,
    http.Client? httpClient,
  }) async {
    final persistence = AppAuthLogoutPersistence.forProject(
      url,
    );
    await Supabase.initialize(
      url: url,
      publishableKey: publishableKey,
      authOptions: FlutterAuthClientOptions(localStorage: persistence),
      httpClient: httpClient,
    );
    AppAuthMutationGateway.bindPersistence(client, persistence);
    _initialized = true;
    CompanyLogo113.bind();
  }
}

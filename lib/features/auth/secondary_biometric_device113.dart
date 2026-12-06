import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A separate, revocable device credential. The secondary password is never
/// persisted. Native storage releases the credential only after OS biometrics.
class SecondaryBiometricDevice113 {
  static const channel = MethodChannel('sko.secondary_biometric113');
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  static Future<bool> isRegistered(String actor) async =>
      supported &&
      await channel.invokeMethod<bool>('contains', {'actor': actor}) == true;

  static Future<void> enroll(SupabaseClient client, String password) async {
    final session = client.auth.currentSession;
    if (!supported || session == null || session.isExpired) return;
    final actor = session.user.id, token = session.accessToken;
    final device = await channel.invokeMethod<String>('device', {
      'actor': actor,
    });
    if (device == null || client.auth.currentSession?.accessToken != token) {
      throw StateError('Authentication changed');
    }
    final result = await client
        .rpc(
          'register_secondary_biometric113',
          params: {'p_device_id': device, 'p_password': password},
        )
        .setHeader('Authorization', 'Bearer $token')
        .timeout(const Duration(seconds: 25));
    if (client.auth.currentSession?.accessToken != token ||
        result is! Map ||
        result['ok'] != true ||
        result['protocol'] != 'sko-secondary-device-v1' ||
        result['credential'] is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(result['credential'])) {
      throw StateError('Device registration failed');
    }
    await channel.invokeMethod<void>('store', {
      'actor': actor,
      'credential': result['credential'],
    });
  }

  static Future<Object?> openMain165(
    SupabaseClient client,
    String reason,
  ) async {
    final session = client.auth.currentSession;
    if (!supported || session == null || session.isExpired) {
      throw StateError('Authentication required');
    }
    final token = session.accessToken;
    final proof = await channel.invokeMapMethod<String, dynamic>('read', {
      'actor': session.user.id,
      'reason': reason,
    });
    if (proof == null || client.auth.currentSession?.accessToken != token) {
      throw StateError('Authentication changed');
    }
    return client
        .rpc(
          'open_main_secondary_biometric165',
          params: {
            'p_device_id': proof['device'],
            'p_credential': proof['credential'],
          },
        )
        .setHeader('Authorization', 'Bearer $token')
        .timeout(const Duration(seconds: 25));
  }

  static Future<Object?> open(
    SupabaseClient client,
    String companyId,
    String scope,
    String reason,
  ) async {
    final session = client.auth.currentSession;
    if (!supported || session == null || session.isExpired) {
      throw StateError('Authentication required');
    }
    final actor = session.user.id, token = session.accessToken;
    final proof = await channel.invokeMapMethod<String, dynamic>('read', {
      'actor': actor,
      'reason': reason,
    });
    if (proof == null || client.auth.currentSession?.accessToken != token) {
      throw StateError('Authentication changed');
    }
    return client
        .rpc(
          'open_secondary_biometric113',
          params: {
            'p_company_id': companyId,
            'p_scope': scope,
            'p_device_id': proof['device'],
            'p_credential': proof['credential'],
          },
        )
        .setHeader('Authorization', 'Bearer $token')
        .timeout(const Duration(seconds: 25));
  }
}

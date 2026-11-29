import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/personal_profile_field.dart';
import '../auth/secondary_reset_session_guard.dart';

class PersonalProfileFieldsRepository {
  PersonalProfileFieldsRepository(this.client)
    : identity = SecondaryResetSessionGuard.identityOf(
        client.auth.currentSession,
      );
  final SupabaseClient client;
  final String? identity;
  Session _check() {
    final session = client.auth.currentSession;
    if (session == null ||
        identity == null ||
        identity != SecondaryResetSessionGuard.identityOf(session)) {
      throw StateError('ログイン状態が変わりました。画面を開き直してください。');
    }
    return session;
  }

  Future<List<PersonalProfileField>> load() async {
    final session = _check();
    final raw = await client
        .rpc('own_profile_fields76')
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    _check();
    return PersonalProfileField.parse(raw);
  }

  Future<List<PersonalProfileField>> friendFields(String userId) async {
    final session = _check();
    final raw = await client
        .rpc('friend_profile_fields76', params: {'p_user_id': userId})
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    _check();
    return PersonalProfileField.parse(raw, publicProjection: true);
  }

  Future<List<PersonalProfileField>> save(
    List<PersonalProfileField> fields,
  ) async {
    final session = _check();
    final normalized = PersonalProfileField.parse(
      fields.map((e) => e.toJson()).toList(),
    );
    final raw = await client
        .rpc(
          'save_profile_fields76',
          params: {'p_fields': normalized.map((e) => e.toJson()).toList()},
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    _check();
    return PersonalProfileField.parse(raw);
  }
}

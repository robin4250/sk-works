import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/secondary_reset_session_guard.dart';
import '../daily_reports/personal_report_signature_store133.dart';
import 'profile_signature_card139.dart';

class SupabaseProfileSignatureAccess139 implements ProfileSignatureAccess139 {
  SupabaseProfileSignatureAccess139(this.client, this.companyId);
  final SupabaseClient client;
  final String companyId;
  String? _scope(Session? session) {
    final sid = SecondaryResetSessionGuard.identityOf(session);
    return sid == null || companyId.isEmpty ? null : '$sid/$companyId';
  }

  @override
  String? get scope => _scope(client.auth.currentSession);
  @override
  Stream<String?> get changes => client.auth.onAuthStateChange.map(
    (event) =>
        event.event == AuthChangeEvent.signedOut ? null : _scope(event.session),
  );
  @override
  Future<PersonalReportSignatureStore133> loadStore() async =>
      PersonalReportSignatureStore133(await SharedPreferences.getInstance());
  @override
  Future<ProfileSignatureIdentity139?> loadIdentity() async {
    final session = client.auth.currentSession;
    final before = scope;
    if (session == null || before == null) return null;
    final rows = await client
        .from('workers')
        .select('id,company_id,name')
        .eq('company_id', companyId)
        .eq('user_id', session.user.id)
        .eq('status', 'active')
        .limit(2)
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (scope != before) throw StateError('session_changed');
    if (rows.length != 1) return null;
    final row = rows.single;
    final name = row['name'];
    if (row['company_id'] != companyId ||
        name is! String ||
        name.trim().isEmpty ||
        row['id'] is! String) {
      return null;
    }
    return ProfileSignatureIdentity139(
      actor: session.user.id,
      company: companyId,
      worker: row['id'] as String,
      name: name.trim(),
    );
  }
}

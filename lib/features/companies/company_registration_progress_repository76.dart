import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import 'company_registration_progress76.dart';

class CompanyRegistrationProgressRepository76 {
  CompanyRegistrationProgressRepository76(
    this.client, {
    required this.companyId,
  });
  final SupabaseClient client;
  final String companyId;
  static CompanyRegistrationProgressRepository76? maybeCreate(
    String? companyId,
  ) {
    if (!SupabaseBackend.isInitialized ||
        !CompanyRegistrationProgress76.isUuid(companyId)) {
      return null;
    }
    return CompanyRegistrationProgressRepository76(
      SupabaseBackend.client,
      companyId: companyId!,
    );
  }

  Future<CompanyRegistrationWorkspace76> load() async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('Company invitation session unavailable.');
    }
    final actor = session.user.id, token = session.accessToken;
    Object? result;
    try {
      result = await client
          .rpc(
            'company_registration_progress132',
            params: {'p_company_id': companyId},
          )
          .setHeader('Authorization', 'Bearer $token');
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202') rethrow;
      result = await client
          .rpc(
            'company_registration_progress107',
            params: {'p_company_id': companyId},
          )
          .setHeader('Authorization', 'Bearer $token');
    }
    final current = client.auth.currentSession;
    if (current == null ||
        current.isExpired ||
        current.accessToken != token ||
        current.user.id != actor) {
      throw StateError('Company invitation session changed.');
    }
    return CompanyRegistrationWorkspace76.fromJson(
      result,
      expectedCompany: companyId,
      expectedActor: actor,
    );
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';

import '../home/home_membership_repository.dart';

/// Selected before an operation, never as a retry after a failed V2 write.
/// A form stays bound to the original authenticated session and explicit company.
class LegacyOwnerRoute61 {
  LegacyOwnerRoute61(
    this.client, {
    required this.companyId,
    required this.card,
  });
  final SupabaseClient client;
  final String companyId;
  final String card;
  String? _boundToken;

  void checkCurrent() {
    if (_boundToken == null ||
        client.auth.currentSession?.accessToken != _boundToken) {
      throw StateError('ログイン状態が変わりました。画面を開き直してください');
    }
  }

  Future<String> verify() async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || companyId.isEmpty) {
      throw StateError('ログイン状態と会社を確認してください');
    }
    final token = session.accessToken;
    if (_boundToken != null && _boundToken != token) {
      throw StateError('ログイン状態が変わりました。画面を開き直してください');
    }
    _boundToken = token;
    void current() {
      if (client.auth.currentSession?.accessToken != token) {
        throw StateError('ログイン状態が変わりました。画面を開き直してください');
      }
    }

    final memberships = await client
        .from('company_members')
        .select('company_id,role')
        .eq('company_id', companyId)
        .eq('user_id', session.user.id)
        .isFilter('employment_ended_at', null)
        .limit(2)
        .setHeader('Authorization', 'Bearer $token');
    current();
    if (memberships.length != 1 ||
        memberships.single['company_id'] != companyId ||
        !const ['owner', 'admin'].contains(memberships.single['role'])) {
      throw StateError('この会社の管理者権限を確認できません');
    }
    final raw = await client
        .rpc('my_member_card_access', params: {'p_company_id': companyId})
        .setHeader('Authorization', 'Bearer $token');
    current();
    final availability = HomeModuleAvailability.fromResponse(raw, companyId);
    if (!availability.verified || availability.advertisedCards.contains(card)) {
      throw StateError('機能の提供状態が変わりました。画面を開き直してください');
    }
    return token;
  }
}

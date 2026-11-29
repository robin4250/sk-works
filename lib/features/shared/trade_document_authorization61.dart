import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/language_controller.dart';
import '../auth/secondary_reset_session_guard.dart';

/// A server receipt for this company, card and captured SDK session.
void verifyTradeDocumentAuthorization61(
  SupabaseClient client,
  String companyId,
  Object? raw, {
  required bool editing,
}) {
  final actor = client.auth.currentUser?.id;
  final session = client.auth.currentSession;
  final identity = SecondaryResetSessionGuard.identityOf(session);
  const keys = {
    'contract_version',
    'actor_id',
    'session_id',
    'company_id',
    'card',
    'role',
    'access',
    'can_edit',
    'can_administer',
  };
  if (actor == null ||
      session == null ||
      session.isExpired ||
      identity == null ||
      raw is! Map ||
      raw.length != keys.length ||
      !keys.every(raw.containsKey) ||
      raw['contract_version'] != 2 ||
      raw['actor_id'] != actor ||
      raw['company_id'] != companyId ||
      raw['session_id'] != identity.substring(actor.length + 1) ||
      raw['card'] != 'trade_documents' ||
      !const {'owner', 'admin', 'manager', 'viewer'}.contains(raw['role']) ||
      !const {'read', 'edit'}.contains(raw['access']) ||
      raw['can_edit'] != (raw['access'] == 'edit') ||
      raw['can_administer'] != const {'owner', 'admin'}.contains(raw['role']) ||
      (editing && raw['access'] != 'edit')) {
    throw StateError(
      SkoLanguageController.isEnglish
          ? 'Document access changed. Reopen this page.'
          : '書類の権限が変わりました。画面を開き直してください。',
    );
  }
}

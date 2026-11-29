String siteOrderEndpoint64(String action, {required bool outgoing}) {
  const readActions = {
    'targets',
    'list',
    'site_history',
    'detail',
    'archive_payload',
    'archive',
  };
  final base = readActions.contains(action)
      ? 'site-order-workflow'
      : 'site-order-workflow-write64';
  return outgoing ? '$base/outgoing' : base;
}

/// Package-bound receipt; general write access cannot grant recipient actions.
bool siteOrderRecipientCanWrite64(
  Object? raw, {
  required String actorId,
  required String sessionId,
  required String companyId,
  required String role,
  required String packageId,
}) {
  const keys = {
    'contract_version',
    'workflow_contract_version',
    'actor_id',
    'session_id',
    'company_id',
    'role',
    'package_id',
    'complete_qualified',
    'can_write',
  };
  final id = RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$');
  return raw is Map &&
      raw.length == keys.length &&
      raw.keys.every(keys.contains) &&
      raw['contract_version'] is int &&
      raw['contract_version'] == 2 &&
      raw['workflow_contract_version'] is int &&
      raw['workflow_contract_version'] == 2 &&
      [actorId, sessionId, companyId, packageId].every(
        (v) => id.hasMatch(v) && v != '00000000-0000-0000-0000-000000000000',
      ) &&
      const {'owner', 'admin', 'manager'}.contains(role) &&
      raw['actor_id'] == actorId &&
      raw['session_id'] == sessionId &&
      raw['company_id'] == companyId &&
      raw['role'] == role &&
      raw['package_id'] == packageId &&
      raw['complete_qualified'] == true &&
      raw['can_write'] == true;
}

/// Receipt for the complete site workflow, separate from standalone generation.
class SiteOrderWorkflowAccess64 {
  const SiteOrderWorkflowAccess64._({
    required this.completeQualified,
    required this.canCreate,
    required this.canMutate,
    required this.canEditSaved,
    required this.canDeleteSaved,
  });

  final bool completeQualified;
  final bool canCreate;
  final bool canMutate;
  final bool canEditSaved;
  final bool canDeleteSaved;

  factory SiteOrderWorkflowAccess64.decode(
    Object? raw, {
    required String actorId,
    required String sessionId,
    required String companyId,
    required String role,
  }) {
    const keys = {
      'contract_version',
      'workflow_contract_version',
      'actor_id',
      'session_id',
      'company_id',
      'role',
      'complete_qualified',
      'can_create',
      'can_mutate',
      'can_edit_saved',
      'can_delete_saved',
    };
    const flags = {
      'complete_qualified',
      'can_create',
      'can_mutate',
      'can_edit_saved',
      'can_delete_saved',
    };
    final id = RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$');
    if (raw is! Map ||
        raw.length != keys.length ||
        !raw.keys.every(keys.contains) ||
        raw['contract_version'] is! int ||
        raw['contract_version'] != 2 ||
        raw['workflow_contract_version'] is! int ||
        raw['workflow_contract_version'] != 2 ||
        ![actorId, sessionId, companyId].every(id.hasMatch) ||
        raw['actor_id'] != actorId ||
        raw['session_id'] != sessionId ||
        raw['company_id'] != companyId ||
        raw['role'] != role ||
        !const {'owner', 'admin', 'manager', 'viewer'}.contains(role) ||
        !flags.every((key) => raw[key] is bool) ||
        (role == 'viewer' &&
            const {
              'can_create',
              'can_mutate',
              'can_edit_saved',
              'can_delete_saved',
            }.any((key) => raw[key] == true)) ||
        (raw['complete_qualified'] != true &&
            flags.any((key) => raw[key] == true)) ||
        (raw['can_mutate'] != true &&
            const {
              'can_create',
              'can_edit_saved',
              'can_delete_saved',
            }.any((key) => raw[key] == true))) {
      throw StateError('注文書の利用状態を確認できません。');
    }
    return SiteOrderWorkflowAccess64._(
      completeQualified: raw['complete_qualified'] as bool,
      canCreate: raw['can_create'] as bool,
      canMutate: raw['can_mutate'] as bool,
      canEditSaved: raw['can_edit_saved'] as bool,
      canDeleteSaved: raw['can_delete_saved'] as bool,
    );
  }
}

// Explicit FUTURE complete-v2 client protocol fixture only. This never upgrades
// the deployed read-v1/standalone master receipt, and is not server qualification.
Map<String, dynamic> completeSiteOrderFixture64({
  required String actor,
  required String company,
  required String session,
  required String role,
}) => {
  'contract_version': 2,
  'workflow_contract_version': 2,
  'actor_id': actor,
  'session_id': session,
  'company_id': company,
  'role': role,
  'complete_qualified': true,
  'can_create': true,
  'can_mutate': true,
  'can_edit_saved': true,
  'can_delete_saved': true,
};

Map<String, dynamic> readOnlySiteOrderFixture63({
  required String actor,
  required String company,
  required String session,
  required String role,
}) => {
  'contract_version': 1,
  'workflow_contract_version': 1,
  'actor_id': actor,
  'session_id': session,
  'company_id': company,
  'role': role,
  'master_enabled': false,
  'can_read': true,
  'can_create': false,
  'can_mutate': false,
};

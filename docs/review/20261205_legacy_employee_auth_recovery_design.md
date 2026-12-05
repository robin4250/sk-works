# Legacy employee invitation recovery — review-only design

## Confirmed read-only observations
- Pending employee invitation; valid expiration; exact existing worker/company/Auth binding.
- Legacy registration type; no completed identity verification, submission or approval.
- Existing placeholder predicate returns false.
- Latest generation has a matching applied initial-password rotation record; no unknown Auth change.
- Prior rotation eligibility candidate changes the affected owner/admin decision from false to true, without changing global account access.

## Required design
Do NOT extend employee_placeholder131 to accept a historical rotation as a substitute for current proof. Historical rotation proves provenance, not current possession. Existing 48-character invitation token alone must not become a password reset credential for an account lacking the existing placeholder proof.
Use a narrowly scoped administrator recovery operation with fresh reauthentication, target/company/worker/Auth binding, single-use operation, and existing generation/commit guard. Deliver fresh initial credentials only through the established authorized channel. Require proof of that credential through the existing legacy login path before accepting a new password. Retain invitation final approval and the global pending-registration access gate.

## Integration blockers
- Check that legacy login and prepare_legacy_invitation131 can operate for a pending user without granting ordinary access.
- Verify whether the current 48-character invite can be reused safely or must be rotated by the authorized issuer.
- Verify Auth trigger ordering, generation marker, and rollback when a password update succeeds but registration preparation fails.
- Do not synthesize creation tickets, app_metadata, approval rows or password hashes for the existing account.

## Acceptance tests
Positive: exact legacy employee, valid invite, current fresh credential, correct admin reauthentication, successful prepare and pending approval.
Negative: leaked invitation alone, incorrect or previous credential, wrong phone/company/worker, expired/replayed invite, existing member, retired employee, deleted/banned/anonymous account, unclassified password change, concurrent rotation, stale generation, unauthorized admin, interrupted Auth request.
Confirm ordinary business data remains inaccessible until authorized final approval. Preserve worker ID, historical attendance/payroll, RLS and grants.
No production changes or end-to-end verification performed.

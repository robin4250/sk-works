# Legacy employee onboarding recovery149

The legacy account already exists, so a 48-character invitation must not reset its password. This change restores exact owner/admin reissue eligibility while preserving the pending-registration business-access restriction and original IDs.

The existing reissue operation retains live administrator session, company/worker/Auth binding, one-use operation, generation and deferred commit guards. Newly generated initial credentials use the `SKO-B-` format accepted by the existing Android/iOS/Web first-access screen. The first-login gateway verifies the current credential through GoTrue and the exact active invitation/worker/Auth relationship. Existing bootstrap aliases remain supported.

The preparation broker verifies that current credential before obtaining an invitation alias. Its Auth update submits password and invitation metadata in the same transaction, so a failed invitation guard rolls back the password change. It never turns rotation history into placeholder proof, never grants membership before approval, and never recreates an account. The already deployed resource-handover141 helper is retained to avoid reverting company handover behavior while integrating the repair onto current main.

Validation completed locally:
- 28 Node checks: current/incorrect credential, wrong binding, existing-account password preservation, bootstrap compatibility, no invite-only reset, single update and uncertain-result withholding.
- 28 PostgreSQL checks using the exact reviewed rotation eligibility definition: valid pending legacy compatibility; expired/rejected/foreign/retired/deleted/banned/anonymous/used/incomplete bindings denied; global pending business access still denied.
- Six native real-GoTrue/PostgreSQL transaction checks using the production invitation Auth guard, readiness trigger and deferred phone guard. Wrong/expired invitation and deferred failure preserve the valid password; success retains the same Auth ID and remains pending company approval. The real-GoTrue proof also installs the production invitation readiness function; notification recipients use an empty isolated fixture. This is not production-wide RLS proof.

Production server repair deployed: SQL eligibility compatibility plus employee-first-login v27, preparation broker v4 and reissue v7, all retaining verify_jwt=true. The affected pending worker is eligible for an authorized administrator reissue while normal business access remains false. No employee password, phone, invitation code, Auth ID or other real-person data is stored in this document or the tests.

Still required: normal administrator reissue in the application, employee initial registration on Android, final administrator approval, ordinary login, and remote CI/main integration. No native rebuild is needed for this server-only compatibility repair; these are not yet recorded as completed.

The guide UI previously hid recovery whenever a saved invitation draft existed. Recovery now remains available for administrator and delegated-edit routes, and a confirmed reissue removes obsolete drafts from the guide and session caches. Thirteen widget/model checks pass, including reopening a saved invitation and clearing its old credential after reissue. Web149 was built from the currently published frozen Web148 runtime plus these three UI files, preserving all other deployed features. Publication and real-device reissue are not yet confirmed.

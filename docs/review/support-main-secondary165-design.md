# Support main-ID secondary authentication, revision 165

Status: database migration deployed on 2026-12-06; client 165 published at its staged Web URL (96/96 file hashes verified) and signed release 165 installed on the connected Android. The Web root remains on 161. No sub IDs have adopted the protocol yet. This replaces neither company authorization nor the company-sub password.

## Agreed behavior

- The recipient keeps the main-ID login password, the main-ID secondary password, and each company's existing sub-ID login password.
- A linked company's support account never asks the recipient to create another secondary password.
- A main-ID secondary verification may be reused for ten minutes in the same authenticated company session. Company switch, logout, membership revocation, credential change, or expiry invalidates access.
- Password management remains exclusively in the main identity. A company-sub login cannot set, replace, or change its main identity's secondary credential.
- Existing company grants, approval, IDs, passwords, employee records, and business data remain intact.

## Server protocol

1. Successful secondary verification in the current main session records a private, expiring, credential-fingerprint-bound verification.
2. Preparing a company login checks the approved main/sub/company link and that main-session verification, then issues a random, short-lived, single-use handoff. Only its hash is persisted.
3. The isolated company login must authenticate the correct sub identity and redeem that handoff from its own live session. The server binds the main session, main actor, sub session, sub actor, company, credential fingerprint, and verification expiry. No password is retained.
4. The company session can refresh secondary verification using the linked main identity's existing secondary password. It cannot select another owner or company.
5. Server-backed verification, restrictive support RLS, delegated membership projection, and existing scoped entry grants enforce expiry and revocation. A local UI flag is not authorization.
6. Existing per-feature entry-grant fingerprint checks must resolve the effective main credential consistently. Password reset/change continues to require its existing fresh proof and is denied from a sub identity.

## Compatibility and rollout

- Deployment adds the protocol without enabling it for untouched support IDs.
- An ID adopts strict main-secondary enforcement atomically when its first verified new-protocol company login succeeds. There is no client-accessible disable switch or legacy fallback after adoption.
- Updated clients encountering an unbound old company session request a normal main-ID sign-in and company reopen; they never create a sub-specific secondary credential.
- Test the dedicated Android support ID first. Do not adopt the three production support IDs until compatible clients are available.
- Native 163 and Web 161 remain the currently verified releases until this implementation is tested and published. Web 163 common-card exclusions and thin-border source changes remain separate pending publication work.

## Required verification

- Correct main secondary credential opens only the approved linked company; an old sub secondary credential or company login password cannot substitute.
- Wrong owner, actor, company, session, revoked link, ended company, missing approval, expired ticket, consumed handoff, missing/banned/deleted identity, and replaced credential fail closed.
- Wrong-password attempts share the main credential's existing lockout; failures persist.
- A cached verification cannot change credentials or manufacture primary recovery proof.
- Main/company logout and company switch invalidate server authorization, not merely the display.
- Expiry hides protected content and requires the existing main secondary password again; no new password setup appears.
- Ordinary company users and unaffected support IDs retain existing behavior during staged rollout.
- Run isolated database protocol tests, meaningful client session/lifecycle tests, and the real Android main-to-company flow before claiming completion.

## Verified so far

- Synthetic isolated PostgreSQL tests passed: main verification, persisted wrong-password lockout, approved handoff, replay and wrong-actor/session rejection, expiry renewal, credential-change and logout invalidation, revoked link rejection.
- Existing payroll adjustment entry grant and validator were exercised with the mapped main fingerprint. Cached access cannot issue a credential-change scope or set/change/recover credentials from an adopted sub ID. Existing scoped grants and delegated membership projection close after central expiry.
- The Data API hook grants an exemption only for exact POST verification endpoints, retaining live identity, invitation, company approval and deletion checks; business RPCs cannot use the exemption. This prevents expiry/re-login from creating a recovery dead end.
- All 17 dependency definitions matched their production hashes in the isolated test.
- Flutter tests: 20 passed; scoped analysis had zero errors/warnings (format suggestions remain). Web release 165 compiled successfully.
- Deployment verified zero adopted IDs/bindings/tickets and four new private tables with RLS enabled and no authenticated table access. Anonymous execution of the new public RPCs is denied.
- Advisor findings for the new code are the intended private tables with no app-facing policies and authenticated SECURITY DEFINER entry points, which validate exact live actors, sessions and approved company links.
- Existing 3 support IDs must remain unadopted until real Android verification and a compatible-client rollout.

Still required: real main-to-company login and page-open confirmation, expiry/revocation checks on the actual client, root Web publication, native distribution as appropriate, and eventual Yoshida phone restoration/login.

Actual device handoff: legacy test-sub session signed out normally. Android 165 is at the test main-ID login screen, phone ending 3110 entered. Existing main password entry is pending from the user. No new credential has been created; no sub ID has adopted 165 yet. Revision saved on branch commit 6fd0b57a; runtime integration into main remains pending.

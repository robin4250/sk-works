# Sub-ID card permissions 168

Sub-ID creation now permits hidden, read-only, or read/edit access per supported card. Cards that support reading only do not offer editing. Full support remains available; common support exclusions remain enforced. Selected grants require the company approval flow and current main-ID secondary verification. The three existing prepared company links were not changed.

## Deployment and verification

- Server migration `20261205191121_support_selected_card_permissions168.sql` deployed to the existing production project.
- Web168 published at the existing application root. Root entry files and all 96 release files match local SHA-256 hashes.
- 43 client tests passed; scoped analyzer reports no issues.
- 32 isolated database assertions passed using the real issuance, approval, card-grant and permission functions with synthetic auth/session fixtures.
- No real selected-profile invitation or new support membership was created for testing.
- Live owner home and protected sub-ID entry opened; creation dialog confirmation awaits the user’s main secondary password.
- Android remains locally installed release166; iOS and Play are not updated for168.

## Review source

`runtime/` preserves the exact tested source from the established frozen release lineage. `runtime-vs-review-head168.patch` is a review comparison against 49303345 and may include earlier runtime differences; do not apply it wholesale to main. The new runtime must be integrated with current main intentionally. No main merge or CI success is claimed by this artifact.

Selected role is derived server-side: any editing grant creates a manager membership with explicit feature defaults disabled and no full-business projection; all-read creates a viewer. New workspace endpoints understand selected profiles, while old list endpoints omit them to avoid breaking legacy enum parsing. Older native clients must be updated before using newly selected profiles. Existing profiles continue to use the previous paths.

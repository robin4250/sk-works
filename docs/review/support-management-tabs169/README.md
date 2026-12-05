# Support management swipe tabs169

Move the existing viewer list and viewer invitation entry out of Member Permissions into Sub-ID Management. Four tap/swipe tabs retain the existing issuer and recipient workflows: Viewers, Invite a viewer, Your company’s sub IDs, Companies you support.

- Existing server eligibility, role checks, company-scoped repositories and secondary gate remain in place. No auth/schema/API changes.
- Managers without issuing eligibility continue to see only their supported companies, as before.
- Embedded pages omit duplicate app bars; viewer reload/invite actions remain available. Opening invite from the list selects the adjacent tab. Returning refreshes viewer status.
- Keep-alive pages preserve invitation inputs while swiping between tabs. Existing authentication-change handling still clears protected values.
- Registered viewer access editing opens the existing Member Permissions editor for the matched viewer and uses the existing grant checks.
- 40 regression tests passed, including horizontal swiping, tab selection, draft retention, invitation SMS and viewer resend cases. Scoped analysis has no issues.
- Two adviser invitations are separate local drafts awaiting individual card/access choices and recipient contacts. No real invitation, credential, membership or SMS was created.

`runtime168-to169.patch` is a zero-context review delta (`git apply --unidiff-zero` against that exact baseline) against the previously published frozen runtime168. `runtime/` contains tested files. Integrate deliberately with current main; no main merge or CI success is asserted here. Web publication proof is recorded separately. Android/iOS are not rebuilt in this change.

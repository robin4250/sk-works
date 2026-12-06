# Employee registration verification — Web

Production was queried read-only. Akimoto completed initial-password reissue, personal-password setup, submission, administrator approval and ordinary login. A later successful login is recorded at 2026-12-05 13:04:28 UTC (22:04:28 JST), after approval. Original worker/Auth/company links remain intact. Current membership is worker, account ready and normal business access enabled. Completed-account initial-password reissue is denied.

Two pending registrations remain without business access. No duplicate active employee Auth-to-worker links were found in the checked company. Legacy invitation role viewer means general employee and maps to membership worker; reader means viewer. A historical invitation differs from a current manager membership and was not changed: invitation history must not override a later role assignment.

Focused current Web-source verification: 31 registration-progress/resume/rotation tests and three invitation-creation failure-handling tests passed. Previous isolated evidence remains 40 PostgreSQL compatibility checks, 10 service-role checks, 28 Node recovery tests, six real Auth commit checks and 10 real Auth deferred-rotation checks. These isolated checks are not additional production registrations.

Web now removes the duplicate worker site-registration card and limits support sub-ID management to management identities. Native distribution is deferred per the user’s latest instruction. No SMS was sent during this review and SMS delivery is unverified. Fresh production enrollment from a newly created employee invitation was not exercised. The broad Flutter analyzer CI still has pre-existing failures; main integration is not complete.

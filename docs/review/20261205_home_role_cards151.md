# Home card corrections151

Published support-runtime149 contains features not yet in main. The zero-context integration patch (git apply --unidiff-zero) applies to that runtime; do not replace main with the frozen application file.

- Support sub-ID management: show only for management identities; reject non-management route entry.
- General employee: remove the duplicate site-registration action from home/menu. Preserve the existing sites footer and admin-sites action. Viewer behaviour remains unchanged.
- No membership roles or backend permissions changed.

Web150 was published and Akimoto worker home was verified without the sub-ID card. After logout, the UI returned to the Akimoto worker home through normal login. Web151 includes the duplicate worker card removal. Per the user’s latest instruction, Android151 build was stopped and native distribution is deferred until web changes settle. No Android151 upload or publication occurred. Distribution evidence remains in the corresponding local release folders; do not claim native delivery until published/installed.

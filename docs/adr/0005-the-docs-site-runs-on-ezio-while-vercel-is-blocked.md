# The docs site runs on ezio while the Vercel team is blocked

A site that charges nobody is supposed to run on Vercel, and this one does
not. Vercel's team for these projects is soft-blocked
(`FAIR_USE_LIMITS_EXCEEDED`, fluid CPU) until 2026-12-24T18:44Z: the live host
answered 402, and this repo's own link check failed on every commit while it
did. The docs site moved to ezio as the `omarchy4mac-docs` Kamal app in
`docs-site/config/deploy.yml`; the static export needs no Node server, so the
container there is nginx alone.

The cost is deliberate and small but real: ezio's CPU and memory are meant for
the apps that charge money, and ezio is the machine the rest of the fleet runs
on. This is a dated deviation, not a preference, so it is written down with
the date it ends: the Vercel project stays soft-blocked until 2026-12-24, the
site may move back after that, and until then the docs site deploys from
`docs-site/` with Kamal.

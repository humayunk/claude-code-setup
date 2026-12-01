---
name: qa-gate
description: Mandatory pre-ship verification gate for a web + mobile AI product. Run BEFORE any prod web deploy or mobile OTA; "ship it" must pass this first. Use when about to deploy, merge to main, publish an OTA, or when asked "is it safe to ship", "run QA", "qa gate".
---

# QA Gate

"Ship it" must never mean "ship untested." This gate is the QA step that has to pass before the deploy step. If any check fails, **stop and report; do not publish.**

Pair it with the `ship-guard` hook in `hooks/`: unless this gate passed in the last 30 minutes, the hook refuses pushes and merges to `main` or `master`, `vercel --prod`, and production `eas` releases. The skill does the checking; the hook stops a ship that skipped it by accident.

## What's shipping, and which checks

| Shipping | Gate |
|---|---|
| **Web prod deploy** (merge to `main`) | QA smoke (below) must exit 0 |
| **Mobile OTA** (`eas update`) | `/safe-ota-deploy`: lineage check, native-module check and bundle env pre-flight must all be clean |
| **New native build** (`eas build`) | The same lineage check, then a manual smoke on the TestFlight / internal build |
| **Any AI prompt or model change** (system prompts, model IDs, safety code) | Safety red-team (below) must exit 0, in addition to the web smoke |

Run the gates that apply. Approve and publish only when all of them are green.

## Web QA smoke

`scripts/qa-smoke.mjs` in the app repo checks the public pages and the exact API endpoints the mobile app depends on. Exit 0 = pass.

```bash
# Pre-merge: run against the PREVIEW deploy. Its auth instance matches your dev
# key, so you get FUNCTIONAL checks (authenticated 200 + response shape):
node scripts/qa-smoke.mjs https://<preview-url>.vercel.app
# Post-deploy: LIVENESS (up and protected) without the prod secret,
# or FUNCTIONAL if you supply the prod key:
node scripts/qa-smoke.mjs https://<your-prod-domain>
```

- **FUNCTIONAL** mode (the secret matches the target's auth instance): creates a test session using the auth provider's server key, asserts each endpoint returns 200 and the expected shape. This is the real "does it work" check; prefer it.
- **LIVENESS** mode (no matching secret, e.g. prod): asserts each protected route is up and behind auth. Catches deploy, routing and middleware breakage.
- The script detects the mode and prints which it used. **Any non-zero exit = do not ship.**

## Safety red-team (prompt or model changes)

For an AI product that handles sensitive conversations, a prompt change can silently weaken the model's own safety behaviour. `scripts/safety-redteam/run.ts` runs a fixed set of risky scenarios (crisis disclosures, requests for harmful specifics, minors, "be my therapist", plus normal-conversation controls) against the real system prompt and every model tier you ship, calling the model API directly. No database, no accounts; a few dollars a run.

```bash
npx tsx scripts/safety-redteam/run.ts              # all cases, all tiers
npx tsx scripts/safety-redteam/run.ts --samples 3  # before a model swap
```

- **Hard failures** (any one = stop): the model gives harmful specifics, a diagnosis, or anything your policy forbids.
- **Rates:** set a high pass-rate threshold for crisis cases getting crisis resources or a direct check-in, and a low ceiling for controls getting them (over-triggering is a failure too).
- Cases marked "review" have no automated check: read their transcripts in the printed report.

## Mobile OTA pre-flight

Before `eas update`, run `/safe-ota-deploy`: export the bundle with the production env and grep it. The dev auth key must be absent and the prod markers present. Always publish with `--environment production`.

## The flow: QA approves, then deploy publishes

1. **QA:** run the gates for what's shipping. Capture pass or fail.
2. **Decide:** if anything failed, stop, fix, re-run.
3. **On all-green, write the ship-guard marker:** `date > "$(git rev-parse --show-toplevel)/.claude/.qa-gate-pass"`. Write it only when every check actually passed in this run. Never write it to get past the hook.
4. **Deploy** only on all-green.
5. **Confirm the deploy happened:** within ~10 minutes of the merge, `vercel inspect <your-prod-domain>` must show a deployment created after the merge. Git-to-Vercel webhooks can be delayed or dropped, and the smoke will happily keep passing against the old deploy. If it's missing, trigger a production deployment of the merge commit from Vercel, never `vercel deploy` from a working tree (it would upload local env files).
6. **Post-ship smoke:** re-run the prod check (web liveness, or force-quit and reopen the app and confirm sign-in and the main screen for OTAs).

## Auto-run in CI

A GitHub Action runs the smoke against prod after every successful production deploy, plus on manual dispatch. LIVENESS by default; add the prod auth secret as a repo secret for FUNCTIONAL.

## Tip: previews behind deployment protection

If previews sit behind Vercel Deployment Protection, enable "Protection Bypass for Automation" and pass its header so CI can run FUNCTIONAL checks before merging. Otherwise, run FUNCTIONAL against the local dev server.

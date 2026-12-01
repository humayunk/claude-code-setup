---
name: safe-ota-deploy
description: Safely ship an Expo EAS Update (OTA) to a live React Native app without breaking it. Use before ANY `eas update` to production, or when asked to "push an OTA", "ship an over-the-air update", "eas update", or hot-fix the live mobile app.
---

# Safe OTA Deploy (Expo / EAS)

An OTA update can **break the entire live app instantly**. It replaces the JS bundle AND the resolved `EXPO_PUBLIC_*` environment variables for every user on next launch. Treat it like a production deploy, never a quick push.

## What can go wrong

- **Dev env in the bundle.** `eas update` runs `expo export` **locally**, which loads the local `.env`. If that file is dev-only (a localhost API URL, a test auth key), publishing without `--environment production` ships those values to every user. The correct prod values live in EAS's `production` environment.
- **Wrong code lineage.** An OTA replaces the live JS wholesale, so publishing from a branch that is missing shipped commits **removes live features** as surely as it adds new ones. Compare the checkout against what's already published before you ship.
- **A native module the live binary doesn't have.** A top-level import of a native module added after the live binary was built makes `requireNativeModule` throw at import, crashing the app for everyone on that binary. `tsc`, the bundle export and the env grep all pass; only a native-dependency diff catches it.

## Hard rules

1. **Publish only from an up-to-date `origin/main` tip.** No feature branches, no stale checkouts. The lineage check (step 0) must pass.
2. **Always** pass `--environment production` to `eas update` for prod.
3. **Pre-flight verify** that the bundle has prod env, not dev, before publishing.
4. **Smoke-test after deploying** before declaring success (sign-in plus the main screen).
5. Know the **rollback** command cold (below).

## Procedure

Commands run from the mobile app directory. Auth: `EXPO_TOKEN=<token>` inline; never write it to disk.

### 0. Lineage check

```bash
git fetch origin
# Both must be EMPTY:
git log origin/main ^HEAD --oneline -- apps/mobile
git log HEAD ^origin/main --oneline -- apps/mobile
# The last few published updates must describe changes this checkout has:
EXPO_TOKEN=$T npx eas-cli@latest update:list --branch production --limit 5 --non-interactive
```

If either log is non-empty, or an update message describes a change this checkout doesn't have, **stop**. Reconcile branches first.

Also confirm the **runtime version** matches the binaries you want to reach. With `runtimeVersion.policy: appVersion`, an update lands only on installs whose binary version equals `expo.version` at publish time. Publish once per runtime that matters.

### 0b. Native-module check

For each runtime you're publishing to, find the build commit of the live binary and diff native dependencies against HEAD:

```bash
EXPO_TOKEN=$T npx eas-cli@latest build:list --platform ios --status finished \
  --limit 10 --json --non-interactive   # take gitCommitHash of the live binary
node scripts/check-ota-native-deps.mjs --base <gitCommitHash>
```

Exit 1 = **stop**. Either ship those dependencies in a new native build, or make every import lazy and guarded (`requireOptionalNativeModule`, then a dynamic `import()`) and re-run with `--allow <pkg>`. Never `--allow` without reading every import site.

### 1. Pre-flight: build the bundle with the PROD env and grep it

```bash
EXPO_TOKEN=$T npx eas-cli@latest env:pull --environment production --path /tmp/ota-prod.env
set -a; . /tmp/ota-prod.env; set +a
# EXPO_NO_DOTENV=1 is required so the local dev .env does not override the prod vars:
EXPO_NO_DOTENV=1 npx expo export --platform ios --output-dir /tmp/ota-verify --clear

# The bundle is Hermes bytecode; grep -a treats it as text.
# Grep your SPECIFIC dev key prefix, not bare "pk_test_": auth SDKs ship that
# prefix as a constant (false positive). Don't grep "localhost" if your code
# has it as a hardcoded fallback.
DEVKEY=$(grep -rIao "<your dev key prefix>[A-Za-z0-9]*" /tmp/ota-verify | head -1)
PRODKEY=$(grep -rIao "pk_live_[A-Za-z0-9]*" /tmp/ota-verify | head -1)
PRODAPI=$(grep -rIao "https://<your-prod-domain>" /tmp/ota-verify | head -1)
echo "dev key (must be EMPTY): '$DEVKEY' | prod key: '${PRODKEY:0:20}' | prod api: '$PRODAPI'"
if [ -n "$DEVKEY" ] || [ -z "$PRODKEY" ] || [ -z "$PRODAPI" ]; then
  echo "ABORT: do not publish"; else echo "CLEAN: safe to publish"; fi
rm -f /tmp/ota-prod.env
```

**Only on CLEAN**, and only if steps 0 and 0b also passed in this run, write the guard marker: `date > "$(git rev-parse --show-toplevel)/.claude/.qa-gate-pass"`. A PreToolUse hook can then deny `eas update`, `eas submit` and `eas build` unless the marker is under 30 minutes old (see `hooks/ship-guard.sh` for the pattern). Never write it to get past the hook.

### 2. Publish

```bash
EXPO_TOKEN=$T npx eas-cli@latest update --branch production --environment production \
  --message "<what changed>" --non-interactive
```

### 3. Verify channel wiring

```bash
EXPO_TOKEN=$T npx eas-cli@latest channel:view production --non-interactive
```

The `production` channel must point at the `production` branch, the latest group must be yours, and its runtime must match the live build.

### 4. Smoke-test before trusting it

Force-quit and reopen twice (the first launch fetches, the second applies). Confirm sign-in works and the main screen loads. Until then, the update is unverified.

## If it's broken, roll back now

```bash
EXPO_TOKEN=$T npx eas-cli@latest update:roll-back-to-embedded \
  --branch production --runtime-version <runtime> --platform ios \
  --message "ROLLBACK: <why>" --non-interactive
```

Clients revert to the bundle embedded in the last native build on next relaunch (can take two launches). Then fix and re-ship the safe way.

## Gotchas

- **A gitignored `.env` can't be restored with git.** `git checkout -- .env` silently does nothing. Don't swap `.env` files at all: use `EXPO_NO_DOTENV=1` with the sourced prod vars, as in step 1.
- **`tsc` passing says nothing about env.** This whole class of failure is invisible to the type checker. The bundle grep is the real gate.
- Keep `expo.version` at the live build's value so the OTA's runtime matches. Bump it only when cutting a new native build.

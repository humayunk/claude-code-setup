#!/bin/bash
# Tests for ship-guard.sh. Run: bash hooks/ship-guard.test.sh
# Needs git and jq. Uses throwaway repos in a temp dir; touches nothing else.
set -u

HOOK="$(cd "$(dirname "$0")" && pwd)/ship-guard.sh"
TMP=$(mktemp -d)
pass=0; fail=0

repo() { # repo <name> <branch>
  git init -q -b "$2" "$TMP/$1"
  git -C "$TMP/$1" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
  mkdir -p "$TMP/$1/.claude"
}

run() { # run <dir> <command> -> prints allow|deny
  local out
  out=$(cd "$1" && jq -n --arg c "$2" '{tool_input:{command:$c}}' | bash "$HOOK")
  case "$out" in *'"deny"'*) echo deny ;; *) echo allow ;; esac
}

check() { # check <expected> <dir> <command> [label]
  local got; got=$(run "$2" "$3")
  if [ "$got" = "$1" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: ${4:-$3} -> $got (expected $1)"; fi
}

fresh() { date > "$TMP/$1/.claude/.qa-gate-pass"; }
stale() { touch -t "$(date -d '-3 days' +%Y%m%d%H%M 2>/dev/null || date -v-3d +%Y%m%d%H%M)" "$TMP/$1/.claude/.qa-gate-pass"; }
future() { touch -t "$(date -d '+3 days' +%Y%m%d%H%M 2>/dev/null || date -v+3d +%Y%m%d%H%M)" "$TMP/$1/.claude/.qa-gate-pass"; }
clear_marker() { rm -f "$TMP/$1/.claude/.qa-gate-pass"; }

repo app main
repo legacy master
repo feat main
git -C "$TMP/feat" checkout -q -b feature/login

A="$TMP/app"; L="$TMP/legacy"; F="$TMP/feat"

# Protected targets, no marker
check deny "$F" "git push origin main"
check deny "$F" "git push origin HEAD:main"
check deny "$F" "git push origin +main"
check deny "$F" "git push origin HEAD:refs/heads/main"
check deny "$F" "git push origin master"
check deny "$F" "git push --all origin"
check deny "$F" "git -C $A push origin main" "git -C <dir> push origin main"
check deny "$F" "git -c push.default=current push origin main" "git -c k=v push origin main"
check deny "$A" "git push" "bare push while on main"
check deny "$L" "git push" "bare push while on master"
check deny "$F" "git -C $A push" "git -C <dir on main> push"
check deny "$F" "cd $A && git push" "cd <dir on main> && git push"
check deny "$F" "git -C /nonexistent push" "push from an unknown repo"

# Not shipping
check allow "$F" "git push origin feature/login"
check allow "$F" "git push" "bare push on a feature branch"
check allow "$F" "git push origin feature/main-fix"
check allow "$F" "git push origin maintenance"
check allow "$A" "git commit -m 'push to main later'"
check allow "$A" "git status"
check allow "$F" "cd $F && git push" "cd <feature dir> && git push"

# Deploy commands
check deny "$F" "vercel --prod"
check deny "$F" "npx vercel deploy --prod --yes"
check allow "$F" "vercel deploy"
check deny "$F" "npx eas-cli@latest update --branch production --environment production --message x"
check deny "$F" "eas build --profile production --platform ios"
check allow "$F" "eas update --branch preview"

# gh pr merge without gh available: base can't be verified, so block
if ! command -v gh >/dev/null 2>&1; then check deny "$F" "gh pr merge 12 --squash"; fi

# The marker
fresh app;  check allow "$A" "git push origin main" "fresh marker"
stale app;  check deny  "$A" "git push origin main" "3-day-old marker"
future app; check deny  "$A" "git push origin main" "future-dated marker"
clear_marker app

# Custom protected branches
out=$(cd "$F" && jq -n --arg c "git push origin release" '{tool_input:{command:$c}}' | SHIP_GUARD_BRANCHES="release" bash "$HOOK")
case "$out" in *'"deny"'*) pass=$((pass + 1)) ;; *) fail=$((fail + 1)); echo "FAIL: SHIP_GUARD_BRANCHES=release" ;; esac

rm -rf "$TMP"
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]

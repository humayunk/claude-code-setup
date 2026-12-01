#!/bin/bash
# Ship guard: a guardrail that blocks shipping to production unless a fresh
# QA-gate marker exists. PreToolUse hook on Bash: reads the tool input as JSON
# on stdin and answers with a JSON permission decision (exit 0).
#
# Guards: git push to a protected branch (or while on one), git push --all /
# --mirror, gh pr merge into a protected branch, vercel --prod, and
# eas update / eas build / eas submit aimed at production.
# Protected branches: $SHIP_GUARD_BRANCHES, default "main master".
#
# A passing /qa-gate writes .claude/.qa-gate-pass (repo root, gitignored); the
# marker is valid for 30 minutes. When the hook can't tell what a command
# targets, it blocks rather than guesses.
#
# It is a guardrail, not a sandbox: an agent that writes the marker itself, or
# hides the command (in a script, an alias, eval), gets past it. The skills tell
# the agent never to do that; the hook catches the honest mistakes.
#
# Needs git and bash; uses jq and gh when present. Works on macOS and Linux.

set -u
PROTECTED="${SHIP_GUARD_BRANCHES:-main master}"

deny() {
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"SHIP GUARD: detected %s, but no QA-gate pass in the last 30 minutes. Run /qa-gate first; a fully green gate writes .claude/.qa-gate-pass. Never write the marker by hand to get past this. If the gate cannot run, ask the user."}}\n' "$1"
  exit 0
}

is_protected() {
  local b
  for b in $PROTECTED; do [ "$1" = "$b" ] && return 0; done
  return 1
}

input=$(cat)
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
else
  # No jq: match against the raw JSON. Cruder, but it fails closed, not open.
  cmd="$input"
fi
[ -z "$cmd" ] && exit 0

# Drop git's global options so "git -C dir push" and "git -c k=v push" read as
# "git push". Remember a -C directory for the branch check.
git_dir=$(printf '%s' "$cmd" | sed -nE 's/.*git[[:space:]]+-C[[:space:]]+"?([^"[:space:]]+)"?.*/\1/p' | head -1)
cd_dir=$(printf '%s' "$cmd" | sed -nE 's/(^|.*[;&|][[:space:]]*)cd[[:space:]]+"?([^"[:space:];&|]+)"?.*/\2/p' | head -1)
norm=$(printf '%s' "$cmd" | sed -E 's/git(([[:space:]]+-[Cc][[:space:]]+("[^"]*"|[^[:space:]]+))|([[:space:]]+--[a-z-]+(=[^[:space:]]+)?))+[[:space:]]+/git /g')

ship_reason=""

if printf '%s' "$norm" | grep -qE '(^|[;&|[:space:]"(])git[[:space:]]+push([[:space:]"]|$)'; then
  push_args=$(printf '%s' "$norm" | sed -nE 's/.*git[[:space:]]+push([^;&|]*).*/\1/p' | head -1)
  if printf '%s' "$push_args" | grep -qE -- '--(all|mirror)'; then
    ship_reason="git push of every branch"
  fi
  for b in $PROTECTED; do
    if [ -z "$ship_reason" ] && printf '%s' "$push_args" | grep -qE "[[:space:]:/+]$b([[:space:]\"']|\$)"; then
      ship_reason="git push targeting $b"
    fi
  done
  if [ -z "$ship_reason" ]; then
    # No protected branch named: it depends on the current branch.
    dir="${git_dir:-${cd_dir:-.}}"
    branch=$(git -C "$dir" branch --show-current 2>/dev/null || true)
    if [ -z "$branch" ]; then
      ship_reason="git push from a branch that could not be determined"
    elif is_protected "$branch"; then
      ship_reason="git push while checked out on $branch"
    fi
  fi
fi

if [ -z "$ship_reason" ] && printf '%s' "$cmd" | grep -qE '(^|[;&|[:space:]"(])gh[[:space:]]+pr[[:space:]]+merge'; then
  # Resolve the PR's base branch. Selector = first non-flag token after "merge".
  selector=$(printf '%s' "$cmd" | sed -nE 's/.*gh[[:space:]]+pr[[:space:]]+merge[[:space:]]+//p' | tr ' ' '\n' | grep -vE '^-|^$' | head -1 || true)
  base=""
  if command -v gh >/dev/null 2>&1; then
    base=$(gh pr view ${selector:+"$selector"} --json baseRefName --jq .baseRefName 2>/dev/null || true)
  fi
  if [ -z "$base" ]; then
    ship_reason="gh pr merge whose base branch could not be verified"
  elif is_protected "$base"; then
    ship_reason="gh pr merge into $base"
  fi
fi

if [ -z "$ship_reason" ] && printf '%s' "$cmd" | grep -qE '(^|[;&|[:space:]"(])vercel([[:space:]][^;&|]*)?[[:space:]]--prod'; then
  ship_reason="vercel production deploy"
fi

if [ -z "$ship_reason" ] && printf '%s' "$cmd" | grep -qE '(^|[;&|[:space:]"(/])eas(-cli(@[^[:space:]]*)?)?[[:space:]]+(update|build|submit)[^;&|]*production'; then
  ship_reason="eas production release"
fi

[ -z "$ship_reason" ] && exit 0

root=$(git -C "${git_dir:-${cd_dir:-.}}" rev-parse --show-toplevel 2>/dev/null || true)
marker="$root/.claude/.qa-gate-pass"
if [ -n "$root" ] && [ -f "$marker" ]; then
  # GNU stat first (Linux), then BSD stat (macOS). Anything non-numeric = no marker.
  mtime=$(stat -c %Y "$marker" 2>/dev/null) || mtime=$(stat -f %m "$marker" 2>/dev/null) || mtime=""
  case "$mtime" in '' | *[!0-9]*) mtime="" ;; esac
  if [ -n "$mtime" ]; then
    age=$(( $(date +%s) - mtime ))
    if [ "$age" -ge 0 ] && [ "$age" -lt 1800 ]; then
      exit 0
    fi
  fi
fi

deny "$ship_reason"

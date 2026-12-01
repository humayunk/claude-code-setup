#!/bin/bash
# Ship guard: blocks pushing/merging to main unless a fresh QA-gate marker exists.
# PreToolUse hook on Bash: receives the tool input as JSON on stdin and answers
# with a JSON permission decision (exit 0). Requires git; uses jq and gh when present.
#
# A passing /qa-gate writes .claude/.qa-gate-pass (repo root, gitignored); the
# marker is valid for 30 minutes. Everything not aimed at main passes through.
# When it can't tell what a command targets, it blocks rather than guesses.

set -u

input=$(cat)
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
else
  # No jq: match against the raw JSON. Cruder, but it fails safe instead of open.
  cmd="$input"
fi
[ -z "$cmd" ] && exit 0

ship_reason=""

if printf '%s' "$cmd" | grep -qE '(^|[;&|[:space:]"])git[[:space:]]+push'; then
  if printf '%s' "$cmd" | grep -qE 'git[[:space:]]+push[^;&|]*[[:space:]:]main([[:space:]"]|$|;|&|\|)'; then
    ship_reason="git push targeting main"
  else
    branch=$(git branch --show-current 2>/dev/null || true)
    if [ "$branch" = "main" ]; then
      ship_reason="git push while checked out on main"
    fi
  fi
fi

if [ -z "$ship_reason" ] && printf '%s' "$cmd" | grep -qE '(^|[;&|[:space:]"])gh[[:space:]]+pr[[:space:]]+merge'; then
  # Resolve the PR's base branch. Selector = first non-flag token after "merge".
  selector=$(printf '%s' "$cmd" | sed -nE 's/.*gh[[:space:]]+pr[[:space:]]+merge[[:space:]]+//p' | tr ' ' '\n' | grep -vE '^-|^$' | head -1 || true)
  base=""
  if command -v gh >/dev/null 2>&1; then
    base=$(gh pr view ${selector:+"$selector"} --json baseRefName --jq .baseRefName 2>/dev/null || true)
  fi
  if [ "$base" = "main" ]; then
    ship_reason="gh pr merge into main"
  elif [ -z "$base" ]; then
    ship_reason="gh pr merge whose base branch could not be verified"
  fi
fi

[ -z "$ship_reason" ] && exit 0

marker="$(git rev-parse --show-toplevel 2>/dev/null)/.claude/.qa-gate-pass"
if [ -f "$marker" ]; then
  modified=$(stat -f %m "$marker" 2>/dev/null || stat -c %Y "$marker" 2>/dev/null || echo 0)
  age=$(( $(date +%s) - modified ))
  if [ "$age" -lt 1800 ]; then
    exit 0
  fi
fi

printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"SHIP GUARD: detected %s, but no QA-gate pass in the last 30 minutes. Run /qa-gate first; a fully green gate writes .claude/.qa-gate-pass. Never write the marker by hand to get past this. If the gate cannot run, ask the user."}}\n' "$ship_reason"
exit 0

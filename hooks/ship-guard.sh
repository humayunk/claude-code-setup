#!/bin/bash
# Ship guard: blocks pushing/merging to main unless a fresh QA-gate
# marker exists. PreToolUse hook on Bash — receives tool input JSON on stdin.
#
# A passing /qa-gate writes .claude/.qa-gate-pass (repo root, gitignored);
# the marker is valid for 30 minutes. Everything not aimed at main passes
# through untouched.

set -u

cmd=$(jq -r '.tool_input.command // empty' 2>/dev/null)
[ -z "$cmd" ] && exit 0

ship_reason=""

if echo "$cmd" | grep -qE '(^|[;&|[:space:]])git[[:space:]]+push'; then
  if echo "$cmd" | grep -qE 'git[[:space:]]+push[^;&|]*[[:space:]:]main([[:space:]]|$|;|&|\|)'; then
    ship_reason="git push targeting main"
  else
    branch=$(git branch --show-current 2>/dev/null || true)
    if [ "$branch" = "main" ]; then
      ship_reason="git push while checked out on main"
    fi
  fi
fi

if [ -z "$ship_reason" ] && echo "$cmd" | grep -qE '(^|[;&|[:space:]])gh[[:space:]]+pr[[:space:]]+merge'; then
  # Resolve the PR's base branch. Selector = first non-flag token after "merge".
  selector=$(echo "$cmd" | sed -nE 's/.*gh[[:space:]]+pr[[:space:]]+merge[[:space:]]+//p' | tr ' ' '\n' | grep -vE '^-|^$' | head -1 || true)
  base=$(gh pr view ${selector:+"$selector"} --json baseRefName --jq .baseRefName 2>/dev/null || echo "")
  if [ "$base" = "main" ]; then
    ship_reason="gh pr merge into main (PR ${selector:-for current branch})"
  elif [ -z "$base" ] && echo "$cmd" | grep -qE 'merge[[:space:]]+(develop|main)([[:space:]]|$)'; then
    # Could not verify via gh — fail closed for the branches that ship to prod.
    ship_reason="gh pr merge of develop/main (base unverifiable)"
  fi
fi

[ -z "$ship_reason" ] && exit 0

marker="$(git rev-parse --show-toplevel 2>/dev/null)/.claude/.qa-gate-pass"
if [ -f "$marker" ]; then
  age=$(( $(date +%s) - $(stat -f %m "$marker" 2>/dev/null || stat -c %Y "$marker" 2>/dev/null || echo 0) ))
  if [ "$age" -lt 1800 ]; then
    exit 0
  fi
fi

cat <<JSON
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"SHIP GUARD: detected ${ship_reason}, but no fresh QA-gate pass. Run the /qa-gate skill first — a fully green gate writes .claude/.qa-gate-pass, valid for 30 minutes. Never bypass by writing the marker manually; if the gate cannot run, ask the user."}}
JSON
exit 0

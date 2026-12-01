# claude-code-setup

The Claude Code harness I use to design, build and ship my own AI products as a solo builder: skills, subagents and a hook that won't let anything reach production without passing QA.

It runs [All My Parts](https://allmyparts.me), an AI journaling app live on web, iOS and Android with paying users. Everything here is extracted from that day-to-day work and made generic: project names, keys and domains are placeholders.

## How it fits together

```
/idea  ->  /spec  ->  /init-project  ->  pm-agent  ->  engineer  ->  code-reviewer  ->  /qa-gate  ->  ship
 research    agent-ready   repo, labels,    issues      one issue    independent     smoke +        ship-guard hook
 + verdict   build spec    milestones                   per change   review          safety tests   enforces the gate
```

- **GitHub Issues is the source of truth.** Specs live in the repo and link from an issue; commits reference issues.
- **Agents are narrow on purpose.** The PM agent never writes code; the engineer never picks its own work or reviews itself; the reviewers never apply their own suggestions.
- **Shipping is gated, not trusted.** The QA gate is a skill; the ship guard is a hook. A skill can be skipped; a hook can't.

## What's in here

### Skills (`skills/`)

| Skill | What it does |
| --- | --- |
| [`idea`](skills/idea/SKILL.md) | Blurt an idea, get back a researched file: competitors, opportunity, MVP features, architecture, stack and a Build / Iterate / Kill verdict. Kill verdicts must still name the most promising angle found. |
| [`spec`](skills/spec/SKILL.md) | Turns a researched idea into a spec written as an agent prompt, with milestones, acceptance criteria, out-of-scope, and a design brief for visual products. |
| [`init-project`](skills/init-project/SKILL.md) | Bootstraps a repo from the spec: template, labels, milestones, issues per task, project CLAUDE.md, optional auth scaffold. |
| [`log-bug`](skills/log-bug/SKILL.md) | Turns a messy bug dump with screenshots into atomic GitHub issues, routed to the repo where each bug gets fixed. |
| [`qa-gate`](skills/qa-gate/SKILL.md) | The pre-ship gate: functional or liveness smoke tests against the deploy, a safety red-team for any prompt or model change, then deploy confirmation. |
| [`safe-ota-deploy`](skills/safe-ota-deploy/SKILL.md) | Expo over-the-air updates without bricking the live app: guards against dev env leaking into the prod bundle, publishing from the wrong code lineage, and importing a native module the live binary doesn't have. |
| [`launch`](skills/launch/SKILL.md) | Takes a working personal project to launch-ready: positioning, brand identity, landing page, pricing, and specs for the reskin, auth and billing. |
| [`ui-design-review`](skills/ui-design-review/SKILL.md) | A visual design pass across 10 categories with pass/fail checks, a scorecard and prioritized fixes. |
| [`template`](skills/template/SKILL.md) | Extracts a working implementation pattern from a codebase into a private playbook repo for reuse. |

### Subagents (`agents/`)

| Agent | Role |
| --- | --- |
| [`pm-agent`](agents/pm-agent.md) | Specs and decomposition into issues. Never writes code. |
| [`spec-reviewer`](agents/spec-reviewer.md) | Skeptical staff-engineer read of a spec before anyone builds it. |
| [`engineer`](agents/engineer.md) | Implements one issue: read, change, type-check, atomic commit, feature branch. Stops and asks before touching auth, billing, migrations or `main`. |
| [`code-reviewer`](agents/code-reviewer.md) | Independent review of the diff for correctness, security and production side effects, with file:line citations and a ship verdict. |

### Hooks (`hooks/`)

[`ship-guard.sh`](hooks/ship-guard.sh) is a `PreToolUse` hook on Bash. It detects `git push` to `main`, pushes while on `main`, and `gh pr merge` into `main`, and denies them unless `/qa-gate` passed in the last 30 minutes. A passing gate writes a gitignored marker file; the hook checks its age. If it can't confirm a merge's base branch, it still blocks merges that name `main` or `develop` directly; extend it to deny every unverifiable merge if you want it stricter.

Wire it up in the project's `.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "bash \"$CLAUDE_PROJECT_DIR\"/.claude/hooks/ship-guard.sh",
            "timeout": 15,
            "statusMessage": "Ship guard: checking QA-gate status"
          }
        ]
      }
    ]
  }
}
```

Add `.claude/.qa-gate-pass` to `.gitignore`. The same pattern can be extended to guard `eas update` / `eas build` for a mobile app.

## Using it

Copy a skill folder into `~/.claude/skills/` (or a project's `.claude/skills/`), and agents into `~/.claude/agents/`. Replace the placeholders (`<you>`, `<owner>/<app>`, `<your-prod-domain>`, `$IDEAS_REPO`) with your own values. A few things are yours to supply: `init-project` expects your own starter-template repos and the CLAUDE.md / settings.json templates in `~/.claude/templates/`, and `template` writes to your own private playbook repo. The `qa-gate` and `safe-ota-deploy` skills reference scripts (`qa-smoke.mjs`, `safety-redteam/run.ts`, `check-ota-native-deps.mjs`) that live in the app repo; the skills describe what each one checks so you can write your own.

## About

I'm [Humayun Khan](https://humayun.xyz), an AI product engineer. Ten years of product design and PM (Shopify, ClassDojo, YC startups), now designing and building AI products end to end.

MIT licensed.

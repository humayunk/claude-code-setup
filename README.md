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
- **Shipping is gated, not trusted.** The QA gate is a skill; the ship guard is a hook. A skill can be forgotten; a hook runs on every command.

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

[`ship-guard.sh`](hooks/ship-guard.sh) is a `PreToolUse` hook on Bash. Unless `/qa-gate` passed in the last 30 minutes, it denies (a JSON `permissionDecision: "deny"`):

- `git push` to a protected branch, a push while on one, and `git push --all` / `--mirror`
- `gh pr merge` into a protected branch
- `vercel --prod`
- `eas update`, `eas build` and `eas submit` aimed at production

Protected branches are `main` and `master` by default; set `SHIP_GUARD_BRANCHES` to change them. A passing gate writes a gitignored marker file and the hook checks its age. When it can't tell what a command targets (no `jq`, a repo it can't read, a merge whose base branch `gh` can't confirm), it blocks rather than guesses. It works on macOS and Linux; `bash hooks/ship-guard.test.sh` runs its 30-odd cases.

It's a guardrail, not a sandbox. It catches the honest mistake of shipping without QA. An agent that writes the marker itself or hides the command in a script would get past it, which is why the skills tell it never to.

The plugin ships the script but **does not switch the hook on**. A plugin hook would apply to every repo you open; this one only makes sense in projects that have a QA gate. Turn it on per project: copy the script to `.claude/hooks/` and add this to that project's `.claude/settings.json`:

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

Add `.claude/.qa-gate-pass` to `.gitignore`. Like every command hook, it runs with your user permissions, so read it before you enable it; it's about 120 lines.

## Install

As a plugin (skills are namespaced, e.g. `/idea-to-ship:spec`):

```
/plugin marketplace add humayunk/claude-code-setup
/plugin install idea-to-ship@humayunk
```

Or copy what you want: a skill folder into `~/.claude/skills/`, an agent file into `~/.claude/agents/`.

**Requirements:** `git` and the GitHub CLI (`gh`). `jq` is recommended for the hook. The deploy skills assume Vercel and Expo EAS.

**Make it yours.** Replace the placeholders (`<you>`, `<owner>/<app>`, `<your-prod-domain>`, `$IDEAS_REPO`). A few things are yours to supply: `init-project` expects your own starter-template repos and CLAUDE.md / settings.json templates in `~/.claude/templates/`, and `template` writes to your own private playbook repo. `qa-gate` and `safe-ota-deploy` describe scripts that live in the app repo (`qa-smoke.mjs`, `safety-redteam/run.ts`, `check-ota-native-deps.mjs`) closely enough for you to write your own.

**Invocation.** `init-project`, `launch` and `template` only run when you call them (`disable-model-invocation`), because they create repos or write files. The rest load on their own when the task matches their description; `qa-gate` is meant to fire whenever you're about to ship.

## About

I'm [Humayun Khan](https://humayun.xyz), an AI product engineer. Ten years of product design and PM (Shopify, ClassDojo, YC startups), now designing and building AI products end to end.

MIT licensed.

---
name: init-project
description: Bootstrap a new dev project with GitHub Issues tracking, repo setup, security settings, and project CLAUDE.md. Use /init-project to start a new development project.
disable-model-invocation: true
---

# /init-project

Bootstrap a new development project with GitHub Issues tracking, repo setup, and Claude Code configuration.

## Usage

```
/init-project
/init-project [project name]
```

## When to Activate

- User says `/init-project`
- User says "start a new project" or "set up a new app"
- User wants to bootstrap a dev project with GitHub tracking

## Templates

Templates are stored at `~/.claude/templates/`:
- `CLAUDE.md.template` — project CLAUDE.md with placeholders
- `settings.json.template` — base security settings for Next.js projects
- `settings.json.expo.template` — security settings for Expo projects (npx expo, npx turbo, npx prisma)

Starter template repos:
- `<you>/starter-nextjs` — Next.js 16 + Tailwind + shadcn + Prisma
- `<you>/starter-expo` — Turborepo monorepo: Expo Router + Hono API + Prisma

## Process

### Step 1: Gather Project Details

Use `AskUserQuestion` to collect the following. If the user provided a project name as an argument, skip that question.

**Required:**
- **Project name** — display name for repo (e.g., "Acme", "Notebook")
- **One-line description** — what this project is

**Stack:**
- **What are you building?**
  - **Web app (Next.js)** → uses `starter-nextjs` template
  - **Universal app (Expo)** → uses `starter-expo` template (Turborepo monorepo: Expo Router + Hono + Prisma)

**Platform:**
- **Where are you building this?**
  - **Local (Claude Code / Cursor)** → full flow: repo + CLAUDE.md + settings.json
  - **Replit** → GitHub Issues + Replit agent prompts, no local .claude/ config

**Trajectory:**
- **What's the ambition for this project?**
  - **Personal tool only** → SQLite OK, no scale concerns
  - **Personal first, maybe product later** → use Neon (Postgres) from the start, include userId on all tables, keep API routes clean. This is the default for most projects.
  - **Product from day one** → Neon, auth (Clerk) in architecture, consider Stripe early

The trajectory answer determines:
- DB choice (SQLite vs Neon)
- Whether userId fields are included in the data model
- Whether the CLAUDE.md flags auth/payments as future milestones
- The `{{PROJECT_TRAJECTORY}}` section in CLAUDE.md

**Auth (Clerk):**
- **Include authentication (Clerk)?**
  - If trajectory is **"Product from day one"** → default **yes**, confirm with user
  - If trajectory is **"Personal first, maybe product later"** → ask, default **no** (can bolt on later)
  - If trajectory is **"Personal tool only"** → skip this question entirely
  - If **yes** → Clerk files are scaffolded in Step 4b (see below)

**Deployment (local projects only):**
- **Is this deployed or local-only?**
  - **Local-only tool** → SQLite + Prisma, no deployment setup (only if trajectory is "personal tool only")
  - **Deployed app** → Neon (Postgres) + Prisma, Vercel deployment (default for "maybe product later")

**Additional for local projects:**
- **GitHub repo** — create new, use existing, or skip?
  - If new: repo name (default: lowercase project name)
  - If existing: repo URL or `owner/name`
  - Default: create new from `<you>/starter-nextjs` template if Next.js project
- **Tech stack** — what are you building with? (freeform, used for approved packages + settings)
  - Default for web apps: Next.js 16 + Tailwind + shadcn/ui

### Step 2: Create GitHub Repo

**If using starter template (Next.js):**
```bash
gh repo create <you>/{{repo-name}} --template <you>/starter-nextjs --private --clone
```
This gives you Next.js 16 + Tailwind + shadcn + .claude/ security template + folder structure out of the box.

**If using starter template (Expo):**
```bash
gh repo create <you>/{{repo-name}} --template <you>/starter-expo --private --clone
```
This gives you a Turborepo monorepo with Expo Router (apps/mobile), Hono API (apps/api), and Prisma (packages/db) + .claude/ security template out of the box.

**If creating new (other stack):**
```bash
gh repo create <you>/{{repo-name}} --description "{{description}}" --private
```
Then clone to `~/Development/{{repo-name}}`

**If using existing:**
- Clone if not already local
- Verify it exists with `gh repo view`

**If Replit:**
- Create the repo (issues will live here) but no local clone needed
- Note the Replit project URL in the repo description if available

**If skipping:**
- Note in CLAUDE.md that no repo is configured yet

### Step 3: Check for Architecture Doc & Create Issues

Ask the user:
> Do you have an architecture doc, phase breakdown, or plan for this project?

**If yes:**
- Ask them to paste it, point to a file, or reference an existing document
- Parse it for implementation phases
- Create **GitHub milestones** for each phase using `gh api`:
  ```bash
  gh api repos/<you>/{{repo-name}}/milestones -f title="Phase 1: {{name}}" -f description="{{description}}"
  ```
- Create **GitHub issues** under each milestone using `gh issue create`:
  - Each issue gets: title, body with acceptance criteria, milestone assignment, labels
  - Reference the architecture doc in issue bodies where relevant
  - **If Replit:** append a `### Replit Agent Prompt` section to each issue body (see Replit Issue Format below)

**If no:**
- Create a single milestone: "Phase 1: MVP"
- Suggest they start with an architecture conversation and offer to create issues later
- Note in the CLAUDE.md that milestones/issues will be added as planning progresses

### Step 3b: Save Architecture Doc (if from conversation)

If the architecture was discussed in this conversation (not already documented):
- Save it as `docs/ARCHITECTURE.md` in the repo
- Or create a GitHub Discussion if the repo has discussions enabled
- Reference it in CLAUDE.md

### Step 4: Generate .claude/CLAUDE.md (Local projects only)

Skip this step for Replit projects.

Read the template from `~/.claude/templates/CLAUDE.md.template`.

Fill in all placeholders:

| Placeholder | Source |
|-------------|--------|
| `{{PROJECT_NAME}}` | User input |
| `{{PROJECT_DESCRIPTION}}` | User input |
| `{{PROJECT_TRAJECTORY}}` | See below |
| `{{GITHUB_REPO}}` | From Step 2 (e.g., <you>/repo-name) |
| `{{ARCH_DOC_PATH}}` | From Step 3b (or "N/A — to be created") |
| `{{TECH_STACK}}` | Formatted from user's tech stack input |
| `{{CODE_CONVENTIONS}}` | Infer from tech stack (e.g., TypeScript strict, server components for Next.js) |
| `{{FILE_STRUCTURE}}` | From architecture doc if available, or "To be defined" |
| `{{APPROVED_PACKAGES}}` | Package list derived from tech stack |
| `{{AUTH_STATUS}}` | See below |
| `{{AUTH_SECTION}}` | See below |
| `{{DONT_RULES}}` | Standard rules + any project-specific ones |

**AUTH_STATUS values (one line for Scale-Ready Defaults section):**

If Clerk is included:
```
- **Clerk auth scaffolded** — `getUserId()` in `src/lib/auth.ts` is the single source of truth. All API routes use it.
```

If no auth:
```
- **No auth yet** — bolt on Clerk when the product transition happens. The userId field is already there.
```

**AUTH_SECTION values (appears after Scale-Ready Defaults):**

If Clerk is included:
```
### Auth (Clerk)
- **Middleware:** `src/middleware.ts` — all routes protected except sign-in/sign-up
- **getUserId():** `src/lib/auth.ts` — server-side only, returns userId or "default"
- **Sign-in/Sign-up:** `src/app/sign-in/` and `src/app/sign-up/` (Clerk components)
- **ClerkProvider:** wraps app in root layout
- **UserButton:** in sidebar/nav for user avatar + sign-out
- **API route pattern:** every route calls `getUserId()` and scopes all queries by userId
- **Env vars needed:** `NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY`, `CLERK_SECRET_KEY`
```

If no auth, leave `{{AUTH_SECTION}}` empty (blank line).

**Standard DONT_RULES:**

If Clerk is included:
```
- Don't deviate from the architecture doc without commenting on the relevant GitHub issue
- Don't install packages not on the approved list without asking the user
- Don't add custom auth logic — use the `getUserId()` helper from `src/lib/auth.ts`
- Don't bypass middleware for protected routes
```

If no auth:
```
- Don't deviate from the architecture doc without commenting on the relevant GitHub issue
- Don't add auth unless the architecture specifies it
- Don't install packages not on the approved list without asking the user
```

**PROJECT_TRAJECTORY values (based on user's answer):**

Personal tool only:
```
This is a personal tool. No plans to scale to other users.
- SQLite is fine
- No userId pattern needed
- No auth, no payments, no onboarding
```

Personal first, maybe product later (DEFAULT, no auth):
```
Building for personal use first, with the option to turn into a product if it works well.
- Use Neon (Postgres) from the start — no DB migration needed later
- Include `userId` (default: "default") on all user-facing tables — auth bolt-on ready
- Keep API routes clean and user-agnostic
- No auth yet — add Clerk when the product transition happens
- No payments yet — add Stripe when monetization is clear
```

Personal first, maybe product later (with Clerk):
```
Building for personal use first, with the option to turn into a product if it works well.
- Use Neon (Postgres) from the start — no DB migration needed later
- Include `userId` (default: "default") on all user-facing tables
- Clerk auth scaffolded — middleware protects all routes, `getUserId()` returns userId or "default"
- Keep API routes clean and user-agnostic — every route uses `getUserId()` for data scoping
- No payments yet — add Stripe when monetization is clear
```

Product from day one:
```
Building as a product from the start. Multi-user, possibly paid.
- Neon (Postgres) for database
- Auth (Clerk) included from Phase 1 — middleware + sign-in/sign-up + getUserId()
- Consider Stripe integration in early milestones
- Include userId on all tables, enforced via middleware
- Plan for onboarding flow, settings page, and admin
```

**Database-specific additions to tech stack section:**

For personal tool only (SQLite):
```
- **SQLite + Prisma** (file-based DB, `{{dbname}}.db` is gitignored)
```

For maybe-product / product (Neon):
```
- **Neon (Postgres) + Prisma** (free tier via Vercel Marketplace)
- All user-facing tables include `userId` field (default: "default")
```

For deployed apps:
```
- **Neon (Postgres) + Prisma** (via Vercel Marketplace integration)
- DATABASE_URL configured in Vercel environment variables
```

**Expo-specific `{{TECH_STACK}}` fill:**
```
- **Expo Router** (SDK 52, file-based routing, web + iOS + Android)
- **NativeWind v4** (Tailwind CSS for React Native)
- **Hono** (lightweight API, Vercel serverless)
- **TanStack Query** (data fetching + offline caching)
- **Prisma + Neon** (PostgreSQL, free tier)
- **Turborepo** (monorepo: apps/mobile, apps/api, packages/db)
```

**Expo-specific `{{CODE_CONVENTIONS}}` fill:**
```
- Use NativeWind className for styling (not StyleSheet)
- Use `<View>` and `<Text>` from react-native (not HTML elements)
- Use TanStack Query hooks for data fetching (useQuery, useMutation)
- API client lives in apps/mobile/lib/api.ts
- Shared DB logic goes in packages/db, API routes in apps/api/src/routes/
- Use Platform.select() for platform-specific behavior
```

**Expo-specific `{{FILE_STRUCTURE}}` fill:**
```
apps/mobile/app/     — Expo Router pages (file-based routing)
apps/mobile/components/ — React Native components
apps/mobile/lib/     — Utilities, API client, hooks
apps/api/src/routes/ — Hono API route handlers
apps/api/src/services/ — Business logic
packages/db/prisma/  — Schema, migrations, seed data
packages/db/src/     — PrismaClient re-export
```

### Step 4b: Scaffold Clerk Auth (Local projects only, if auth selected)

Skip if auth was not selected or this is a Replit project. Otherwise scaffold the files in [references/clerk-auth.md](references/clerk-auth.md).

### Step 5: Generate .claude/STATUS.md (Local projects only)

Skip this step for Replit projects.

Generate a lightweight status file that dev Claude reads at session start instead of querying GitHub Issues (saves context).

**Format:**
```markdown
# {{PROJECT_NAME}} — Project Status

> **Keep this file updated.** When you complete an issue, mark it `[x]` here and close the GitHub issue.
> When you start a new session, read this file for a quick overview.
> GitHub Issues remains the source of truth for descriptions, comments, and planning — this file is the lightweight session index.

**GitHub:** https://github.com/<you>/{{repo-name}}
**Architecture Doc:** {{ARCH_DOC_PATH}}

## Phase 1: {{milestone_name}}
- [ ] #XXX: Issue title
- [ ] #XXX: Issue title

## Phase 2: {{milestone_name}}
- [ ] #XXX: Issue title

## Summary
- **Done:** 0/{{total}}
- **Remaining:** {{total}}
- **Next up:** Phase 1
```

**Rules:**
- One section per milestone, in order
- One checkbox line per issue: `- [ ] #XXX: title`
- Summary at the bottom with counts and what's next
- When a phase is fully complete, append `— COMPLETE` to the heading
- Dev Claude updates this file as it works (marks `[x]`, updates Summary)
- STATUS.md gets committed alongside code changes

### Step 6: Generate .claude/settings.json (Local projects only)

Skip this step for Replit projects.

**Choose the right base template based on stack:**

**Next.js projects:** Read from `~/.claude/templates/settings.json.template`.
Add tech-stack-specific allow rules:
```json
"Bash(npx prisma *)",
"Bash(npx shadcn@latest add *)",
"Bash(npm run dev)",
"Bash(npm run build)"
```

**Expo projects:** Read from `~/.claude/templates/settings.json.expo.template`.
This already includes `npx expo`, `npx prisma`, `npx turbo`, `npx tsx` in the allow list. No additional rules needed — the template is ready to use as-is.

**Python:**
Read from `~/.claude/templates/settings.json.template`. Add:
```json
"Bash(python *)",
"Bash(pytest *)",
"Bash(uv *)"
```
(Note: `pip install` and `uv add` should NOT be in allow — require confirmation, same as npm install)

**General rules for all stacks:**
- Add framework-specific CLI commands to allow list
- Keep `npm install` OUT of allow (requires user confirmation)
- Keep the full deny list from the base template

### Step 7: Commit and Push (Local projects only)

```bash
cd ~/Development/{{repo-name}}
mkdir -p .claude
# Write CLAUDE.md, STATUS.md, and settings.json to .claude/
git add .claude/CLAUDE.md .claude/STATUS.md .claude/settings.json
git commit -m "Add project config: GitHub Issues tracking, status index, security settings

Sets up Claude Code with GitHub Issues as source of truth, STATUS.md as
lightweight session index, approved package list, and security
guardrails for dev sessions.

Co-Authored-By: Claude <noreply@anthropic.com>"
# First-time setup is the one exception to the ship gate: the repo is empty and nothing is live yet.
git push -u origin main
```

### Step 7b: Deploy to Vercel (Deployed projects only)

Follow [references/vercel-deploy.md](references/vercel-deploy.md).

### Step 8: Summary

**For local projects:**
```
## Project Initialized: {{Project Name}}

**GitHub:** {{repo URL}}
**Vercel:** {{vercel URL or "local-only, no deployment"}}
**Local:** ~/Development/{{repo-name}}

### What's Set Up
- GitHub repo with {{N}} milestones and {{N}} issues
- Architecture doc: {{doc path or "not yet created"}}
- `.claude/CLAUDE.md` — GitHub Issues workflow + approved packages + conventions
- `.claude/STATUS.md` — lightweight issue index (dev Claude reads this instead of querying GitHub)
- `.claude/settings.json` — security settings (install requires confirmation)
- Vercel project linked with env vars (if deployed)

### Next Steps
1. `cd ~/Development/{{repo-name}} && claude` to start building
2. Dev Claude reads STATUS.md at session start, updates it as issues complete
3. GitHub Issues stays in sync — dev Claude updates both STATUS.md and closes issues
4. Check GitHub Issues for progress anytime
```

**For Replit projects:**
```
## Project Initialized: {{Project Name}}

**GitHub:** {{repo URL}}
**Platform:** Replit

### What's Set Up
- GitHub repo with {{N}} milestones and {{N}} issues
- Each issue includes a Replit Agent Prompt section
- Architecture doc: {{doc path or "not yet created"}}

### Workflow
1. Open an issue on GitHub → copy the Replit Agent Prompt
2. Paste into Replit Agent
3. When done, come back here and tell me what was completed
4. I'll close the GitHub issues accordingly

### Updating Issues After Replit Work
Tell me:
- Which issues were completed
- Any decisions made or deviations from plan
- Any blockers or new work discovered
And I'll update GitHub Issues for you.
```

---

## Replit Issue Format

For Replit projects, append the section described in [references/replit.md](references/replit.md) to each issue body.

## Tech Stack Defaults

See [references/stack-defaults.md](references/stack-defaults.md) for the default stack per project type.

## Error Handling

- If GitHub repo creation fails, stop and report
- If starter template doesn't exist yet, fall back to `gh repo create` without template
- If user cancels at any step, save progress (e.g., if repo created but no issues yet, note that)

## Notes

- Requires the `gh` CLI for GitHub Issues management
- `npm install` is deliberately NOT in the allow list — dev Claude must ask the user before installing packages
- `npx -y` is denied to prevent auto-running unknown packages
- The architecture doc is the single source of technical truth; the CLAUDE.md points to it
- Issues should have enough context in their descriptions that dev Claude can pick them up without extra conversation
- For Replit projects, the Replit Agent Prompt on each issue IS the context — make it thorough
- Default to Next.js 16 for new projects (not 15). `create-next-app@latest` gives you 16.
- For universal apps, default to Expo SDK 52 + Turborepo monorepo using `starter-expo` template.
- Auth is NOT included by default but can be opted into during setup. When selected, Clerk is scaffolded with the standard pattern (middleware + getUserId + sign-in/sign-up pages).
- When Clerk is selected, add `@clerk/nextjs` (and optionally `@clerk/themes`) to the approved packages list in CLAUDE.md.
- Design data models with a `userId` field from the start regardless of auth choice.

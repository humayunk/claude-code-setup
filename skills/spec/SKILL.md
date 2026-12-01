---
name: spec
description: Convert a researched idea into an agent-ready build spec. Use when user says "/spec", "spec out X", or wants to take an idea from researched to buildable. Reads a /idea file and writes specs/SLUG.md — a structured prompt an agent (or /init-project) can pick up to start building.
---

# /spec

Takes a researched idea from `Ideas/` in your notes repo (`$IDEAS_REPO`, same as /idea) and turns it into a spec file structured as an agent prompt. The spec is what `/init-project` (or any coding agent) consumes to bootstrap and start building.

## Storage

**Repo (same as /idea):** `$IDEAS_REPO`. Ideas in `Ideas/` (domain subfolders; glob `Ideas/**/<slug>.md`), specs in `Ideas/specs/`.

**Spec files:** `specs/<slug>.md` (no date prefix — one spec per idea, slug is the join key)

**Parent idea file:** `Ideas/<Domain>/YYYY-MM-DD-<slug>.md`

## Usage

```
/spec <slug>              # Generate spec from a researched idea
/spec --update <slug>     # Re-generate spec (overwrites — use after idea changes)
```

If user passes the title instead of the slug, slugify it and find the matching idea file.

## Preconditions

The parent idea file MUST exist and have `status: researched` (or higher). If `status: raw`:

> The idea is still raw. Run `/idea --research <slug>` first to get competitive landscape + verdict, then `/spec` can build on that. Want me to do that now?

Don't auto-run research from /spec — keep skills single-purpose.

If verdict is `Kill`:

> The idea's verdict was Kill. Specifying anyway? (Y/N)

## Process

### Step 1: Read the idea file

Parse the parent idea .md. Extract:
- Title, tags, frontmatter
- Verdict (Build / Iterate / Kill)
- Opportunity Statement
- Features (Core MVP, Differentiators, Nice-to-Have)
- Architecture Sketch (data model, screens, AI integration)
- Recommended Tech Stack

### Step 2: Generate the spec

The spec is **structured as an agent prompt** — not a PRD. An agent should be able to read it and start building without further clarification.

**Decide if this is a visual product.** Look at the idea's tags + features. Visual = anything with a UI (web app, mobile, dashboard, site, tool with a screen). Non-visual = CLI, library, backend service, script, infra. If visual → include the Design Brief at the end. If non-visual → set the Design Brief section to `_(skipped — non-visual product)_` and remove M0 from Milestones.

Write to: `$IDEAS_REPO/Ideas/specs/<slug>.md`

Use this structure:

```markdown
---
idea: Ideas/<Domain>/YYYY-MM-DD-<slug>.md
created: YYYY-MM-DD
status: draft
repo: null
---

# Spec: [Title]

> **For the agent:** You are bootstrapping this project from scratch. Read this entire spec before writing any code. When you finish, the user will run `/init-project` to wire up the GitHub repo + issues from your output.

## Goal

[1-2 sentences. What success looks like for the MVP.]

## Target User

[Who this is for, from the idea's research. Be specific — not "developers" but "solo developers on Claude Max who want a glanceable command reference."]

## Opportunity Statement

[Pulled verbatim from the idea file's Opportunity section.]

## In Scope (MVP)

Build these. Nothing else.

- [ ] Feature 1 — concrete acceptance criterion
- [ ] Feature 2 — concrete acceptance criterion
- [ ] Feature 3 — concrete acceptance criterion

## Out of Scope

Explicit cuts to prevent scope creep:

- ❌ Feature X — defer to v2
- ❌ Feature Y — not worth the complexity
- ❌ Feature Z — covered by an existing tool

## Non-Goals

What this product is NOT. Helps the agent reject misguided choices:

- Not a [thing it could be confused with]
- Not trying to [thing competitors do that this avoids]

## Tech Stack (locked-in)

These choices are decided. Don't re-litigate during build.

- **Framework:** [specific choice + version]
- **Language:** TypeScript
- **Database:** [specific choice]
- **Auth:** [specific choice]
- **AI:** [model + SDK]
- **Hosting:** [specific choice]
- **Key libraries:** [list]

## Data Model

Concrete tables/collections. Include field types and relationships.

```ts
// Example: Drizzle schema sketch
export const projects = pgTable("projects", {
  id: text("id").primaryKey(),
  // ...
});
```

## Key User Flows

Step-by-step for the most important flows. Agent should turn these into routes + components.

### Flow 1: [name]
1. User does X
2. System does Y
3. User sees Z

### Flow 2: [name]
1. ...

## Acceptance Criteria

MVP is "done" when ALL of these are testable + true:

- [ ] [Criterion 1 — observable behavior]
- [ ] [Criterion 2]
- [ ] [Criterion 3]

## Milestones

Suggested build order. Each milestone is a meaningful demo-able slice.

### M0: Design (visual products only — skip for CLI/API/library)
- Run the Design Brief at the bottom of this spec through Claude Design (`claude.com/plugins/design`)
- Export HTML/CSS + `design.md` design system
- Commit the export to `/design` in the repo as the visual seed

### M1: Foundation
- Scaffold + auth + DB schema + deploy a "hello world"
- If M0 ran: import the design system tokens (colors, typography, components) into Tailwind config + shadcn

### M2: Core feature
- [the one thing this product does]

### M3: Polish
- Edge cases, error states, empty states, copy pass

### M4: Launch-ready
- Landing page, signup flow, billing if applicable

## AI Integration Points

For each AI feature: what it does, what context it needs, what model, prompt-cache strategy.

- **[Feature]** — Model: Claude Sonnet 4.6. Context: [what gets sent]. Cache: [system prompt + reference docs]. Output: [shape].

## Risks / Open Questions

What the user needs to decide before or during build:

- ❓ [Question 1]
- ❓ [Question 2]

## Repo Conventions

When `/init-project` runs, it will set up:
- GitHub Issues as source of truth
- `develop` branch as integration target (feature branches → develop → main)
- Auto-push on non-main branches, ask before pushing to main
- Atomic commits, feature branches for non-trivial work

## Agent Instructions

When you start building:

1. **Read this spec end to end.** Don't start scaffolding until you've internalized the data model and key flows.
2. **Check for `/design` in the repo.** If it exists, the user has already run Claude Design — import the design system into Tailwind/shadcn before writing components. Don't invent your own colors or spacing.
3. **Start at M1** (or M0 if `/design` is missing and this is a visual product — pause and ask the user to run the Design Brief first).
4. **Open a GitHub Issue per milestone task.** Use the labels `/init-project` set up.
5. **Ask before merging to main.** Pushes to main trigger Vercel builds.
6. **If you hit an open question:** Pause and ask the user. Don't guess.
7. **If you finish and have token budget left:** Polish, write tests for the core flow, draft a README.

## Design Brief (for Claude Design)

> **Include this section only for visual products** (web apps, mobile apps, dashboards, sites). Skip for CLI tools, libraries, backend services, scripts — set this section to `_(skipped — non-visual product)_`.

Everything below is meant to be copy-pasted as the opening message in [Claude Design](https://claude.com/plugins/design). It produces an interactive prototype + design system that exports to `/design` in the repo.

<!-- paste into Claude Design -->

```
I'm building [Product Name]: [one-sentence description from the idea's Opportunity Statement].

Target user: [from spec's Target User]

What I need from you in this session:
1. A working interactive prototype covering the key screens listed below
2. A coherent design system: color palette, typography scale, spacing, key components (buttons, inputs, cards, navigation, side panes)
3. Export-ready HTML/CSS I can drop into a Next.js + Tailwind + shadcn/ui codebase

Brand direction:
- [3-5 adjectives — e.g. "playful but precise", "dark-mode-native", "developer-tool aesthetic"]
- [Reference brands or sites if relevant — e.g. "feel like Linear meets the Stripe docs"]
- [Any hard constraints — e.g. "must work for users with color blindness", "must look good as a screenshot"]

Key screens to design:
1. **[Screen name]** — purpose and primary action
2. **[Screen name]** — purpose and primary action
3. **[Screen name]** — purpose and primary action

Key interactions:
- [e.g. "Hover on a cell slides a side pane from the right"]
- [e.g. "Filter input highlights matching cells, dims others"]

Things to NOT design (out of scope):
- [Anything from the spec's Out of Scope section]

When you're done, export:
- All screens as HTML/CSS
- A `design.md` documenting the design system (colors as CSS variables, typography classes, component patterns)
- Any decisions you made and why
```
```

### Step 3: Update parent idea

In the parent idea file:
- Set `status: specced`
- Set `spec: specs/<slug>.md` in frontmatter

### Step 4: Regenerate README

Add a "Specced" section to the README index. Specced ideas live in their own section (between Researched and Building).

### Step 5: Commit + push

```bash
cd "$IDEAS_REPO"
git add -A
git commit -m "Spec: [Title]

Co-Authored-By: Claude <noreply@anthropic.com>"
git push
```

### Step 6: Offer next step

If the spec includes a Design Brief (visual product):

> Spec written. Recommended order:
> 1. Copy the **Design Brief** at the bottom into [Claude Design](https://claude.com/plugins/design) → get an interactive prototype + design system export
> 2. Save the export to `/design` in the new repo
> 3. Run `/init-project` — it'll scaffold using the spec + the design system as the visual seed

If the spec skipped the Design Brief (non-visual product):

> Spec written. Two ways forward:
> 1. Run `/init-project` here to bootstrap a real repo + issues from this spec
> 2. Paste the spec into a fresh Claude Code session in a new repo and let an agent build it

## Guidelines

- **Be concrete.** "TypeScript" not "a typed language." "Drizzle ORM" not "an ORM."
- **Acceptance criteria must be observable.** "User can sign in with Google" beats "auth works."
- **Out of Scope is mandatory.** Most spec failures come from unclear cuts.
- **Lock tech choices.** If the idea's research had alternatives, pick one here. Agents waste tokens re-debating decisions.
- **Milestones are demo-able slices.** Each milestone should be something you could show someone.
- **The spec IS the prompt.** Write the "Agent Instructions" section assuming an agent will read it cold.

## --update mode

If `/spec --update <slug>` is called:
1. Read the current spec
2. Re-read the parent idea (which may have been updated)
3. Regenerate the spec, preserving manual edits where possible (look for sections marked `<!-- preserved -->` — leave them alone)
4. Commit message: `Update spec: [Title]`

## Related Skills + Tools

- `/idea` — Upstream: capture + research the idea before specifying
- **Claude Design** ([claude.com/plugins/design](https://claude.com/plugins/design)) — Middle step for visual products: consumes the Design Brief, exports a design system + HTML/CSS
- `/init-project` — Downstream: bootstrap a real repo from this spec (+ design export if it exists)

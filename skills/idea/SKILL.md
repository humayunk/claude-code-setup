---
name: idea
description: Capture AND research an idea in one shot. Use when user says "/idea", "I have an idea", or wants to brainstorm/validate a concept. Always produces a fully-researched .md file with competitive landscape, opportunity, features, architecture, recommended tech stack, and verdict — no asking. Saves to the Ideas folder of your private notes repo.
---

# /idea

Single skill that captures AND researches an idea in one shot. The whole premise: user blurts an idea, walks away with a fully laid-out markdown file. No asking "want me to research?" — research is always included by default.

## Storage

**Repo:** a private notes repo you set once, referred to below as `$IDEAS_REPO` (for example `~/notes`).

**Ideas live in `Ideas/`.** Keeping capture, research and reading in one repo means a notes app (Obsidian, etc.) and any capture bot see the same files.

**Idea files:** `Ideas/<Domain>/YYYY-MM-DD-kebab-slug.md` — domain folders are Product, Business, Content, Story, Other; dropped/parked live in Archive/. Find an existing idea by globbing `Ideas/**/<slug>.md`.

**Status vocabulary:** `raw` · `researched` · `specced` · `building` · `parked` · `dropped`.

If something else captures ideas as `raw` (a voice-note bot, a phone shortcut), research those too and set `researched`, keeping the original wording intact.

## Usage

```
/idea <description>                    # Capture + auto-research (DEFAULT)
/idea --quick <description>            # Capture only, status: raw (offline/short on time)
/idea --research <slug>                # Re-research an existing raw idea
/idea --park <slug>                    # Move to parked
/idea --kill <slug>                    # Move to dropped
```

If the user says "research the X idea" or "brainstorm X further", treat it as `--research <slug>`.

## Default behavior: capture + full research, one shot

When the user invokes `/idea <description>`:

1. **Extract** title, tags, the idea, why it's interesting, raw notes from the blurt. Don't ask clarifying questions unless something critical is missing.
2. **Run the full research pass** (competitive landscape → opportunity → features → architecture + tech stack → verdict).
3. **Write the file** with `status: researched` and ALL sections filled.
4. **Commit + push.**
5. **Offer `/spec`** as the next step if verdict is Build.

Do NOT pause between steps to ask the user permission. The user invoked /idea, the contract is a complete file.

If a section truly can't be filled (e.g., zero competitors found), say so explicitly in the section rather than skipping it.

## Output file structure

Path: `$IDEAS_REPO/Ideas/<Domain>/YYYY-MM-DD-slug.md`

```markdown
---
status: researched
created: YYYY-MM-DD
tags:
  - tag1
  - tag2
repo: null
spec: null
---

# [Title]

## The Idea

[1-3 sentences]

## Why It's Interesting

[Pain point, motivation, what triggered it]

## Raw Notes

[Verbatim dump from user]

## Research

### Competitive Landscape

#### Direct Competitors
| Tool | Pricing | Key Features | Weakness / Gap |
|------|---------|--------------|----------------|
| ... | ... | ... | ... |

#### Adjacent Tools
- [Tool] — does X but not Y

#### Market Signals
- [trend]

#### User Pain Points
- [pain]

### Opportunity

- **The Gap:** ...
- **The Angle:** ...
- **The Moat:** ...
- **Build vs Exist:** ...

**Opportunity Statement:**
> [Product] is a [category] that [differentiator]. Unlike [competitors], it [unique value]. Built for [user] who [pain].

### Features

**Core (MVP)**
- Feature — why

**Differentiators**
- Feature — why

**Nice-to-Have (post-MVP)**
- Feature

**Future / Maybe**
- Feature

### Architecture Sketch

**Data Model (high-level)**
- [Entity] — purpose, key fields

**Key Pages / Screens**
| Route | Purpose |
|-------|---------|
| /... | ... |

**AI Integration Points**
- [Where AI adds value, what context it needs]

### Recommended Tech Stack

Always include this section. Be opinionated — recommend specific choices, not menus.

- **Framework:** [e.g. Next.js 15 App Router] — why
- **Language:** TypeScript (default) — why
- **Database:** [e.g. Postgres + Drizzle] — why
- **Auth:** [e.g. Clerk, Better-Auth] — why
- **AI:** [Anthropic SDK, model recommendation] — why
- **Hosting:** [e.g. Vercel] — why
- **Key libraries:** [shadcn/ui, tRPC, etc.] — why
- **Notable risks/tradeoffs:** [what this stack is bad at, when to revisit]

Bias toward my default stack when reasonable:
- Next.js + TypeScript + Tailwind + shadcn/ui
- Postgres (Supabase or Vercel Postgres)
- Anthropic SDK with prompt caching
- Vercel hosting
- GitHub Issues for tracking

### Verdict

**Green Lights:**
- ...

**Red Flags:**
- ...

**Verdict:** Build / Iterate / Kill

**Reasoning:** [1-2 sentences]

## Next Steps

- [ ] Run `/spec <slug>` to generate the agent-ready build spec
- [ ] [Other actionable follow-ups]
```

## Research phase guidance

**Competitive landscape** — Use WebSearch. Cap at 3-5 direct competitors, 2-3 adjacent tools. Don't write a market research report.

**Opportunity** — Be honest. If something great already exists, say so. Build vs Exist should be a clear take, not a hedge.

**Optimism mandate:** honest verdicts stay, but research is angle-HUNTING, not just threat-listing. Spend as much effort finding what could work as finding what's taken. Concretely:
- Every idea file must contain at least one genuinely promising angle — a wedge, reframe, niche, or distribution path — argued for as energetically as the red flags are. If the best angle is adjacent to the original blurt, chase it (that's often the most valuable output).
- Every **Kill** verdict must include a **"The Salvage"** line: the single most promising thing this research uncovered and where it should go next (a new idea file, an existing project, a zero-build version).
- A crowded market is evidence of demand, not an auto-kill. The Candle lesson (a couples app that grew in a market that already had Paired and others): personal pain + tiny delightful scope + a distribution experiment can beat saturation logic. Before killing for "exists already," genuinely ask what a 10x-smaller, weirder, or more personal version looks like and whether a cheap distribution test could validate it.
- Lead the recap with what's alive, not what's dead.

**Features** — Bias toward MVP minimalism. Differentiators should be specific, not "better UX."

**Architecture sketch** — Lightweight. Full architecture doc lives in `/spec` and later in `/init-project`.

**Tech stack** — Opinionated single-line recommendations with one-line justifications. Don't list options — pick one. The user can override.

**Verdict** — Build / Iterate / Kill. No "depends." If Iterate, say what specifically would unlock a Build verdict.

## --quick mode (raw capture only)

Skip research entirely. Use only when user explicitly passes `--quick` or context makes it obvious (e.g. user says "just jot this down for now").

Writes the file with `status: raw` and only the capture sections. Skips Research, Recommended Tech Stack, Verdict. Adds a note in Next Steps: `- [ ] Run `/idea --research <slug>` for full research pass`.

## Slug generation

Lowercase, kebab-case, ≤5 words, derived from title.

Examples:
- "Claude Max Usage Tracker" → `claude-max-usage-tracker`
- "Bookstore + cafe" → `bookstore-cafe`

## Updating the README

Regenerate `README.md` after every change. Algorithm:

1. Read all `Ideas/**/*.md` files
2. Parse frontmatter `status:` and first `# Heading`
3. Read first sentence of `## The Idea` as the description
4. Group by status into 6 sections: Raw, Researched, Specced, Building, Parked, Dropped
5. Write the index, preserving the explanatory content below it

Each idea: `- [Title](Ideas/<Domain>/filename.md) — description`

Empty sections: `_(none yet)_`

**Always preserve everything below the index** — only the index section is regenerated.

## Git rules

- Always auto-commit + push (user preference, repo is private)
- One commit per /idea invocation
- HEREDOC commit messages with Co-Authored-By trailer
- Commit message format: `Add idea: [Title]` (capture+research) | `Research: [Title]` (re-research) | `Quick: [Title]` (--quick) | `Park: [Title]` | `Kill: [Title]`

## Status updates (--park, --kill)

For `--park <slug>` or `--kill <slug>`:
1. Find file by slug
2. Update `status:` in frontmatter
3. Regenerate README
4. Commit + push

## After capture+research, offer /spec

If verdict is **Build**:
> Verdict is build. Want me to run `/spec <slug>` to generate the agent-ready build spec?

If **Iterate**:
> Verdict is iterate — what specifically would unlock a Build verdict? Refine + re-research, or park it.

If **Kill**:
> Verdict is kill. Want me to mark it `--kill`?

Do NOT chain directly into `/spec` automatically — user decides when to graduate from idea to spec.

## Guidelines

- **No asking permission to research.** The /idea contract is: blurt → full document. Always.
- **Be opinionated.** Tech stack, verdict, features — give specific picks with reasons.
- **Honest research.** If something great already exists, say so.
- **Time-box.** A capture+research pass should take 3-8 minutes, not 30.
- **One idea per file.** If user dumps multiple, create multiple files.
- **Keep user's words verbatim** in Raw Notes.

## Related Skills

- `/spec` — Generate an agent-ready build spec from a researched idea (next step in the flow)
- `/init-project` — Bootstrap a real repo (consumes the spec, not the idea directly)

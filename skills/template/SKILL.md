---
name: template
description: Extract a reusable implementation pattern from the current project and save it to the playbook repo. Use /template to document a feature, component, or architecture for reuse in other projects.
disable-model-invocation: true
---

# /template

Extract an implementation pattern from the current codebase and save it to your private `playbook` repo for future reference.

## Usage

```
/template [feature or component to document]
```

Examples:
- `/template the streaming chat with AI SDK`
- `/template the weekly report generation pipeline`
- `/template the Clerk auth + middleware setup`

## Playbook Repo

```
~/Development/<you>/playbook/
```

GitHub: `<you>/playbook` (private)

### Directory Structure

```
playbook/
  scaffolding/    — project bootstrap templates (CLAUDE.md, settings.json)
  patterns/       — reusable implementation patterns
```

New patterns go in `patterns/`.

## Process

1. **Explore the feature** — Read all relevant files (components, API routes, schema, types) to fully understand the implementation
2. **Identify the reusable pattern** — Strip away domain-specific details, extract the transferable architecture
3. **Write the pattern doc** — Create a markdown file in `patterns/` following the format below
4. **Commit and push** — Add to the playbook repo with a descriptive commit message
5. **Report back** — Tell the user the filename and what's covered

## Pattern Doc Format

Use kebab-case filenames: `d3-force-graph-pattern.md`, `streaming-chat-pattern.md`

```markdown
# Pattern Name

One-line description of what this pattern does and where it was extracted from.

**Source:** `project/path/to/main/file.tsx` (line count)

---

## Architecture

High-level diagram or flow showing the layers (DB → API → UI).

## 1. Database Schema

Prisma models with comments explaining key design decisions.

## 2. API Route(s)

Route signatures, request/response shapes, key implementation details.

## 3. Component(s)

The main React component(s) with inline comments. Include full working code
that someone could copy and adapt — not pseudocode.

## 4. Page Layout

How the component is wired into a page (state management, callbacks).

## 5. Dependencies

What packages are needed.

## 6. Adaptation Checklist

Step-by-step list for porting this pattern to a new project:
1. Schema — what to copy and rename
2. API — what routes to create
3. Components — what to adjust (constants, colors, labels)
4. Wiring — how to integrate into pages
```

Sections can be added/removed based on the pattern. The goal is: someone (including future you) can read this doc and implement the same feature in a new project without looking at the original source.

## What NOT To Do

- Don't include domain-specific data (hardcoded IDs, project-specific business logic)
- Don't create superficial overviews — include real, working code
- Don't skip the adaptation checklist — that's the whole point
- Don't push without committing to the playbook repo

## Replit Issue Format

When creating issues for Replit projects, append this section to each issue body:

```markdown
### Replit Agent Prompt

> Copy and paste this into Replit Agent:

[Self-contained prompt that includes:]
- What to build (the issue's requirements)
- Relevant context from the architecture doc
- File paths and naming conventions
- Acceptance criteria
- What NOT to do (constraints)

[The prompt should be fully self-contained — Replit Agent has no access to GitHub or the architecture doc, so all necessary context must be inline.]
```

**Guidelines for Replit prompts:**
- Include enough context that the agent can work without external references
- Reference specific file paths from the architecture doc
- Include the acceptance criteria verbatim
- Add "Do not modify..." constraints for files/features that should be left alone
- Keep prompts focused on one issue's scope — don't leak other issues' work

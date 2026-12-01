---
name: log-bug
description: Turn a bug report (text + screenshots) into a well-formed GitHub issue with embedded images, repro steps, and context. Use with /log-bug, "log this bug", "file a ticket for this", "report these bugs", or when the user describes problems they hit in an app with screenshots attached.
---

# Log Bug Skill

Turns a casual bug report — usually a voice-note-style dump plus screenshots — into one or more clean GitHub issues, with the screenshots embedded and enough context that an agent (or human) can pick it up cold.

## When to Activate

- User says "/log-bug" or "log this bug" / "log these bugs"
- User says "file a ticket" / "create an issue for this"
- User describes one or more problems they hit while testing, especially with screenshots attached
- User pastes screenshots and describes what's wrong

## Core Principle

Reporters describe symptoms, not causes. Your job is to:
1. Split a multi-bug dump into **separate, atomic issues** (one bug = one issue).
2. Add the technical context they can't — likely root cause, affected files, repro steps.
3. Attach the relevant screenshot(s) to the right issue.
4. Triage severity (P0–P3) and pick the right repo.

Don't ask the reporter to triage. Categorize, label, and file everything, then report what you filed. Only pause if a "bug" is actually a feature/research question — flag those and file them as `feature`/`task`, not `bug`.

## Process

### 1. Identify the repo(s)

Bugs go in the repo where they're **fixed**, which may not be where they're *seen*:
- UI / navigation / client crashes / mobile auth → `<owner>/<app>-mobile`
- API timeouts, server errors (5xx), data processing, web endpoints → `<owner>/<app>` (the web/API repo)
- A single report can spawn issues in **both** repos. Cross-link them in the issue bodies.

Run `gh repo view --json nameWithOwner` in the working dir to confirm the current repo, but route each bug to its correct repo regardless of cwd (use `--repo owner/name`).

### 2. Split the dump into atomic bugs

Re-read the user's report and list each distinct problem. Merge duplicates; split anything that's really two bugs. Separate genuine bugs from feature ideas / open questions.

### 3. Triage each one

- **P0** — blocks release / App Review, data loss, auth broken, crash on launch
- **P1** — major feature broken, no workaround, hits most users
- **P2** — degraded UX, has a workaround, or affects a subset
- **P3** — polish, cosmetic, edge case

Label: `bug` + one of `P0`/`P1`/`P2`/`P3`. Use `feature` or `task` (not `bug`) for ideas/research.

### 4. Attach screenshots

`gh` cannot upload image attachments directly, so embed them via the repo:

1. Figure out which screenshot(s) belong to which bug (the user usually narrates in screenshot order). Source images are typically in `~/Downloads/IMG_*.PNG` or pasted into the chat (cached under `~/.claude/image-cache/<session>/`). **Read the images** to confirm what each shows before assigning it.
2. Create the issue first (step 5) to get its number `NN`.
3. Copy the relevant image(s) into the repo at `docs/bug-reports/<NN>-<slug>/` with descriptive names (e.g. `apple-signin-error.png`).
4. Commit on a throwaway branch and push:
   ```
   git checkout -b bug-shots/<NN>-<slug>
   git add docs/bug-reports/<NN>-<slug>/
   git commit -m "docs: screenshots for #<NN>"
   git push -u origin bug-shots/<NN>-<slug>
   ```
   (Mobile/web *repo* pushes to non-main branches are safe — they don't trigger paid Vercel prod builds. Never push images to `main`.)
5. Embed in the issue with a raw URL pointing at that branch:
   ```
   ![](https://github.com/<owner>/<repo>/blob/bug-shots/<NN>-<slug>/docs/bug-reports/<NN>-<slug>/<file>.png?raw=true)
   ```
   Update the issue body with `gh issue edit <NN> --body-file ...` after pushing.

If there are no screenshots, skip this entirely — don't block on it.

### 5. Create the issue

Use this body template (write to a temp file, pass with `--body-file` to keep formatting):

```markdown
## What happens
<plain-language symptom, in the user's words, cleaned up>

## Where
<screen / flow / endpoint — e.g. "Sign-in screen, tapping Sign in with Apple">

## Screenshot
![](<raw url, added after the image branch is pushed>)

## Expected
<what should happen instead>

## Likely cause / notes
<your technical read: suspect files, error strings, config, root-cause hypothesis.
Mark clearly as hypothesis vs confirmed. Include exact error text verbatim.>

## Repro
1. ...

## Severity
P0/P1/P2/P3 — <one-line justification>

---
*Filed via /log-bug from a TestFlight testing session on <date>.*
```

Create with:
```
gh issue create --repo <owner>/<repo> \
  --title "<concise, specific title>" \
  --label bug --label P1 \
  --body-file <tempfile>
```

For cross-repo bugs, add a line linking the sibling issue (`Related: <owner>/<app>#NN`).

### 6. Report back

Give the user a tight summary table: issue number + link, title, severity, repo. Call out which one is the showstopper. Do NOT start fixing unless asked — this skill files, it doesn't fix.

## Notes

- Keep titles specific: "Apple sign-in fails with oauth_token_apple strategy error" not "Sign-in broken".
- Always include the **exact error string** verbatim — it's the most searchable, debuggable part.
- Convert relative dates ("last week") to absolute in the issue.
- This project tracks in **GitHub Issues**. Reference issue numbers in any follow-up commits with `Fixes #NN`.

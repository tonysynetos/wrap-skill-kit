---
description: Session wind-down — leave the next session able to resume with zero context loss, and at higher tiers flush everything durable into your source-of-truth files. Tiers nest — `light` (continuity only, ~1 min) ⊂ `quick` (+ review + commit) ⊂ `full` (+ memory, backlog, cleanup). Plus `digest` (verify the pending queue only). Composes wi-session-reviewer, wi-flag, and (if installed) consolidate-memory / finishing-a-development-branch — never reinvents them.
argument-hint: "[light | quick | full | digest]   (default full · light ~1m · quick ~4m · full ~10m · digest = verify queue only)"
---

# /wrap — session wind-down

Goal: **nothing important lives only in chat, and the next session opens clean.** Be fast and
repo-aware — **skip any step that doesn't apply and say so in one line, not a paragraph.**
Never commit, push, deploy, or send without explicit approval.

## Levels — what each includes

Tiers **nest: light ⊂ quick ⊂ full.** `digest` is a standalone maintenance pass (no wind-down).

| Component | light ~1m | quick ~4m | full ~10m | digest |
|---|:--:|:--:|:--:|:--:|
| Snapshot (input to everything) | ✓ | ✓ | ✓ | |
| **A · Resume Map block** — forward: where-to-look + active thread (hook-injected if you install the resume-inject hook) | ✓ | ✓ | ✓ | |
| **B · Session-summary log** — backward: accomplished/changed → pending-digest | ✓ | ✓ | ✓ | |
| **C · Git state** — where the work lives | note only | + commit | + commit | |
| **D · Session review** — `wi-session-reviewer` | | ✓ | ✓ | |
| **E · Handoff prose** — WIP · next · gotchas (below the block) | | ✓ | ✓ | |
| **F · Memory** — reconcile against your own memory/notes store, if you keep one | | | ✓ | |
| **G · Backlog flush** — `wi-flag`: move finished items to Done, refresh Open | | | ✓ | |
| **H · Digest** — verify pending queue → decisions/state | | | ✓ | ✓ (only this) |
| **I · Cross-surface** — a row in whatever cross-tool log you keep, if any | | | ✓ | |
| **J · Cleanup** — dev servers, stray processes, open loops | | | ✓ | |

Every tier ends with the **one-line chat summary** (bottom of this file). Anything a tier skips,
skip silently or in one line — never a paragraph explaining the skip.

## Step -1 — Unsaved-plan pre-check (all tiers, before routing)
Before anything else: if the most recent substantive assistant turn contains a table or plan
>~200 words with **no matching file write anywhere in this session**, stop and ask — "save this
to a file before wrapping?" — rather than silently wrapping around it. One question, not a
ritual: skip silently when nothing matches. (A plan that only ever lived in chat is exactly what
this whole command exists to prevent.)

## Step 0 — Detect + route
Parse `$ARGUMENTS` (default `full`). Announce `WRAP — <tier> · <project or "no repo">`. Detect:
is cwd a git repo? Then run only the rows above that the tier lights up.

## Step 0.5 — Concurrent-wrap cooperation (all tiers, default behavior — not a special case)
Two sessions wrapping the same repo at once is common enough to plan for by default. If your
harness warned about another concurrent session on this repo at session start, don't just
isolate-or-ignore — check whether another wrap is actually in flight:
1. If your harness has a session-listing tool, use it: any other **running** session with this
   project's cwd?
2. If one looks mid-wrap (title, or recent tool calls invoking `wi-session-reviewer` or a memory
   consolidation skill), send it a one-line heads-up if you have a cross-session messaging tool,
   and **hold the shared-write steps** (A · Resume Map, C · git commit/push, H · Digest, G ·
   backlog flush) until it finishes or replies. Keep doing your own non-shared prep (Snapshot, D
   · review, E · handoff draft) while you wait — don't block the whole wrap on this.
3. When you do write: **re-read the live-state file immediately before editing — never trust an
   earlier Read.** A "file changed since read" error is expected, not a fault: re-read, diff, and
   merge only your own keyed Active-threads line (per A's concurrent-safe merge rule) rather than
   overwriting. Same discipline for git — check `git status` / `git log` fresh immediately before
   committing, and commit only files this session actually changed, never a broad sweep that
   could sweep in the other session's uncommitted work.
4. **If the re-read ALSO goes stale before the retry lands** (a genuinely active concurrent
   writer, not a one-off) — don't keep blind-retrying Edit in a loop. Fall back to a direct,
   anchor-verified write: read the file fresh, confirm your target anchor text occurs **exactly
   once**, then write the merged content directly (e.g. via a raw UTF-8-no-BOM file write), and
   re-verify the insert landed afterward. This bypasses the Edit tool's optimistic-concurrency
   check entirely, so the uniqueness check is what keeps it safe — never skip it.

No session-listing/messaging tools available (e.g. an unattended run, or a harness without them)
→ fall back to the re-read-before-edit discipline alone; it works without cooperation from the
other side too.

**5. Mailbox mode — the structural fix when cooperation isn't enough.** If another wrap is
confirmed in flight (step 2), or the anchor-verified fallback in step 4 is needed a second time in
one wrap, stop competing for the shared files entirely. Instead:
- Write ONE file: `wrap-queue/<your key>-<YYYY-MM-DD>.md` in the same directory as the live-state
  file (create `wrap-queue/` if absent; key = branch or topic-slug per component A). Content =
  your would-be contributions in wrap's own formats: your keyed Active-threads line, your B
  session-log entry, your E handoff judgment, and any Next/flagged lines. Per-session files
  physically cannot collide — no locks, no retries.
- **Skip the shared-write components** (A, C commit, H, G) this wrap; say so in one line. Your
  queue file carries everything a later merge needs.
- **Last wrap standing drains the queue:** any wrap that finds no other running session on this
  repo AND a non-empty `wrap-queue/` runs the H drain (below) even in `light`/`quick` — that
  session inherits the "universal wrap" role.

## Snapshot (all wind-down tiers; skip for `digest`)
3–5 bullets: what this session actually did — files changed, decisions, what's still open. Feeds
every component below.

**Side-quest sweep (mandatory):** list every file changed **outside this session's main topic** —
the detours (a config file edited during a feature session, a repo committed during an unrelated
debugging session). Each one gets either a one-line record in B/H, or an explicit "not worth
recording". Side-quests are what leak: the headline always gets captured, the detour is what
later contradicts the live-state file.

---

## A · Resume Map block — light +
Write this at the **very TOP** of the project's live-state file — `docs/HANDOFF.md` (repo root if
no `docs/`), or a project-specific file of your choosing if one already exists and you'd rather
keep using it. If you install the resume-inject hook (see this kit's `hooks/`), it injects ONLY
what's between the markers at the start of your next session, so keep it tight; keep exactly one
block (never stack two). **Trim rule: before writing, move settled ✅ DONE items below
`RESUME:END`; keep the block under 5,000 chars.** Measure before you write, not after: count the
current block's chars first, then compose the new content to fit the remaining budget in one
pass — don't draft full-length and shave characters across repeated edits.

**Concurrent-safe merge — because multiple sessions may run in one project at once.** The
**Active threads** list is the one part that's per-session: on wrap, **update only YOUR keyed
line, leave every other session's line untouched**, and prune any line dated >3 days ago. The
shared sections (Where to look / Next / How to use) are project-level — refresh them wholesale,
that's fine. **Your key** = the git branch (concurrent sessions are usually different
branches/worktrees), or a short topic-slug for a non-git project. Never overwrite the whole
Active-threads list with just your own thread — that's the single-writer bug this replaces.

```
<!-- RESUME:START -->
## ⏯ Resume — <project>

**Active threads** — one keyed line per live session (own only yours; prune >3 days):
- **[<key>] <date>** — <one concrete sentence: the exact thing in flight>.

**Where to look** (shared; read only if the task needs the depth):
- Architecture / how it fits together → `<file>` (fallback: repo `README`/`CLAUDE.md`)
- Reasoning / why → `<a decisions log, if you keep one>`
- Live state / next / flags → `<this file>`
- Code entry points → `<key paths, only if a code repo>`

**Next / flagged:** <top 1–3 open or flagged items, one line each>

**How to use this:** a map, not orders. Bare "go"/"continue" = resume the most recent thread; "go
<key>" = that specific one; a specific ask = do that with this context available.
<!-- RESUME:END -->
```

**Recommended-actions chips (quick +):** on the same top 1–3 items written to "Next / flagged"
above, invoke `wi-flag` Chip mode if your harness supports it (compose it, don't reimplement its
selection/cwd-guard/dedupe logic here). It re-filters for chippable items only (verified target
folder) and skips anything already `[chipped <today>]`. Zero chippable items in the top 3 → skip
silently, the text line is enough. Your harness doesn't have a chip/spawn-task tool → skip Chip
mode entirely, the text line in the block still does the job.

## B · Session-summary log — light +
Append one dated entry to a `## Session log (pending digest — newest first)` section in the same
live-state file (create the section once if absent). FAST, UNVERIFIED — component H verifies and
promotes it later. Keep it a changelog line, not an essay:

```
### <YYYY-MM-DD> [pending-digest]
- **Accomplished:** <2–4 bullets — what actually got done>
- **Changed:** <files/state touched — path + one line each, INCLUDING side-quest changes off the main topic>
- **To verify:** <claimed-but-unchecked items — or "nothing pending">
```

In `light`, A + B (+ the one-line C note) ARE the wrap. Stop there.

## C · Git state — light +
- **light:** one line — where the work lives (local only / branch `<x>` / uncommitted WIP in
  `<paths>`). No commit prompt. (The Resume Map's "Active thread" + this line are enough for the
  next session to pick up safely.)
- **quick / full:** run `git status`. If uncommitted: summarize, then **ask** before committing
  (never auto). On approval, branch first if on `master`/`main`. **Write multi-line commit
  messages to a temp file and `git commit -F <file>`, or use a single-quoted heredoc — never a
  Windows PowerShell `@'…'@` here-string for this (it mangles em-dashes/quotes/parens and fails
  the commit).** Dev branch complete + tests pass → hand to `finishing-a-development-branch` (a
  public skill — install it separately, see this kit's README); don't reinvent it.

## D · Session review — quick +
Invoke `wi-session-reviewer` on this session — friction, missing context, wrong tool/mode, token
waste, model-fit, reusable improvements. Nothing meaningful? One line, move on.

**Verifier check (one line, always answered):** did this session change money/P&L logic,
auth/permissions, or anything irreversible or user-facing? If yes — was a `verifier` pass run on
it? If it was high-stakes and no verifier ran, say so explicitly and offer to run one now (spec +
diff only, never the session conversation). Never record "verified" for work only the builder
checked.

## E · Handoff prose — quick +
Below the Resume Map block, refresh the fuller handoff: **Uncommitted WIP** (keep the line even
when "none") · **Next steps** · **Gotchas / watch-outs**. Summarize — never paste sensitive data
(secrets, financial figures, personal data) into any handoff, log, or review. **A Next-steps item
meant to survive to the next session must become a numbered Open Actions line in component A —
prose here alone doesn't get injected by a resume-inject hook** (only the RESUME:START/END block
does).

## F · Memory — full
Durable fact this session (a preference, project state, a reference worth remembering)? **Before
writing it, check whether it conflicts with something you already have recorded** — search your
own memory/notes store for the fact's subject if you keep one; if you don't, skip this check.
- Read what comes back. Does any existing note disagree with the new fact? Adjudicate — never by
  recency:
  - **supersede** — only after re-checking the *external* source of truth (the file/tool/live app
    the claim is about), never by which note was written last. Overwrite.
  - **coexist** — both true under different conditions (different versions, different contexts).
    Write the distinguishing condition into both notes.
  - **flag_conflict** — genuinely ambiguous. Do not silently pick a side. Save the new fact
    anyway, marked unresolved, and flag the conflict for a later look.
- No disagreement → save normally.

If you have a memory-consolidation skill installed (e.g. `consolidate-memory`, install
separately), invoke it when memory files look messy/duplicated. Nothing durable this session →
skip.

## G · Backlog flush — full
`wi-flag` owns your backlog file — invoke it to add/resolve lines rather than hand-formatting
them; list open flags, offer keep / resolve / promote (promote via
`wi-stack-pruner-and-fit-analyzer`, also in this kit). Move finished items in your live-state file
to a dated `Done`; refresh `Open`.

## H · Digest — the verify gate (full · and the whole of `digest`)
For each `[pending-digest]` entry in the live-state file: **verify its claims against git/files
first — do NOT trust the claim** (a stale-doc guard — a session log that just repeats its own
unverified claims is exactly what lets doc-lag creep in). Then route the verified content: a
meaningful, future-facing **decision** → append to a decisions log if you keep one (verified
only); a **state change** → fold into the live state / Resume block / Open items; pure activity →
a dated `Done` line. Mark the entry `[digested <date>]` (or delete once absorbed). **Never promote
an unverified claim into a decisions log.**

**Queue drain (part of H, and of any "last wrap standing" per Step 0.5 mailbox mode):** if
`wrap-queue/` exists next to the live-state file and has entries: for each file, merge its keyed
Active-threads line into the Resume block (component A's merge rule), append its session-log entry
to B's section, fold its Next/flagged lines into the block, then verify claims exactly like
pending-digest entries before any decisions-log promotion. Delete each queue file once absorbed —
an empty `wrap-queue/` is the done-state. Not-observed ≠ absent: "queue empty" means you listed
that directory, not that you skipped the check.

## I · Cross-surface — full (on request, any tier)
If you keep a log spanning multiple AI tools or machines (a spreadsheet, a Notion/Airtable
database, a shared doc), add one row: name/title, date, project, done, next actions, anything
awaiting you, status. No such log → skip in one line, don't invent one here.

**Portable paste block** — emit the Resume Map as a fenced, copy-pasteable block ONLY for a
**different surface** (a different chat tool, another machine). Skip if a resume-inject hook
already injects it on the same machine — a paste block there would just duplicate it. Available on
request in any tier ("give me the paste block").

## J · Cleanup — full
- **Dev servers / ports:** check for anything still listening on this project's ports; offer to
  kill leftovers (a surviving output file ≠ a live process).
- **Open loops:** note any background tasks or open PRs still running.
- **Docs freshness:** did this session materially move the repo's structure / architecture / entry
  points? If yes, update the *stable* guide to match (a top-level README/CLAUDE.md map section,
  nothing else — component A already tracks the volatile "where to look"). If structure didn't
  move, skip in one line. A stale map is worse than none.

---

## Chat summary (every tier)
Close with a tight summary: what was done, **where the work lives** (live / branch / local), the
top 1–3 next actions, and anything awaiting you (a login, approval, decision). No fluff.

## Anti-patterns
- Don't turn this into a slow ritual — skipping a component is a one-liner, not a paragraph.
- Don't commit / push / deploy / send without explicit approval.
- Don't regenerate the portable paste block when a resume-inject hook already carries the Resume
  Map on the same machine.
- Don't reimplement `wi-session-reviewer`, `wi-flag`, `wi-stack-pruner-and-fit-analyzer`,
  `consolidate-memory`, or `finishing-a-development-branch` — invoke them.
- Don't paste sensitive data (secrets, financial figures, personal data) into any handoff, log, or
  review.

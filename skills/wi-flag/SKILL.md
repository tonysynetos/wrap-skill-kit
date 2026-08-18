---
name: wi-flag
description: Capture an ad-hoc "deal with this later" item into a persistent backlog file, and list, chip, or resolve open flags. Use immediately whenever you say to flag, park, note for later, "remember this", "add to backlog", "don't forget", "come back to this", or "/flag" — use this skill, don't write a memory file or improvise. Also for "show my flags", "what's flagged", "review backlog" (plain-text list). Separately, for "what are my next actions", "what should I work on", "chip my flags" — turns actionable open flags into one-click spawn_task chips instead of text (Chip mode, only if your harness has that tool). For an actionable out-of-scope code task in front of you right now, use your harness's spawn-task tool directly instead.
---

# WI Flag — capture, list, chip, resolve

One skill, four modes. A lightweight way to flag something for later review without derailing
current work, to review the queue later, and (if your harness supports it) to turn ready items
into one-click sessions. Everything persists to one file so flags don't scatter.

**Backlog location:** pick one file and stick with it — a `## Backlog` section at the end of
whatever live-state file you already use (e.g. `docs/HANDOFF.md`), or a standalone `BACKLOG.md`
if you don't have a live-state file yet. Whichever you choose, never write flags anywhere else —
the Backlog section is this skill's only lane. State your chosen location once in this file (edit
the line above) so it doesn't need re-deciding every time.

## Flag mode — "flag this for later", "remember to …", "park this"
Append ONE line under the Backlog section's `<!-- newest first -->` marker:
`- [open] YYYY-MM-DD · <source> · <item>`
(`<source>` = the project/context you're in.) Capture and move on — do not derail the current task.

## Re-verify — before presenting or chipping (List and Chip mode, both)
An open backlog line is a claim frozen at flag time, not current fact — flags go stale between
being written and being read back.

For each open item, before it appears in a List-mode listing or is considered for a Chip:
1. One cheap live check, scoped to what the line itself names — nothing invented:
   - Names a file/path → does it still exist, and does the content still match the claim?
   - Names a decision/thread/item also tracked in a decisions log or this same file's own
     Active-threads/Resume section → does that record show it closed or superseded?
   - Names a repo or commit → one `git log -1 --oneline -- <path>` touch, not a full audit.
   - Names nothing checkable (a pure judgment call, an external fact) → leave unlabeled. No check
     found is not evidence of freshness — "not-observed ≠ absent" applies here too.
2. Contradicting evidence → annotate inline in what's shown, `[stale? — <one-line evidence>]`.
   Never silently drop the item and never rewrite the backlog line itself — the check is cheap
   enough to redo on the next ask, so the annotation is transient, not a stored verdict.
3. Cap: one check per item, first piece of contradicting evidence wins. This is a spot-check
   against the nearest live state, not a second audit.

## List mode — "show my flags", "what's flagged", "review backlog", "update next actions"
Read the backlog and show **open** items, most recent first, as plain text, each carrying its
re-verify annotation (if any) from above. Offer to triage each: keep / resolve / promote. When
promoting (turn a flag into a real action/skill/prompt), hand it to
`wi-stack-pruner-and-fit-analyzer` (also in this kit) — don't decide format here. **Never spawns
chips** — that's Chip mode, a different trigger (below). If the phrasing could be either ("what's
next"), ask which before invoking.

## Chip mode — "what are my next actions", "what should I work on", "chip my flags"
Same backlog, different output: actionable open items become one-click spawn-task chips instead of
a list. **Requires your harness's own spawn-task tool** (e.g. Claude Code's `spawn_task`) — if
your setup doesn't have one, this mode doesn't apply; fall back to List mode.

**Trigger discipline (don't confuse with List mode):** you're asking what to work on next, not
asking to see or edit the backlog. "what are my next actions" / "what should I work on" / "chip my
flags" → Chip mode. "show my flags" / "what's flagged" / "review backlog" / "update next actions"
→ List mode, plain text, no chips.

**Selection:**
1. Read the `## Backlog` section, filter to `[open]` lines.
2. Resolve each line's `<source>` against a small folder-lookup table you maintain yourself —
   keep one for the repos/projects you commonly flag against (`<source> contains this text> →
   this absolute path`). No match, or the resolved folder doesn't exist / isn't a live git repo
   right now → **not chippable** — list as plain text instead of guessing a `cwd`. A line
   carrying a `[stale?]` re-verify annotation (above) is treated the same way — **not
   chippable** — surface it as plain text with the evidence instead of spawning a session to
   work on something that may already be done.
3. **Group chippable items by resolved cwd — one chip per cwd, not per item.** A cwd is one
   session; spawning a separate chip per flag against the same repo is exactly the session
   proliferation this mode exists to avoid. When a cwd has 2+ chippable items, merge them into a
   single chip covering multiple tasks (see Chip content below for the multi-item shape). A cwd
   with exactly one chippable item still gets an ordinary single-item chip. **Never merge across
   cwds** — different repos always stay separate chips regardless of how related the items read,
   since one session can only hold one cwd. **Split out, don't fold in, a money/auth/irreversible
   item** (owner statements, permissions/RLS, prod deletions, anything high-stakes) that shares a
   cwd with unrelated low-stakes items — give it its own chip so it stays independently
   reviewable, and merge the remaining same-cwd items separately.
4. Rank cwd groups by their most-promoted/most-recent item first. Cap 3 chips (= 3 cwd groups) per
   ask. Within one merged chip, cap at 5 bundled items (promoted first, then most recent); if a
   cwd has more chippable items than that, bundle the top 5 and name the leftover count in the
   chip's `tldr` (e.g. "+3 more flagged in this repo, not included").

**cwd guard (non-negotiable):** never spawn into a resolved folder without confirming it exists
and is the live copy you actually meant — if you keep more than one copy of a project around
(a backup, an old clone), spawning into the wrong one is a real and painful mistake. Ambiguous or
unverified source → not chippable, list as text.

**Chip content — single-item chip:**
- `title` — imperative, under 60 chars.
- `tldr` — 1-2 sentences, ending `(suggested: <model>, <effort>)` if you tag tasks by tier.
- `prompt` — first line states the same suggested model/effort + "confirm or override before
  starting" (a spawn-task tool typically has no model/effort parameter, so this is the
  workaround: the spawned session pauses and asks rather than silently picking one); then the
  backlog line verbatim; then the source record/report path if the line names one.
- `cwd` — the verified folder from your lookup table.

**Chip content — merged chip (2+ items, same cwd):**
- `title` — imperative, names the project and count, e.g. "Clear 3 flagged items in <project>" —
  not the text of any single bundled item.
- `tldr` — one short clause per bundled item (what, not the full backlog text) + the shared
  `(suggested: <model>, <effort>)` if used. When bundled items suggest different tiers, use the
  **highest** tier among them — never round a money/auth/irreversible item down to match a
  cheaper one. Append the overflow note here if items were left out (cap 5, see Selection step 4).
- `prompt` — first line states the suggested model/effort + "confirm or override before starting";
  then each bundled backlog line verbatim, in its own numbered paragraph, plus that item's source
  record/report path if it names one. Do not summarize or merge the items' text into one
  paragraph — the spawned session needs each task's own evidence and can sequence them itself.
- `cwd` — the verified folder from your lookup table, same for every bundled item by construction.

**Dedupe — same-day only, never permanent:** after spawning a chip for a line, append
` [chipped YYYY-MM-DD]` to that line. **An explicit ask always re-chips, ignoring the marker** —
chips typically don't survive an app restart, so treating "already chipped" as done would
silently go quiet again, recreating the exact write-only-backlog problem this mode exists to fix.
The marker exists only so `/wrap`'s automatic pass (composed from this mode, not reimplemented)
skips re-chipping something an explicit ask already chipped today.

**Report:** state what got chipped (with cwd) and what stayed backlog-only (with why — no
resolvable folder).

## Resolve mode — "resolve <item>", "done <item>"
Mark the matching line `[done]`. Don't delete it — keep the record.

## Boundaries
- For lightweight notes only. For an actionable out-of-scope **code** task already identified in
  the current session, use your harness's spawn-task tool directly instead (it spins up a proper
  session/worktree right now, rather than going through the backlog first).
- Don't auto-promote flags into new files or skills — that's triage, done deliberately via
  `wi-stack-pruner-and-fit-analyzer`.
- Keep the backlog lean: one line per flag; resolve, don't delete.
- Chip mode only ever spawns chips for items with a verified, existing target folder — an
  unresolvable `<source>` is a List-mode item, never a guessed `cwd`.

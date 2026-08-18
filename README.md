# Wrap — session wind-down kit for Claude Code

A `/wrap` command for Claude Code that closes out a working session so **nothing important
lives only in chat, and the next session opens clean**. It nests four tiers:

- `light` (~1 min) — write a "resume map" block + a one-line session log + note where the work
  lives. Enough that a brand-new session, or you tomorrow, can pick it back up cold.
- `quick` (~4 min) — + a self-review of the session (friction, wrong tool use, token waste) + a
  git commit (with your approval) + fuller handoff prose.
- `full` (~10 min) — + memory-conflict check, backlog flush, a verified "digest" pass over
  anything still marked pending, and light cleanup.
- `digest` — a standalone maintenance pass: just the verify-and-promote step, no wind-down.

It never commits, pushes, deploys, or sends anything without asking first.

## What's in this folder

```
commands/
  wrap.md                              <- the /wrap command
skills/
  wi-session-reviewer/SKILL.md         <- self-review pass (component D)
  wi-flag/SKILL.md                     <- backlog capture/list/chip/resolve (component G)
  wi-stack-pruner-and-fit-analyzer/    <- "should I add this tool?" gatekeeper (used when
    SKILL.md                              promoting a backlog item — see note in that file)
agents/
  verifier.md                          <- fresh-context "does this meet spec" checker
hooks/
  wrap-nudge.ps1                       <- Stop hook: nudges you to /wrap past ~150 turns
  wrap-resume-inject.ps1               <- SessionStart hook: injects the resume map at the
                                           start of your NEXT session
  wrap-tier-advisor.ps1                <- UserPromptSubmit hook: recommends light/quick/full
                                           when you type /wrap
  wrap-tier-advisor.test.ps1           <- test suite for the tier-advisor hook (11 cases)
```

## Install (5 minutes)

1. Copy `commands/wrap.md` into `~/.claude/commands/wrap.md`.
2. Copy each folder under `skills/` into the matching `~/.claude/skills/<name>/` folder.
3. Copy `agents/verifier.md` into `~/.claude/agents/verifier.md`.
4. **Windows only, optional but recommended:** copy the three `.ps1` files in `hooks/` into
   `~/.claude/hooks/`, then add this to your `~/.claude/settings.json` (merge with whatever's
   already there — don't overwrite existing hooks):

   ```json
   {
     "hooks": {
       "SessionStart": [
         { "hooks": [{ "type": "command", "command": "powershell -NoProfile -File \"%USERPROFILE%\\.claude\\hooks\\wrap-resume-inject.ps1\"" }] }
       ],
       "Stop": [
         { "hooks": [{ "type": "command", "command": "powershell -NoProfile -File \"%USERPROFILE%\\.claude\\hooks\\wrap-nudge.ps1\"" }] }
       ],
       "UserPromptSubmit": [
         { "hooks": [{ "type": "command", "command": "powershell -NoProfile -File \"%USERPROFILE%\\.claude\\hooks\\wrap-tier-advisor.ps1\"" }] }
       ]
     }
   }
   ```

   Not on Windows, or don't want hooks? Skip this step entirely. `/wrap` still works without
   them — you just won't get the automatic "here's last session's resume map" injection at the
   start of a new session (component A still writes the file; you'd just open it yourself), the
   turn-count nudge, or the tier recommendation. Nothing breaks.
5. Restart Claude Code (or start a new session) so it picks up the new command/skills.

Try the hook test suite once installed: `powershell -NoProfile -File ~/.claude/hooks/wrap-tier-advisor.test.ps1` should print `ALL PASS`.

## Two pieces this kit deliberately does NOT bundle

`/wrap` also composes two skills that are already public, generic, and better installed at the
source than duplicated here:

- **`consolidate-memory`** — a memory-file cleanup pass (used in component F). If your Claude
  Code setup has plugin marketplaces enabled, install it from there.
- **`finishing-a-development-branch`** — presents merge/PR/keep/discard options once a dev branch
  is done (used in component C). Same story — install separately if you want it; `/wrap` works
  fine without it, it'll just skip that hand-off and let you decide manually.

Skipping either is fine — `/wrap` just falls back to doing that step inline or noting it was
skipped, one line, no fuss.

## How to use it

- `/wrap` (defaults to `full`), or `/wrap light` / `/wrap quick` / `/wrap digest`.
- Flag something for later: "flag this for later", "remember to fix X", "/flag".
- Review your backlog: "show my flags", "what's flagged".
- Turn ready backlog items into one-click sessions (only if your Claude Code setup has a
  spawn-task tool): "what should I work on", "chip my flags".
- Decide whether a new tool/skill is worth adding: "/fit", "should I add X".

## What changed from the original internal version

This is a genuine, faithful generalization — not a stub. A few things were necessarily cut or
rebuilt because they had no portable equivalent:

- **A dead reference removed.** The original `/wrap` also invoked a `sync-wiki-from-session`
  skill for syncing durable domain knowledge into a personal wiki. That skill turned out to have
  no live implementation anywhere — a dangling reference, same as `/goal` was in the companion
  charter kit. It's replaced here with a one-line generic instruction (component E) rather than a
  fabricated skill.
- **One skill rebuilt from a stale snapshot.** `wi-stack-pruner-and-fit-analyzer` (used for
  "should I promote this backlog item into a real tool?") had no current live file to copy from —
  only a several-weeks-old archived copy, which was missing a newer "scan your whole tool estate
  for stale stuff" mode the live version had grown. The stable core (the add/reject gate) is
  included and works; the estate-scan extension is not, and is called out in that skill's own
  file so it isn't mistaken for a silent omission.
- **All hardcoded personal paths, project names, and links removed.** The original special-cased
  one specific repo's live-state file path, listed several personal project names for routing,
  linked to a private Notion page (component I/J), and used a private local knowledge-base tool
  with its own Python environment for the memory-conflict check (component F). All of these are
  now generic: a configurable "special folder" variable (default off) in the resume-inject hook,
  a generic backlog-file convention in `wi-flag`, a plain "check your own memory store if you
  have one" instruction in F, and a generic "if you keep a cross-tool log" instruction in I.
- **Chip mode is explicitly optional throughout.** It depends on a spawn-task tool that's specific
  to certain Claude Code environments. Every place that touches it says so and degrades to plain
  text cleanly if it's missing.

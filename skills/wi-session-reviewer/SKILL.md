---
name: wi-session-reviewer
description: Reviews a past AI session, transcript, summary, or bad output and extracts repeated friction, missing context, wrong tool/mode use, token waste, and reusable improvements. Use whenever you want to look back at or improve how a session went — "review this session", "what could I have done better", "review my last session", "/review-session" — or after finishing a Claude Code / Claude Chat / ChatGPT / Codex session. Prefer this over an ad-hoc review.
---

# Session Reviewer

Analysis-only skill (no tools needed). Reviews a pasted session, transcript, summary, or bad
output and diagnoses how your AI usage can improve. This is NOT generic productivity advice —
diagnose AI *usage* patterns.

## When to use
When reviewing any Claude Code / Claude Chat / ChatGPT / Codex session for usage improvements.

## How to review
Scan the session for:
- repeated instructions (candidate for a reusable prompt or a project instruction file rule)
- context the AI had to guess because it was missing
- wrong AI surface or wrong mode
- wrong, unnecessary, or token-wasting skill/MCP/CLI/tool use
- missing verification; acting before inspecting
- weak or unusable final output format; overbroad prompts
- any explicit "sharpen"/task-compiler stamp in the session, if you use one: record its outcome —
  verify-checks hit? done-artifact produced? tier respected? closed / abandoned / overran tier.
  If a stamped task never gets its outcome recorded anywhere, the feedback loop doesn't exist —
  say so.

## Model-fit lens
Also judge each significant action by the *cheapest model tier that would have done it well* — a
cost/speed lens, not a quality complaint. Tag only where the tier is genuinely clear; mark
ambiguous ones "fine as-is" rather than overfitting (most turns won't need a tag). Rough tiers:
mechanical/fully-specified work → your cheapest tier; standard implementation/analysis → your
mid tier; architecture, subtle debugging, adversarial review, novel design → your strongest tier.
Never route money/security/irreversible work to a cheap tier regardless of how routine it looked.

Then give a one-line **rollup**: rough share of work that ran *hotter than needed* (e.g. "a strong
model where a cheap one would do") and the 1–2 highest-leverage downgrades.

## Skill-health lens (conditional — only when it applies)
If you keep a log of which of your own skills have needed repeated correction, check whether this
session invoked one of them. If so, note one line: did it perform well, or did it need correction
/ another edit this session? If you don't keep such a log, or none applies, omit this section
entirely — don't manufacture it. This is per-session evidence only; this skill stays stateless —
persistence and cross-session rollup belong in whatever log you maintain, not here.

## Hookify lens
For each repeated correction or friction point found, ask: **is it regex-detectable in a tool call
or file edit?** If yes, the fix is a deterministic hook, NOT more prose in a project-instructions
file — prose rules cost tokens every session and still get forgotten; hooks fire exactly when
violated. When recommending "Should become: hook", name the event (PreToolUse / PostToolUse /
Stop), the trigger regex, and the action (deny / warn / log) — that's a buildable spec, not a
wish. Conversely: judgment-dependent rules (business logic, tone) stay prose — never hookify what
needs interpretation.

## Rules
- **Cite evidence.** Quote the specific prompt or step. No vague claims.
- **Don't manufacture findings.** If the session was efficient, say so plainly. "No action" is a
  valid, common result.
- **Keep it short and practical.** Concise beats exhaustive.
- **Don't recommend new tools casually.** Prefer improving the existing workflow first. If you
  keep an inventory of what's currently unused/dead in your own stack, check it before suggesting
  something that's already been tried and shelved.

## Output format
## Diagnosis
## What this reveals
## Model-fit
Per-action tier tags (only where clear) + a one-line "ran hotter than needed" rollup.
## Skill-health
Only if you track one and a tracked skill was used this session — one line: worked fine / needed correction.
## Recommended improvement
## Should become
One or more of: prompt / checklist / skill / mode rule / MCP / CLI / hook / agent / project instruction / documentation / **no action**
## Priority
High / Medium / Low
## Next action
One concrete action.

## Close the loop
After the review, write the result into whatever file you use to track next actions or
improvement ideas. Prefer updating an existing file over creating one; max 3 updates; don't
promote anything to a full skill prematurely.

---
name: wi-stack-pruner-and-fit-analyzer
description: Gatekeeper that decides whether a proposed prompt / skill / MCP / CLI / plugin / hook / agent should be added, merged, trialed, or rejected — to prevent tool bloat. Use whenever you propose adding, creating, or building one ("should I add/build X", "is this skill/MCP worth it", "evaluate this skill", pasting a skill/tool spec, or "/fit") — before building it. Default to skeptic; use even when you seem set on building, since that's when the check matters most.
---

# Stack Pruner & Fit Analyzer

The gatekeeper for your own tool/skill stack. Decides whether a proposed prompt / skill / MCP /
CLI / plugin / hook / agent should be added, merged, trialed, or rejected. Purpose: prevent tool
and skill bloat.

Merged on purpose — covers skill-fit, MCP-fit, CLI-fit, plugin-pruning, overlap-detection, and
light hook-fit in one place. Don't split into separate skills unless this becomes too broad.

## Default stance
**The bar to ADD is high.** Default to "reject" or "capture as observation" when evidence is
weak. Adding is the expensive choice (maintenance, overlap, attention); not-adding is usually
right. Be the skeptic, not the enthusiast.

## External repos/tools: always run BOTH evaluation modes
A third-party repo, skill, or tool is evaluated twice, every time:
1. **Adopt-whole** — should you install/depend on it as-is? (High bar, as below.)
2. **Extract-ideas** — regardless of the adopt verdict, read its mechanisms and name the
   worthwhile steals: patterns, checklists, enforcement tricks, file structures worth rebuilding
   natively. Rejecting a dependency ≠ rejecting its ideas.

A "reject" verdict is incomplete without the extract pass — either list the steals (each with
where it would land in your stack) or state explicitly "nothing worth extracting" and why. Steals
follow the promotion rule below: capture as observation/backlog first, build on recurrence.

## Use your own live inventory (don't rely on memory)
If you keep an inventory of your current stack (installed skills/MCPs/CLIs/plugins), base the
overlap analysis on that file, not on recollection. If you don't keep one yet, a quick scan of
what's actually installed serves the same purpose.

## Evaluation criteria
- **Has the need actually appeared 3+ times?** If not → usually "capture as observation," not
  build.
- Stable, repeatable workflow? Clear inputs and outputs?
- Saves context / improves output / reduces risk / removes manual copy-paste?
- **Overlaps an existing tool or skill?** If yes → merge, don't add.
- Setup complexity, maintenance burden, real value for the effort?
- Prospective-vs-discrete trigger: will it actually get invoked, or is it passive-rule material
  (a project-instructions file) instead?
- **Is this a closed loop (bounded goal, steps, gate, stop) or open (exploratory, wide latitude)?**
  Default closed — open loops are token-expensive and become a "slop machine" without tight
  standards; viable only on unmetered budgets. An open-loop proposal needs an explicit reason it
  can't be bounded, not just ambition.

## Output format
## Recommendation
One of: create skill / create prompt / create checklist / create mode rule / create hook / research MCP-CLI / trial for one week / merge with existing / reject / no action
## Best format
## Why
## Overlap analysis
## Merge candidate
## Worthwhile steals
(external repos/tools only — the extract-ideas pass; "nothing worth extracting" is a valid answer, silence is not)
## Risk
## Next action

## If the recommendation is to build something
Also: sketch a short draft of it, say where to save it, and state the promotion criteria — what
evidence would graduate it from draft to live (usually: the need recurring 3+ times).

## Close the loop
After deciding, apply the result: update the relevant inventory or backlog file, or create the
draft you specced. Prefer updating an existing file over creating one; max 3 updates.

---
**Note on this copy:** genericized from a recovered snapshot of a personal version of this skill
that was, at the time, already a few weeks stale relative to its live original (which had grown a
periodic "estate GC" mode — a scan of an entire tool estate for stale/orphaned items — not
included here since no live source for it was available). What's above is the stable core: the
add/reject gate. If you want the estate-GC sweep too, it's a reasonable thing to build separately
once you have a stack worth sweeping.

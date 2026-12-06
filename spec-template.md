# Spec: <name>

_Copy this file into `specs/inbox/` or `specs/active/`. Keep it short._

Status: draft
Issue: <owner/repo#N> (its card on the board)
Loadout: <web | ios | content | none>

## Goal
One or two sentences.

## Read
The exact files the builder needs. Nothing else gets opened.
- 

## Steps
In order. Tick them off; revise if the plan turns out wrong. A Step can carry its own CHECK/EXPECT lines, and the tick gate runs them before it lets the box be ticked. A Step may also carry a SKILLS line (skill files to load) and a VERIFY line (the on-screen check). The gate refuses the tick until a `VERIFIED:` line that starts with CLEAN sits under the box.
- [ ] 
  SKILLS: <path/to/SKILL.md, ...> (optional)
  VERIFY: <verifier skill, what to look at> (optional)

## Done when
Pass/fail checks. Where a command can decide a box, write `CHECK: <command>` and `EXPECT: <output that counts as pass>` under it. A gate points at a section or line, not a whole file.
- [ ] 
  CHECK: 
  EXPECT: 

## Out of scope
Ideas that came up but don't belong here (send them to `inbox.md`).
- 

## Close-out
When every "Done when" box passes: move this file to `specs/done/`, close its issue (the card moves to Done), add a line to `decisions.md`, rewrite `STATUS.md`. The ship shipper writes the `CHANGELOG.md` entry in the PR branch; the land shipper tags `sprint-N` and makes the GitHub Release.

# receipt-reader — map

Standalone on-device receipt reader (Swift package, Apple Vision): receipt photo in, vendor/date/total plus tax with a confidence per field out, as one fixed JSON shape.
This file is a map, not a brain. Keep it under ~100 lines.

## Start of every session
1. Read this file and `STATUS.md`. Nothing else yet.
2. Open only the active spec in `specs/active/`.
3. At the end, run `/handoff`.

## What's where
| Path | What it holds |
|---|---|
| `STATUS.md` | Now / next / open questions. One screen, rewritten each session |
| `decisions.md` | One line per decision: date, decision, why |
| `journal.md` | The reasoning behind decisions, newest first. `/handoff` writes it |
| `specs/inbox/` → `active/` → `done/` | A file's folder is its status |
| `.agents/skills/` | Gear issued by the Battle Station Quartermaster |

## Build sessions
- The main session (Opus) plans, writes briefs, reads reports and talks to Bryan. It edits only records and plans (STATUS, decisions, journal, specs, `docs/prd.md`, `docs/design.md`). Never project code, tests, merges, restarts or browser checks, not even one line.
- Cheap agents do the rest: `planner` (Fable) writes plans, `builder` and `critic` (Sonnet) build and grade, `integrator` and `shipper` (Haiku) merge, test once, restart and ship. Table: Battle Station's reference/model-table.md.
- Work comes in rounds: items collect while Bryan talks; when he calls the round, `/orchestrate` runs it (round mode).
- One round per chat, then `/handoff`. Past ~400K context, say so and hand off.
- Sub-agents leave no background timers or monitors; each finishes in one go and reports once.
- When a chat's work is finished and nothing is left open, say "This chat is safe to archive now." (after `/handoff`, or right away if there was nothing to hand off).

## Rules
- Plans live in files, not chats.
- Git: no work on `main`. Every change goes on its own branch in its own worktree (`git worktree add ../<repo>-<topic> -b <type>/<topic>`), merges by PR ("Closes #N" moves its card), then the land-mode shipper deletes the worktree and branch and the main folder runs `git pull`. The floor hook refuses commits on `main`/`master`.
- No secrets or customer details in records.
- Score floor: any change under `Sources/ReceiptReader/Rules/` or `Sources/ReceiptReader/TextLayer/` runs `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 --items-floor 99` before landing; the shipper refuses to land on FAIL.

The project's check. Verify-on-stop makes the agent run it before saying done after code changes.
Serious projects (own PR and CI rules) add a line `Index: own` so their journal index lives in the project.

Check: swift test

## graphify
- A code graph of this repo is in `graphify-out/` (gitignored, local only).
- Query it before you read files: `graphify query "<question>"`, `graphify path "<A>" "<B>"`, `graphify explain "<node>"`.
- From a worktree, add `--graph ~/Projects/receipt-reader/graphify-out/graph.json` (the main folder's graph).
- Git hooks (post-commit, post-merge) keep it fresh. Do not rebuild it by hand.

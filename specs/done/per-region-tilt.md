# Spec: per-region-tilt

Drafted 2026-12-06 from a war room. Status: approved 2026-12-06 (Bryan: "Yes, approve").
Issue: bryanalarconn/receipt-reader#11
Loadout: ios

## Goal
Add one field of margin on the private set (108 to 109/120) by pairing amounts with labels under a per-region tilt instead of one page-wide slope, so wr-014's total passes and wr-027's total still does.

## Read
- `CLAUDE.md`, `STATUS.md`, `decisions.md`
- `specs/done/v1-hardening.md` (step 3 and the Run log line for step 3: the reverted page-median slope and why)
- `Sources/ReceiptReader/Rules/Rows.swift`
- `Tests/ReceiptReaderTests/Rules/` (the existing row-pairing tests, for the test style)

## Settled (war room, 2026-12-06)
- Done means 109/120 with no regression: every field that passes today still passes (compare miss lists before and after). A fix that only holds 108 is reverted.
- Step 1 is look-only. If wr-027's tilt turns out steady down the page, the run stops and reports to Bryan; it does not try another fix.
- Privacy rules hold: no WildReceipt images or labels in the repo; test text is made up and swept against `~/ReceiptPhotos/expected.json` (vendor names and name parts, amounts, dates) before commit; dump and sweep scripts and their output stay in scratch, outside the repo; plans and run logs name receipts by file id only (`wr-014`). Any new test that calls Vision or CoreText goes under the `VisionTests` serialized parent.
- Spec CHECK lines are literal commands.

## Steps
- [x] 1. Look-only. A scratch script (outside the repo) dumps, for wr-014 and wr-027, each Vision row's text-free geometry: row index, label-side y, amount-side y, and the slope fitted in the top, middle and bottom thirds of the page. Write it to scratch; change nothing in the repo. Report to the lead: do the three slopes on wr-027 differ by more than the one on wr-014 would allow? If wr-027's tilt is steady (no clear change down the page), STOP: log the finding in the Run log and report to Bryan. Do not go on to step 2.
- [ ] 2. (WAIVED: step 1 STOP rule fired; spec forbids step 2 after STOP. Bryan: "Yes, close it".) In `Rows.group`, replace pairing under one slope with a local slope: for each amount-only row, fit the slope from the nearest rows (about ±3) and pair the amount with the label row closest after that correction. If the local window is unstable on few rows, fall back to per-third page bands. Add a made-up plain-text test with a tilt that changes down the page (one region tilted, one flat) where a single page slope would mispair. Then run the private set, compare the miss list with today's, and keep the change only if the score is 109 or more and no field that passed before now fails; otherwise revert and note it in the Run log.
  SKILLS: .agents/skills/write-swift/SKILL.md

## Done when
- [ ] Tests pass.
  CHECK: swift test 2>&1 | tail -1
  EXPECT: a line containing `passed` and no `failed`
- [ ] The synthetic set still scores 100%.
  CHECK: swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2
  EXPECT: `score: 20/20 (100%)` then `PASS`
- [ ] The private set reaches the new margin.
  CHECK: swift run receipt-score --dir ~/ReceiptPhotos --floor 109 | tail -2
  EXPECT: `score: N/120` with N at or above 109, then `PASS`
- [ ] The current floor still passes.
  CHECK: swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -1
  EXPECT: `PASS`
- [ ] No field that passed before the change now fails: miss list after is a subset of the miss list before (by file id and field), noted in the Run log.
- [ ] The new tilt test exists and is plain-text (no Vision/CoreText), or sits under `VisionTests` if it is not.
- [ ] Privacy sweep of this spec's diff against `~/ReceiptPhotos/expected.json` (names, name parts, amounts, dates) finds 0 hits.
- [ ] No new image files outside the synthetic fixtures.
  CHECK: git ls-files | grep -iE '\.(jpe?g|heic|png)$' | grep -v '^Tests/Fixtures/synthetic/' | grep -v '^\.agents/' | wc -l
  EXPECT: `0`

## Out of scope
- wr-002 (no general fix) and the other 11 misses.
- GitHub CI.
- Raising the floor in `CLAUDE.md` to 109: a records change after this lands.
- Keeping a fix that only holds 108.
Point new ideas at `inbox.md`.

## Close-out
When every "Done when" box passes: move this file to `specs/done/`, close its issue (the card moves to Done), add a line to `decisions.md`, rewrite `STATUS.md`.

## Run log
- 2026-12-06 | Step 1 PASS (1 round). STOP: wr-027 tilt is steady. quadSlope per third (top/mid/bottom): wr-014 0.0029 / 0.0000 / 0.0202 (spread 0.0202, noise 0.0202); wr-027 0.0000 / 0.0000 / 0.0000 (spread 0.0000, noise 0.0039). pairSlope cross-check agrees (wr-027 spread ~0.014 < wr-014 ~0.029). Both-sided rows per third: wr-014 0/5/2, wr-027 6/15/4. Step 2 not started; no code changed. Dump in scratch only.
- 2026-12-06 | Closed after step 1 STOP. Step 2 waived via gate.py. Done-when boxes not applicable (no code change). Bryan: "Yes, close it".

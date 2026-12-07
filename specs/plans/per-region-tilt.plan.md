# Plan: per-region-tilt

Spec: `specs/active/per-region-tilt.md` (approved 2026-12-06). Issue: bryanalarconn/receipt-reader#11
Loadout: ios
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-per-region-tilt` (all repo paths below are relative to it)
Scratch: `/private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/` (called SCRATCH below; outside the repo)
Graph (from a worktree): `graphify query "<question>" --graph /Users/bryanalarcon/Projects/receipt-reader/graphify-out/graph.json`

No question for Bryan blocks this plan. One risk to know before step 2 starts is written at the top of the Step 2 section.

## Goal
Reach 109/120 on the private set with no field lost, by correcting amount-to-label pairing with a slope taken near each amount instead of one page-wide slope. wr-014 total must pass; wr-027 total must keep passing. Step 1 only looks; step 2 changes code and is kept or reverted on a measured rule.

## Read
- `specs/active/per-region-tilt.md`: Settled (line 16-20), Steps (line 23-25), Done when (line 27-45).
- `specs/done/v1-hardening.md`: step 3 (line 29) and its Run log line (line 82). The page-median slope in `Rows.group` fixed wr-014 total, broke wr-027 total, 108 -> 108, reverted.
- `Sources/ReceiptReader/Rules/Rows.swift` (whole file, 50 lines). Today it holds no slope at all: `group` (line 4-16) makes rows by vertical center, `pairOrphans` (line 18-49) moves amount-only rows onto label-only rows; `cost` (line 26-30) is the one place the vertical gap is measured.
- `Sources/ReceiptReader/TextLayer/TextRecognizer.swift` line 7-23: the Vision settings and the box flip to a top-left origin (y grows down the page).
- `Sources/ReceiptTools/Scorer.swift` line 17 and line 47: the scorer prints every miss by default as `MISS <file> <field>: expected ... got ...`. There is no verbose flag and none is needed.
- `Tests/ReceiptReaderTests/Rules/RowsTests.swift`: the test style for step 2 (the `line(_:x:y:)` helper places a line at an exact y, which a tilt test needs). `Tests/ReceiptReaderTests/Rules/PlainText.swift` spaces rows evenly and cannot express tilt; do not use it for the new test.

## Steps

### Step 1. Look-only dump of wr-014 and wr-027 (no repo change)
Gate: spec Steps, step 1 (line 23).

Files to touch:
- New, in SCRATCH only: `/private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/dump-tilt.swift` and its output `/private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/tilt-dump.txt`.
- In the repo: nothing. No source, test, spec or record file. The lead writes the Run log line, not the builder.

Approach:
1. Getting Vision rows. `TextRecognizer` and `Rows` are internal to the package, so a script outside the repo cannot import them. Write one standalone Swift file that calls Vision itself and copies two small pieces of logic by hand:
   - the request settings and the box flip from `TextRecognizer.swift` line 8-19 (`.accurate`, language correction on, `en-US`, `y = 1 - maxY`);
   - the first-pass row grouping from `Rows.swift` line 5-15 (sort by vertical center, same row when centers differ by less than half the smaller height, then sort each row by x). Stop there; do not copy `pairOrphans`. Row index in the dump is then the same index `Rows.group` sees before pairing.
   Load each image with ImageIO the way the package does (see the `ImageLoader.load` call at `Scorer.swift` line 35 and mirror its orientation handling, so the geometry matches what the scorer sees).
2. Input: the script takes the photo folder as its argument and finds the two files by id (`wr-014.*`, `wr-027.*`, any image extension). Run it from SCRATCH, never from the worktree, so no build output lands in the repo:
   `cd /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt && swift dump-tilt.swift ~/ReceiptPhotos > tilt-dump.txt`
   If script mode fails to link Vision, compile in SCRATCH instead (`swiftc -O dump-tilt.swift -o dump-tilt`) and run the binary.
3. Text-free by construction: the script never calls `topCandidates` and never reads a string. Sides are decided by position only: label side = a line whose center x is below 0.5, amount side = center x at or above 0.5.
4. Per receipt, print a header (file id, line count, row count, median line height) and one line per row:
   `row | third | lines | labelY | amountY | dx | pairSlope | quadSlope`
   - `labelY`: vertical center of the leftmost label-side line, blank if the row has none.
   - `amountY`: vertical center of the rightmost amount-side line, blank if the row has none.
   - `pairSlope`: (amountY - labelY) / dx, only when both sides exist and dx is at least 0.1. Positive = the right end sits lower.
   - `quadSlope`: the median, over the row's lines, of the line's own baseline slope from the observation's corner points (`bottomLeft`, `bottomRight`), converted to the same top-left, y-down frame. This measures tilt even where rows have split.
5. Thirds: split the page by normalized y into top, middle, bottom. If any page third holds fewer than 3 lines, split the text extent (first row to last row) into thirds instead and say so in the header. For each third print: row count, both-sided rows, label-only rows, amount-only rows, median `pairSlope` (or `n/a`), median `quadSlope`, and the median absolute deviation of `quadSlope`.
6. Last block per receipt: `spread` = largest third slope minus smallest third slope, and `noise` = the largest per-third deviation. Use the `quadSlope` medians; if Vision returns only axis-aligned corners (every `quadSlope` is 0), use the `pairSlope` medians and say so.

How to measure (the stop rule):
- GO to step 2 only if both hold: `spread(wr-027) > spread(wr-014)`, and `spread(wr-027) > noise(wr-027)` (a clear change down the page, not scatter).
- Otherwise STOP. Do not start step 2 and do not try another fix. Report to the lead; the lead logs the finding in the spec's Run log and reports to Bryan.
- Either way the report to the lead carries: the six third slopes, both spreads, wr-027's noise, and per third the count of both-sided rows on each receipt (step 2 needs these; see its risk note). Numbers only.
- CHECK: `ls /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/tilt-dump.txt`
  EXPECT: the file exists
- CHECK: `grep -c '[A-Za-z]\{4,\}' /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/tilt-dump.txt` then read the matching lines
  EXPECT: every match is a header or column word the script itself printed (`receipt`, `third`, `spread`...), never receipt text
- CHECK: `git -C /Users/bryanalarcon/Projects/receipt-reader-per-region-tilt status --porcelain` before and after the step
  EXPECT: identical output (step 1 adds nothing)

Pitfalls:
- Privacy: a debug `print` of a recognized string would put receipt text in scratch output and maybe in a report. Not reading strings at all removes the risk. Reports and the Run log name receipts by file id only.
- Frame mix-up: Vision corners and `boundingBox` use a bottom-left origin; the package flips y. A missed flip reverses every slope sign.
- The grouping copy must match `Rows.swift` line 8-9 exactly (it compares against the row's first line, by half the smaller height), or row indexes will not match what the rules see.
- `pairSlope` is capped: a row only stays whole while the offset is under half a line height, so it under-reads strong tilt. That is why `quadSlope` decides and `pairSlope` is the cross-check.
- Do not paste the dump into the spec, the plan or a commit. Only the summary numbers go in the Run log.

### Step 2. Local slope in row pairing, test, measure, keep or revert
Gate: spec Steps, step 2 (line 24). Runs only after a GO from step 1.
SKILLS: .agents/skills/write-swift/SKILL.md

Risk to know first: inside `Rows` the only text-free slope evidence is a row that still holds both a left and a right line (a short gap between them keeps the row whole under tilt). If step 1 shows wr-014 has no such rows near its lower rows or in that third, both variants below end at slope 0 there and cannot fix wr-014. The run then ends by the keep rule (revert and log); it does not widen the change to `TextLayer` or to `TextLine` on its own. That would be a new spec.

Files to touch:
- `Sources/ReceiptReader/Rules/Rows.swift`: `pairOrphans`, mainly `cost` (line 26-30), plus one small private helper for the slope. `group`'s signature and its first-pass grouping (line 5-15) stay as they are; `TaxRule` and `TotalRule` call it.
- `Tests/ReceiptReaderTests/Rules/RowsTests.swift`: the new tilt test(s).
- SCRATCH only: `score-before.txt`, `misses-before.txt`, `score-after.txt`, `misses-after.txt`, the sweep script and its output.
- Nothing else. `CLAUDE.md`'s floor line stays at 108 (out of scope).

Sub-steps, in order (one builder run each):

2a. Record today's miss list, before any code change.
- From the worktree: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 > /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/score-before.txt`
- Then the comparison key, file id and field only: `grep '^MISS' /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/score-before.txt | awk '{print $2, $3}' | sort > /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-before.txt`
- CHECK: `tail -2 /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/score-before.txt`
  EXPECT: `score: 108/120 (90%)` then `PASS`
- CHECK: `wc -l < /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-before.txt`
  EXPECT: `12`
- CHECK: `grep -c 'wr-014.* total' /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-before.txt; grep -c 'wr-027.* total' /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-before.txt`
  EXPECT: `1` then `0`
- If the baseline is not 108 with these 12, stop and report; do not build on a moved baseline.

2b. Test first, then the change (variant A, local window).
- Test, in `RowsTests.swift`, with the file's own `line(_:x:y:)` helper (extend it with a default-valued width if needed). Plain boxes only, no Vision, no CoreText, so it stays in `RowsTests` and not under `VisionTests`. Layout recipe:
  - One region tilted: label-only rows at the left, their amounts far right and lower by slope x gap, by more than half the row pitch but within one line height, so the nearest label is the wrong one. Put one or two rows in that region with a second line close to the label (short gap, so the row stays whole): these are the slope evidence. End the region with a label that has no amount of its own, so a shifted pairing has as many pairs and smaller gaps than the right one. That is what makes today's code mispair.
  - One region flat: labels and amounts on the same y, with its own whole rows as evidence of slope 0.
  - Assert on the result, in the style of the file (`TaxRule.pick(lines)?.value`, `TotalRule.pick(lines)?.value`, or the rows from `Rows.group`): each amount sits with its own label in both regions.
  - Write it twice with the evidence majority flipped (tilted region larger, then flat region larger), so one page-wide slope, whichever it picks, mispairs in one of them.
  - Run the new tests against today's code first: at least one must fail. A test that passes before the change proves nothing.
  - All text and numbers are made up. Reuse values already in `RowsTests.swift` where they fit; anything new is decided by the sweep in 2d, not by eye.
- Change, in `pairOrphans`:
  - Slope samples: for every first-pass row with two or more lines, (center y of last line - center y of first line) / (center x of last - center x of first), kept only when the x gap is at least 0.1. No text is read for this.
  - Local slope for an amount-only row: the median of the samples from rows within 3 rows of it (by row index). Fewer than 2 samples in the window: the median of the samples in the same page third. Fewer than 2 there: 0, which is exactly today's behavior. Never the page-wide median: that is the reverted fix.
  - In `cost` (line 28), measure the gap after correction: move the amount's center y back by slope x (amount center x - label center x), then take the distance to the label's center y. Use the corrected gap both for the limit test (line 29) and as the returned cost.
  - Deadband, fixed up front and not tuned: when |slope x gap| is under a quarter of the amount line's height, use 0. Flat receipts then pair exactly as today.
  - The matching (line 31-47) is untouched.
- CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT: `score: 20/20 (100%)` then `PASS`
- Do not commit yet.

2c. Measure on the private set and apply the keep rule.
- `swift run receipt-score --dir ~/ReceiptPhotos --floor 109 > /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/score-after.txt`
- `grep '^MISS' /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/score-after.txt | awk '{print $2, $3}' | sort > /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-after.txt`
- CHECK: `tail -2 /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/score-after.txt`
  EXPECT: `score: N/120` with N at or above 109, then `PASS`
- CHECK: `comm -13 /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-before.txt /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-after.txt | wc -l`
  EXPECT: `0` (no field that passed before now fails)
- CHECK: `comm -23 /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-before.txt /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-after.txt`
  EXPECT: one or more lines, the fixed fields, by file id and field
- KEEP only if all three hold. Then go to 2d.
- If not: one more measured attempt is allowed, variant B (per-third bands, the spec's fallback): the slope for an amount-only row is the median of the samples in its page third only (no row window), same 2-sample minimum, same deadband, else 0. Re-run the 2b checks and this sub-step's checks, writing `score-after.txt` and `misses-after.txt` again.
- If B also fails the rule: REVERT. `git checkout -- Sources/ReceiptReader/Rules/Rows.swift Tests/ReceiptReaderTests/Rules/RowsTests.swift` (the new tests go too; they fail on the old code). Confirm `git status --porcelain` shows no source or test change, `swift test` passes, and the floor command at 108 prints `PASS`. Report to the lead for the Run log, by file id and field only: score before and after for A and for B, which fields each variant fixed and broke. No third variant, no first-pass de-skew, no `TextLayer` change.

2d. Only if kept: sweep, final checks, commit.
- Privacy sweep, script and output in SCRATCH: check the spec's diff (branch diff against `main`, plus untracked files) against `~/ReceiptPhotos/expected.json` for vendor names, name parts, amounts and dates. Output is counts per kind only, never the values. Any hit: change the made-up value and sweep again.
  EXPECT: vendor 0, vendor-part 0, amount 0, date 0
- Run every CHECK under "Done when" below, then commit on the worktree's branch (code and test in one commit). The report to the lead gives, for the Run log: score before and after, the fixed fields by file id and field, new misses 0, sweep counts, which variant (A or B) was kept.

How to measure: the before and after miss lists by file id and field (2a, 2c), the score at `--floor 109`, `swift test`, the synthetic set at 20/20, the sweep counts.

Pitfalls:
- The scorer's `MISS` lines print the expected and the read value. `score-before.txt` and `score-after.txt` stay in SCRATCH and are never pasted anywhere. Only the two-column key lists (file id, field) and the score line may reach a report or the Run log.
- Spec CHECK lines are literal commands; the floor hook has refused non-literal forms before (v1-hardening Run log, line 79) and refused the sweep for the critic (line 81). If the hook refuses a redirected score command or the sweep, do not work around it: report to the lead, who runs it.
- Sign: y grows down the page. A positive slope means the right end is lower, so the correction subtracts from the amount's y. A flipped sign doubles the error on wr-014 and may still pass the synthetic set, which has little tilt.
- A whole row's slope is capped by the grouping rule (offset under half a line height), so only rows with a short x gap carry the true tilt. Dividing by a tiny x gap blows up noise; hence the 0.1 minimum.
- Row window by index, not by y: amount-only rows and label-only rows both count as rows, so 3 rows either side can be as few as two printed lines. Do not widen the window to chase the score; the bands variant is the one allowed fallback.
- wr-027 is the canary. If its total appears in `misses-after.txt`, the rule fails whatever the score says.
- A fix that holds 108 is reverted, even if it trades nothing (spec Settled, line 17; Out of scope, line 51).
- The new test must not call `ReceiptReader` image entry points, Vision or CoreText. If it ever does, it moves under the `VisionTests` serialized parent.
- No receipt text, vendor name, amount or date from `~/ReceiptPhotos` in code comments, test names, commit messages or reports.

## Done when
- [ ] Step 1 dump exists in SCRATCH, holds geometry only, and the repo was unchanged by step 1; the GO or STOP numbers are in the spec's Run log (written by the lead).
- [ ] If STOP at step 1: the run ends here; nothing below applies and the lead reports to Bryan.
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
- [ ] Miss list after is a subset of the miss list before, by file id and field, noted in the Run log.
  CHECK: comm -13 /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-before.txt /private/tmp/claude-501/s/850211224246/scratchpad/per-region-tilt/misses-after.txt | wc -l
  EXPECT: `0`
- [ ] The new tilt test is in `RowsTests.swift`, plain-text, and failed on the code before the change.
  CHECK: grep -nE 'Vision|CoreText|CGImage' Tests/ReceiptReaderTests/Rules/RowsTests.swift | wc -l
  EXPECT: `0`
- [ ] Privacy sweep of this spec's diff against `~/ReceiptPhotos/expected.json` finds 0 hits (names, name parts, amounts, dates).
- [ ] No new image files outside the synthetic fixtures.
  CHECK: git ls-files | grep -iE '\.(jpe?g|heic|png)$' | grep -v '^Tests/Fixtures/synthetic/' | grep -v '^\.agents/' | wc -l
  EXPECT: `0`
- [ ] If reverted instead: `Rows.swift` and `RowsTests.swift` match the branch start, the floor command at 108 prints `PASS`, and the Run log says what each variant fixed and broke by file id and field. The spec's 109 box stays open and the lead takes it to Bryan.

## Out of scope
- wr-002 and the other 11 misses.
- GitHub CI.
- Raising the floor in `CLAUDE.md` to 109 (a records change after this lands).
- Keeping a fix that only holds 108.
- Any change under `Sources/ReceiptReader/TextLayer/`, to `TextLine` or `Box`, or to the first-pass grouping in `Rows.group`; a third slope variant; a page-wide slope.
- Committing anything from SCRATCH.
Point new ideas at `inbox.md`.

## Close-out
When every "Done when" box passes: the lead moves the spec to `specs/done/`, closes issue #11 (the PR says "Closes #11"), adds a line to `decisions.md` and rewrites `STATUS.md`. Before landing, the shipper runs `swift run receipt-score --dir ~/ReceiptPhotos --floor 108` and refuses to land on FAIL. On a STOP at step 1 or a revert at step 2, the lead logs the finding in the spec's Run log and asks Bryan what happens to the spec.

# Spec: v1-hardening

Drafted 2026-12-06 from a war room. Status: approved (Bryan, 2026-12-06); done at Gate 2 ("Approve and ship", 2026-12-06).
Issue: bryanalarconn/receipt-reader#7
Loadout: ios

## Goal
Protect v1's private-set score (108/120, exactly the 90% line) from regressions, and add a little margin where a fix targets a real fault rather than one receipt. Before any decision on going public, check the whole git history for private receipt details.

## Read
- `CLAUDE.md`, `STATUS.md`, `decisions.md`
- `specs/done/v1-photo-to-fields.md` (sections Done when and Run log: scorer rules, the 12 misses, the known edge cases)
- `Sources/ReceiptTools/Scorer.swift`, `Sources/receipt-score/ReceiptScore.swift`, `Sources/ReceiptTools/ToolArguments.swift`
- `Sources/ReceiptReader/Rules/` (TaxRule, TotalRule, Rows, Amounts)
- `Tests/ReceiptReaderTests/ScorerTests.swift`, `Tests/ReceiptReaderTests/Rules/TaxRuleTests.swift`, `Tests/ReceiptReaderTests/Rules/TotalRuleTests.swift`, `Tests/ReceiptReaderTests/VisionTests.swift`

## Settled (war room, 2026-12-06)
- Mostly protect, a little raise. No store-name OCR fixes: they would fit these 30 receipts only.
- The guard is a local score floor only. No GitHub CI in this spec.
- The history sweep is look-only. Rewriting history, if needed, is a separate decision.
- Privacy rules from v1 hold: no WildReceipt images or labels in the repo; test text is made up and swept against `~/ReceiptPhotos/expected.json` (vendor names and name parts, amounts, dates) before commit; the sweep script and its output stay outside the repo; any new test that calls Vision or CoreText goes under the `VisionTests` serialized parent.
- Plans and run logs name receipts by file id only (`wr-014`), never by content.

## Steps
- [x] 1. Score floor. Add `--floor <N>` to `receipt-score`: with it, PASS means at least N correct fields, replacing the 90% line; without it, behavior is unchanged. Unit test in `ScorerTests`. Run `swift run receipt-score --dir ~/ReceiptPhotos --floor 108` on today's code and confirm `score: 108/120 (90%)` and `PASS`. Add a line to `CLAUDE.md` under Rules: any change under `Sources/ReceiptReader/Rules/` or `Sources/ReceiptReader/TextLayer/` runs that floor command before landing, and the shipper refuses to land on FAIL.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 2. Edge cases, each with a plain-text rule test using made-up text: (a) a "10% off" or other percent-discount row is not read as tax when there is no tax label; (b) a negative amount (`-2.00`, `2.00-`, `(2.00)`) is read as negative, not dropped or flipped; (c) a zero BALANCE is not picked as total when a nonzero total line exists, and when there is no TOTAL row; (d) BEFORE TAX / PRE-TAX / EXCL lines are not picked as tax or total. Fix the rules where a test fails. Floor command still passes at 108 or higher; synthetic set stays 20/20.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 3. Try wr-014 (tilted receipt pairs the total label with the cash row's amount). Fix the general cause (row pairing under tilt), with a made-up plain-text or synthetic test. Keep it only if the private score rises and no field that passed before now fails (compare miss lists before and after); otherwise revert and note it in the Run log.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 4. Try wr-002 (a digit in the total misread by OCR). Look for a general cause (for example a total that disagrees with subtotal + tax, or a Vision alternate candidate). Same keep rule as step 3. If no general fix exists, revert and note it in the Run log.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 5. Raise the floor in the `CLAUDE.md` line to the final private score (never below 108).
- [x] 6. History sweep, look-only. A script kept outside the repo (scratch) reads every commit on every branch (`git log --all -p` plus `git rev-list --all` tree contents) and checks for the values in `~/ReceiptPhotos/expected.json`: vendor names and name parts, amounts, dates. Also list any image file ever committed outside `Tests/Fixtures/synthetic/` and `.agents/`. Write the hit list (commit, file, which kind of value, no value itself) to scratch. Change nothing in the repo or its history. Report the hit count to Bryan.

## Done when
- [x] Tests pass.
  CHECK: swift test 2>&1 | tail -1
  EXPECT: a line containing `passed` and no `failed`
  OUTPUT: `✔ Test run with 51 tests in 13 suites passed` (critic, final run)
- [x] The synthetic set still scores 100%.
  CHECK: swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2
  EXPECT: `score: 20/20 (100%)` then `PASS`
  OUTPUT: `score: 20/20 (100%)` / `PASS` (critic, final run)
- [x] The private set passes the final floor, which is 108 or higher.
  CHECK: swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -2
  EXPECT: `score: N/120` with N at or above 108, then `PASS` (step 5 sets the number in this CHECK to the final floor, same as the CLAUDE.md line)
  OUTPUT: `score: 108/120 (90%)` / `PASS` (critic, final run)
- [x] The floor rejects a score below it.
  CHECK: swift run receipt-score --dir ~/ReceiptPhotos --floor 121 | tail -1
  EXPECT: `FAIL`
  OUTPUT: `FAIL` (critic, final run)
- [x] `CLAUDE.md` Rules has the floor line with the final number.
  CHECK: grep -n "receipt-score --dir ~/ReceiptPhotos --floor" CLAUDE.md
  EXPECT: one line
  OUTPUT: one line (CLAUDE.md:32, `--floor 108`)
- [x] Each of the four edge cases (step 2 a-d) has at least one test, and new Vision/CoreText tests sit under `VisionTests`.
  OUTPUT: tests percentDiscountIsNotTax, taxLabelStillWinsOverPercentOff (a); AmountsTests.signs, negativeIsNeverTheTotal (b); zeroBalance, zeroBalanceFallbackIsLessConfident (c); beforeTaxIsNotTax, realTaxAfterBeforeTaxLine, beforeTaxIsNotTotal (d). All plain-text; no new Vision/CoreText tests.
- [x] Privacy sweep of the current files against `~/ReceiptPhotos/expected.json` (names, name parts, amounts, dates) finds 0 hits in this spec's diff.
  OUTPUT: vendor 0, vendor-part 0, amount 0, date 0 (lead, diff + untracked files; steps 3-4 left no diff)
- [x] No new image files outside the synthetic fixtures.
  CHECK: git ls-files | grep -iE '\.(jpe?g|heic|png)$' | grep -v '^Tests/Fixtures/synthetic/' | grep -v '^\.agents/' | wc -l
  EXPECT: `0`
  OUTPUT: `0` (lead, tracked + untracked)
- [x] The history sweep report exists in scratch and its hit count is in the Run log (count only).
  OUTPUT: scratch sweep/history-report.txt, 95 hits, all read as chance matches (Run log, step 6)

## Out of scope
- GitHub CI (Bryan chose the local floor only).
- Store-name OCR fixes; retuning the 1.8x taller-line vendor rule.
- Rewriting git history; making the repo public.
- Line items, payment method, Android port, QuickInvoice v2 dependency.
Point new ideas at `inbox.md`.

## Close-out
When every "Done when" box passes: move this file to `specs/done/`, close its issue (the card moves to Done), add a line to `decisions.md`, rewrite `STATUS.md`.

## Run log
- 2026-12-06 step 1 round 1 REDO: floor hook refused the private-set CHECK because the spec held a placeholder (`--floor <floor from the CLAUDE.md line>`), not a literal command. Spec CHECK set to `--floor 108`; step 5 updates it with the CLAUDE.md line. Critic also asked to restore the space in `missingImageCostsFour() async`.
- 2026-12-06 step 1 PASS, 2 rounds. 41 tests; private 108/120 PASS at --floor 108; --floor 121 FAIL; synthetic 20/20.
- 2026-12-06 step 2 PASS, 1 round. All four sub-steps needed a rule change (Amounts signed values; tax fallback skips discount rows; zero AMOUNT DUE/BALANCE skipped; isBeforeTaxRow). 51 tests; private 108/120 after each sub-step (no gain); synthetic 20/20. Privacy sweep 0/0/0/0 (lead ran it; the hook refused it for the critic).
- 2026-12-06 step 3 PASS (REVERTED), 1 round. Cause: tilt puts right-hand amounts ~0.0145 below their label row (more than half a line height), so rows split or pair with the next label. A page-median slope correction in Rows.group fixed wr-014 total but broke wr-027 total; 108 -> 108, keep rule failed, reverted to step-2 state. Retry idea: per-region slope (tilt varies down the page); look at wr-027 first.
- 2026-12-06 step 4 PASS (no general fix), 1 round. Every Vision candidate of the total line carries the same wrong digit, and the receipt has no subtotal or tax row, so neither an alternate reading nor arithmetic can correct it. No rule change; 108 -> 108.
- 2026-12-06 step 5 done with no edit: final private score is 108, so the CLAUDE.md floor line and the spec CHECK stay at `--floor 108`. No builder run (nothing to change).
- 2026-12-06 step 6 PASS, 1 round. History sweep: 95 hits (vendor-name 0, vendor-part 78, amount 17, date 0, image-file 0) over 12 commits, 117 blobs, 6 refs; 0 remote refs unscanned. Triage (counts only): the 10 name-part words that hit are all dictionary words; 3 amounts hit: one round, one only in Quartermaster gear, one only in README/contract committed before the private set existed. Read as chance matches. Repo unchanged.
- 2026-12-06 close-out: step 3 re-graded (first verdict line not bare) and step 5 given a no-edit builder run plus critic PASS, so the gate records every step; Gate 2 "Approve and ship".

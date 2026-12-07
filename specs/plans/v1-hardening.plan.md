# Plan: v1-hardening (score floor, edge cases, two fix attempts, history sweep)

Spec: `specs/active/v1-hardening.md` (approved 2026-12-06). Issue: bryanalarconn/receipt-reader#7
Loadout: ios
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-v1-hardening` (branch `feat/v1-hardening`)
GRAPH: `/Users/bryanalarcon/Projects/receipt-reader/graphify-out/graph.json`
Scratch (outside the repo): `/private/tmp/claude-501/s/856168692419/scratchpad/` with `privacy/`, `score/`, `ocr/`, `sweep/`

No blocking question. One assumption to confirm with Bryan when convenient: the privacy sweep treats `0.00` as exempt (a zero is not a private detail, and step 2c cannot be tested without it). Every other amount, name, name part and date counts.

## Goal
Protect the private-set score (108/120 today) with a local floor on `receipt-score`, cover four known edge cases with made-up tests, try two general fixes (wr-014, wr-002) under a strict keep-or-revert rule, raise the floor to the final score, and sweep the whole git history for private receipt details without changing anything.

## Read
- `CLAUDE.md` (section "## Rules")
- `specs/active/v1-hardening.md` ("## Settled", "## Steps", "## Done when")
- `.agents/skills/write-swift/SKILL.md`
- Per step, only the files its section names.

Each step below is self-contained: a builder gets one section and nothing else. One builder run per step, in order. Steps 3 and 4 need step 1 landed on the branch. Step 5 needs 2, 3 and 4 finished. Step 6 is independent.

---

## Step 1
GATE: `specs/active/v1-hardening.md`, "## Steps" item 1.
SKILLS: .agents/skills/write-swift/SKILL.md
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-v1-hardening`. All paths below are inside it.

Goal: `receipt-score --floor <N>` makes PASS mean "at least N correct fields". Without the flag nothing changes (PASS at 90%).

Files and changes:
1. `Sources/ReceiptTools/ToolArguments.swift`: add
   `public static func floor(from args: [String]) throws -> Int?`
   - no `--floor` in `args`: return `nil`.
   - `--floor` followed by a whole number 0 or larger: return it.
   - `--floor` last, or followed by anything else (`abc`, `-1`, `10.5`): throw `ToolArgumentError.badFloor(String)` (new `public enum ToolArgumentError: Error, Equatable` in the same file). A typo must never fall back silently to the 90% line.
2. `Sources/ReceiptTools/Scorer.swift`:
   - `ScoreReport`: add `public var floor: Int? = nil` as the last stored property (the existing `ScoreReport(misses:warnings:correct:total:)` call keeps compiling).
   - `passed`: `if let floor { return correct >= floor }`, else the current `correct * 10 >= total * 9`.
   - `scoreFolder`: add a parameter `floor: Int? = nil` before `read`, and set it on the report. Existing call sites with only `read:` must compile unchanged.
   - `summaryLines` stays exactly as it is: the last two lines are still the `score:` line and `PASS`/`FAIL`. Add no new output line.
3. `Sources/receipt-score/ReceiptScore.swift`: inside the existing `do`, read `try ToolArguments.floor(from: CommandLine.arguments)` and pass it to `scoreFolder`. A thrown error already goes to stderr with exit 2. Exit codes stay 0 for PASS, 1 for FAIL.
4. `CLAUDE.md`: under `## Rules`, add exactly one bullet after the "No secrets or customer details in records." line:
   ``- Score floor: any change under `Sources/ReceiptReader/Rules/` or `Sources/ReceiptReader/TextLayer/` runs `swift run receipt-score --dir ~/ReceiptPhotos --floor 108` before landing; the shipper refuses to land on FAIL.``
   One line only. The file must stay under about 100 lines.

Tests, all in `Tests/ReceiptReaderTests/ScorerTests.swift` (existing `struct ScorerTests`; these call no Vision or CoreText because `read` is stubbed, so they stay where they are):
- `floorDecidesVerdict`, parameterized over `(misses, floor, verdict)` with `makeDir(5)` (20 fields) and the same miss-budget closure as the existing `threshold` test: `(3, 17, "PASS")` (17/20 would FAIL at 90%), `(3, 18, "FAIL")`, `(2, 18, "PASS")`, `(2, 19, "FAIL")` (18/20 would PASS at 90%). Assert on `summaryLines.last` and that the `score:` line is unchanged.
- `noFloorKeepsNinetyPercent`: the existing `threshold` test already covers it; leave it untouched and passing.
- `floorArgument`: `["receipt-score", "--dir", "x", "--floor", "108"]` gives `108`; no flag gives `nil`; `--floor` last, `--floor abc` and `--floor -1` each throw `ToolArgumentError.badFloor`.

Privacy: this step adds no receipt text. Always pipe `receipt-score` on `~/ReceiptPhotos` through `tail`: its `MISS` lines hold private values and must not reach your reply, the repo or a commit message.

Done when:
- [ ] CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- [ ] CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -2`
  EXPECT: `score: 108/120 (90%)` then `PASS`
- [ ] CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 109 | tail -1`
  EXPECT: `FAIL`
- [ ] CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 121 | tail -1`
  EXPECT: `FAIL`
- [ ] CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT: `score: 20/20 (100%)` then `PASS`
- [ ] CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic --floor abc >/dev/null 2>&1; echo $?`
  EXPECT: `2`
- [ ] CHECK: `grep -c "receipt-score --dir ~/ReceiptPhotos --floor 108" CLAUDE.md; wc -l < CLAUDE.md`
  EXPECT: `1`, and a line count under 100

Commit on `feat/v1-hardening`. Report: the OUTPUT of each check (verdict lines only).

---

## Step 2
GATE: `specs/active/v1-hardening.md`, "## Steps" item 2.
SKILLS: .agents/skills/write-swift/SKILL.md
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-v1-hardening`. Needs step 1 on the branch (`--floor`).

Goal: four edge cases each get a plain-text rule test with made-up text; fix the rule where the test fails. Rules live in `Sources/ReceiptReader/Rules/`. Tests are built with `PlainText.lines([...])` (`Tests/ReceiptReaderTests/Rules/PlainText.swift`: one string per row, `|` splits a left label from a right amount). Plain-text tests call no Vision or CoreText and stay outside `VisionTests`; anything that does call them must go in an `extension VisionTests`.

Read first: `Sources/ReceiptReader/Rules/Amounts.swift`, `TaxRule.swift`, `TotalRule.swift`, `Rows.swift`; `Tests/ReceiptReaderTests/Rules/TaxRuleTests.swift`, `TotalRuleTests.swift`.

Do the four in this order, one commit each, so one can be reverted alone. The amounts below are made up; change any that the privacy sweep flags.

### 2b. Negative amounts (do first; 2a builds on it)
Today `Amounts.find` drops `-2.00` and reads `2.00-`, `(2.00)` and `-$2.00` as positive.
- `Amounts.find(in:)` returns signed values. Negative forms: `-2.00`, `-$2.00`, `$-2.00`, `2.00-` (the minus not followed by a digit), `(2.00)`, `($2.00)`. A minus glued to a digit or letter before it (`12-3.45`) is a hyphen, not a sign: that amount stays unfound, as today. Everything else keeps today's result (`$1,234.56`, `41. 07`, not `3.499`, not `8.25%`). Update the doc comment.
- `Amounts.labeled`: take the last amount on a line that is 0 or larger; a line with only negative amounts counts as having none.
- `TotalRule.pick` fallback (largest amount in the bottom half): ignore negative amounts.
- `Rows.pairOrphans.hasAmount` needs no code change (a negative-only line now counts as an amount line).
Tests:
- New file `Tests/ReceiptReaderTests/Rules/AmountsTests.swift`, `struct AmountsTests`, `@Test signs` (parameterized text to `[Decimal]`): each negative form above gives one negative value; `"Coupon 3.50 -1.25"` gives `[3.50, -1.25]`; `"12-3.45"` gives `[]`; and `@Test unchanged` for the positive cases listed above.
- `TotalRuleTests.negativeIsNeverTheTotal`: `["Store", "a", "b", "Item|6.40", "Refund|(18.25)", "Item|7.15"]` gives `7.15`; `["Store", "Coupon|4.10-", "TOTAL|14.60"]` gives `14.60`.

### 2a. Percent-discount row is not tax
Today `TaxRule.pick`, when no row has a tax label, takes the first row holding `N%` between the subtotal row and the TOTAL row. A "10% off" row there is read as tax.
- In that fallback only, skip a percent row when its text holds a discount word (`OFF`, `DISCOUNT`, `DISC`, `SAVE`, `SAVED`, `SAVINGS`, `COUPON`, `PROMO…`, `MARKDOWN`, `REBATE`, whole words, any case) or when its amount is negative. Keep looking at later rows.
Tests, `TaxRuleTests.percentDiscountIsNotTax` (parameterized, expect `nil`):
- `["Store", "Subtotal|20.00", "10% off|2.00", "Total|18.00"]`
- `["Store", "Subtotal|20.00", "Discount 15%|3.00", "Total|17.00"]`
- `["Store", "Subtotal|20.00", "10% Coupon|-2.00", "Total|18.00"]`
And `TaxRuleTests.taxLabelStillWinsOverPercentOff`: `["Store", "Subtotal|20.00", "10% off|2.00", "TAX|1.44", "Total|19.44"]` gives `1.44`. The existing `7.0% - Town` variant must still pass.

### 2c. Zero BALANCE is not the total
Today `TotalRule.pick` tries `TOTAL` rows first, then `AMOUNT DUE|BALANCE` rows from the bottom; with no TOTAL row a `BALANCE 0.00` after payment wins.
- In the second tier, skip a hit whose amount is zero and keep going up the page. If the tier ends with only zero hits, use the existing fallback (largest bottom-half amount, fallback confidence). If the fallback finds nothing either, return the zero hit (a receipt that really is zero still reads `0.00`).
Tests, `TotalRuleTests.zeroBalance` (parameterized):
- `["Store", "TOTAL|23.80", "Card|23.80", "BALANCE|0.00"]` gives `23.80` (nonzero total line exists)
- `["Store", "AMOUNT DUE|23.80", "Card|23.80", "BALANCE|0.00"]` gives `23.80` (no TOTAL row)
- `["Store", "a", "b", "Item|6.40", "Item|17.40", "BALANCE|0.00"]` gives `17.40` (no TOTAL row, no nonzero due line); also assert its confidence is below a labeled pick's
- `["Store", "BALANCE|0.00"]` gives `0.00`
The existing `BALANCE|9.99` and `Amount Due|$0.00` cases must still pass.

### 2d. BEFORE TAX / PRE-TAX / EXCL lines
Today `isTaxRow` rejects these as tax, but `TotalRule` can still pick `TOTAL EXCL TAX` as the total when it is the lowest TOTAL row, and `EXCL. TAX` (with a dot) slips through.
- In `TaxRule.swift` add `func isBeforeTaxRow(_ text: String) -> Bool`: `BEFORE TAX`, `PRE-TAX` / `PRE TAX` / `PRETAX`, `EXCL TAX` / `EXCL. TAX` / `EXCLUDING TAX`, with `HST`, `GST`, `VAT` in place of `TAX`, any case. `isTaxRow` uses it (keep its `SUB…` clause). In `TotalRule.pick`, the row-skip line (`SUB TOTAL` or `isTaxRow`) also skips `isBeforeTaxRow(text)`.
Tests:
- `TaxRuleTests.beforeTaxIsNotTax` (expect `nil`), one row set per label: `["Store", "<label>|18.00", "TOTAL|18.00"]` for `TOTAL BEFORE TAX`, `PRE-TAX TOTAL`, `PRETAX`, `PRE TAX`, `TOTAL EXCL TAX`, `EXCL. TAX`, `TOTAL EXCLUDING GST`.
- `TaxRuleTests.realTaxAfterBeforeTaxLine`: `["Store", "Total before tax|18.00", "Tax|1.49", "Total|19.49"]` gives `1.49`.
- `TotalRuleTests.beforeTaxIsNotTotal`: `["Store", "TOTAL|19.49", "TOTAL EXCL TAX|18.00"]`, `["Store", "TOTAL|19.49", "PRE-TAX TOTAL|18.00"]` and `["Store", "Total before tax|18.00", "Tax|1.49", "Total|19.49"]` all give `19.49`.

### Checks after each of 2b, 2a, 2c, 2d
- CHECK: `swift test 2>&1 | tail -1` ; EXPECT: `passed`, no `failed`
- CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2` ; EXPECT: `score: 20/20 (100%)` then `PASS`
- CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -2` ; EXPECT: `score: N/120` with N at 108 or more, then `PASS`
If the private check FAILs after a sub-step, revert that sub-step's rule change and its tests (`git checkout -- Sources Tests`), do not weaken a test to make it pass, and report which one and why in general words. The orchestrator takes it to Bryan.

### Privacy (hard rule)
- Never open, quote or copy anything from `~/ReceiptPhotos` into the repo, a commit message or your reply. Name receipts by file id only (`wr-014`). Always pipe the private score through `tail`: `MISS` lines hold private values.
- Test text is made up. Before each commit: `git add -A`, then sweep the staged added lines against `~/ReceiptPhotos/expected.json` with a script kept at `/private/tmp/claude-501/s/856168692419/scratchpad/privacy/sweep_added.py` (write it if missing; never inside the worktree):
  `git diff --cached main -- Sources Tests CLAUDE.md | python3 -I /private/tmp/claude-501/s/856168692419/scratchpad/privacy/sweep_added.py ~/ReceiptPhotos/expected.json`
  It checks only lines starting with `+`, case-insensitive, for: whole vendor names; vendor name parts (each word of 4 or more letters, whole-word); total and tax amounts (not touching another digit; `0.00` exempt); dates (ISO and the usual printed forms: `M/D/YY`, `MM/DD/YYYY`, `MM-DD-YY`, `D Mon YYYY`). It prints `file:line kind` per hit and a count per kind, never the matched value.
- On a hit, change the test value and rerun until every count is 0. Report hit counts only.

Done when:
- [ ] The three checks above pass on the final commit.
- [ ] Each of a, b, c, d has at least one new test (names above).
- [ ] Sweep counts are all 0.
- [ ] CHECK: `git diff --name-only main... | grep -icE '\.(jpe?g|heic|png)$'`
  EXPECT: `0`

Report: final private score line and verdict, synthetic line, which sub-steps needed a rule change, any reverted sub-step, sweep counts.

---

## Step 3
GATE: `specs/active/v1-hardening.md`, "## Steps" item 3.
SKILLS: .agents/skills/write-swift/SKILL.md
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-v1-hardening`. Needs steps 1 and 2 on the branch.

Goal: try a general fix for row pairing on tilted photos. Known symptom (file id only): on wr-014 the total label is paired with the cash row's amount. This is an attempt: it is kept only if it passes the keep rule below. A revert is a valid result.

Read first: `Sources/ReceiptReader/Rules/Rows.swift`, `TextLine.swift`, `Amounts.swift`, `TotalRule.swift`; `Sources/ReceiptReader/TextLayer/TextRecognizer.swift`; `Tests/ReceiptReaderTests/Rules/PlainText.swift`, `RowsTests.swift`; `Tests/ReceiptReaderTests/VisionTests.swift`.

Scratch folder `S=/private/tmp/claude-501/s/856168692419/scratchpad` (outside the repo).

### 3a. Record the "before" miss list
```
mkdir -p $S/score
swift run receipt-score --dir ~/ReceiptPhotos --floor 108 > $S/score/step3-before.txt 2>/dev/null
grep '^MISS' $S/score/step3-before.txt | cut -d: -f1 | sort > $S/score/step3-before.keys
tail -2 $S/score/step3-before.txt
```
The `.txt` holds private values: never print it whole, never copy it into the repo. The `.keys` file holds only `MISS <file id> <field>` and is safe to quote.

### 3b. Diagnose (no rule change)
- Add a temporary file `Tests/ReceiptReaderTests/OCRDumpTemp.swift`: a suite in `extension VisionTests` that does nothing unless env var `OCR_DUMP_DIR` is set. When set, for `~/ReceiptPhotos/wr-014.jpeg` it loads with `ImageLoader.load`, runs Vision as `TextRecognizer` does, and writes `<OCR_DUMP_DIR>/wr-014.txt`: per line the `Rows.group` row number, box `x y width height` (3 decimals), the observation's `topLeft` and `topRight` corner points, confidence and text.
- Run `OCR_DUMP_DIR=$S/ocr swift test 2>&1 | tail -1`, read the dump, and write down the cause in general words (no text from the receipt).
- Delete `OCRDumpTemp.swift` before any commit. It is never committed.

### 3c. Fix the general cause
`Rows.group` puts two lines in one row when their vertical centers differ by less than half the smaller height, ignoring x. On a tilted page the right-hand amount drifts a row up or down. Preferred fix, if the dump confirms it:
1. `TextLine.swift`: add `var slope: Double = 0` (rise per unit x in the same top-left-origin unit space as `Box`). The default keeps every existing initializer call compiling.
2. `TextRecognizer.recognize`: fill `slope` from the observation's corner points (`topLeft` to `topRight`, converted from Vision's bottom-left origin).
3. `Rows.group`: take one page slope (the median `slope` of lines wide enough to measure, for example width 0.15 or more), and use the corrected center `midY - pageSlope * (midX - 0.5)` both for grouping and inside `pairOrphans`. With page slope 0 the output must be exactly what it is today.
If Vision's corner points turn out axis-aligned (no tilt information), estimate the page slope from the boxes instead. Trap to avoid: on an evenly spaced page two different slopes line rows up equally well, so "smallest slope wins" picks wrongly; use a second signal (wide lines have taller boxes when tilted, or total = subtotal + tax) to choose.
If the dump shows a different cause, fix that cause if it is general (would help a receipt you have not seen); if it is specific to this receipt, change nothing and report.
Do not key on any store, amount or position from the receipt. Do not change `Sources/ReceiptTools/`, `~/ReceiptPhotos`, the JSON contract or `Tests/Fixtures/synthetic/`.

### 3d. Tests (made-up text)
- `PlainText.lines`: add an optional `slope: Double = 0` (each line's y is shifted by `slope * x` and its `slope` field set) and, if needed, an optional row gap. Defaults must leave every existing test unchanged.
- `RowsTests.tiltedPageKeepsLabelWithItsAmount`, parameterized over a positive and a negative slope large enough that, uncorrected, each right-hand amount lands in a neighbouring row: assert every row holds its own label and amount.
- `TotalRuleTests.tiltedTotalNotPairedWithCashRow`: rows `Subtotal`, `Tax`, `TOTAL`, `CASH`, `CHANGE` with made-up amounts on a tilted page: total is the TOTAL row's amount; and `TaxRule.pick` returns the Tax row's amount.
- Plain-text tests stay outside `VisionTests`. If you add a test that renders an image or calls Vision or CoreText, it goes in an `extension VisionTests`, or `swift test` hangs.

### 3e. Keep rule
```
swift run receipt-score --dir ~/ReceiptPhotos --floor 108 > $S/score/step3-after.txt 2>/dev/null
grep '^MISS' $S/score/step3-after.txt | cut -d: -f1 | sort > $S/score/step3-after.keys
tail -2 $S/score/step3-after.txt
comm -13 $S/score/step3-before.keys $S/score/step3-after.keys
```
Keep the fix only if all hold: the private score is higher than before; the `comm -13` output (fields that passed before and miss now) is empty; synthetic is `20/20`; `swift test` passes. Otherwise revert everything (`git checkout -- Sources Tests` and delete new files), commit nothing, and report why in general words.

### Privacy (hard rule)
- Never open, quote or copy anything from `~/ReceiptPhotos` into the repo, a commit message or your reply; the dump and the miss lists stay in scratch. Name receipts by file id only.
- Before committing a kept fix: `git add -A`, then
  `git diff --cached main -- Sources Tests | python3 -I $S/privacy/sweep_added.py ~/ReceiptPhotos/expected.json`
  (script outside the repo; write it if missing). It checks added lines, case-insensitive, for whole vendor names, name parts (words of 4 or more letters, whole-word), total and tax amounts (`0.00` exempt), and dates in ISO and common printed forms; it prints `file:line kind` and counts, never the value. Fix hits, rerun to 0. Report counts only.

Done when:
- [ ] CHECK: `swift test 2>&1 | tail -1` ; EXPECT: `passed`, no `failed`
- [ ] CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2` ; EXPECT: `score: 20/20 (100%)` then `PASS`
- [ ] CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -2` ; EXPECT: `score: N/120`, N at 108 or more, then `PASS`
- [ ] CHECK: `grep -rnE "OCR_DUMP_DIR|OCRDumpTemp|wr-0[0-9]{2}" Sources Tests | wc -l` ; EXPECT: `0`
- [ ] Kept: score rose, no new miss key, sweep counts 0. Or reverted: `git status --porcelain | wc -l` prints `0`.

Report: KEPT or REVERTED, score before and after, new and fixed miss keys (ids and field names only), the cause in general words, sweep counts.

---

## Step 4
GATE: `specs/active/v1-hardening.md`, "## Steps" item 4.
SKILLS: .agents/skills/write-swift/SKILL.md
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-v1-hardening`. Needs steps 1 to 3 finished (kept or reverted).

Goal: try a general fix for a total with one digit misread by OCR. Known symptom (file id only): wr-002 total. This is an attempt: it is kept only under the keep rule below. "No general fix exists" is a valid result: revert and report.

Read first: `Sources/ReceiptReader/Rules/TotalRule.swift`, `TaxRule.swift`, `Amounts.swift`, `TextLine.swift`, `RuleStrength.swift`; `Sources/ReceiptReader/TextLayer/TextRecognizer.swift`; `Tests/ReceiptReaderTests/Rules/TotalRuleTests.swift`, `PlainText.swift`; `Tests/ReceiptReaderTests/VisionTests.swift`.

Scratch folder `S=/private/tmp/claude-501/s/856168692419/scratchpad` (outside the repo).

### 4a. Record the "before" miss list
```
mkdir -p $S/score
swift run receipt-score --dir ~/ReceiptPhotos --floor 108 > $S/score/step4-before.txt 2>/dev/null
grep '^MISS' $S/score/step4-before.txt | cut -d: -f1 | sort > $S/score/step4-before.keys
tail -2 $S/score/step4-before.txt
```
The `.txt` holds private values: never print it whole, never copy it into the repo. The `.keys` file (`MISS <file id> <field>`) is safe to quote.

### 4b. Diagnose (no rule change)
- Add a temporary file `Tests/ReceiptReaderTests/OCRDumpTemp.swift`: a suite in `extension VisionTests` that does nothing unless env var `OCR_DUMP_DIR` is set. When set, for `~/ReceiptPhotos/wr-002.jpeg` it runs Vision as `TextRecognizer` does and writes `<OCR_DUMP_DIR>/wr-002.txt`: per line the row number, box, and `topCandidates(5)` (string and confidence each).
- Run `OCR_DUMP_DIR=$S/ocr swift test 2>&1 | tail -1`. Answer three questions in general words: (1) Does a lower-ranked candidate of the total line hold the right digits? (2) Are a subtotal and a tax printed and read cleanly, and does their sum differ from the total as read in exactly one digit? (3) Is there any other amount row (tip, fee, discount) between subtotal and total?
- Delete `OCRDumpTemp.swift` before any commit. It is never committed.

### 4c. Fix, in order of preference
- A. Alternate candidate confirmed by arithmetic (needs yes on 1 and 2). `TextLine` gains `var alternates: [String] = []` (default keeps existing calls compiling); `TextRecognizer` fills it from `topCandidates` beyond the first. In `TotalRule.pick`, after the labeled hit: when a subtotal row and a tax (via `TaxRule`) are both found, their sum differs from the hit, and an alternate reading of the hit's line parses (with `Amounts.find`) to exactly that sum, return the sum.
- B. Arithmetic only (yes on 2, no on 1). Replace the hit with subtotal + tax only when all hold: same number of digits and exactly one digit differs; no other amount row lies between the subtotal row and the total row except tax rows; and a tie-breaker says the total is the misread one (the total line's Vision confidence is strictly lower than both the subtotal's and the tax's). Without the tie-breaker the rule is symmetric: a misread subtotal would corrupt a correct total. Give a corrected total a lower strength than `RuleStrength.labeled` (add one named value to `RuleStrength`).
- C. Neither applies, or the only fix would key on this one receipt: change nothing, report "no general fix".
Do not change `Sources/ReceiptTools/`, `~/ReceiptPhotos`, the JSON contract or `Tests/Fixtures/synthetic/`.

### 4d. Tests (made-up text), in `TotalRuleTests`
- `misreadDigitCorrectedBySum`: rows `Subtotal|24.00`, `Tax|1.98`, `Total|25.93` built so the chosen tie-breaker fires (alternates holding `25.98` for A; lower confidence on the total line for B; extend `PlainText.lines` with optional per-row alternates or confidence, defaults unchanged) gives `25.98`, with confidence below a plain labeled pick.
- `sumDoesNotOverrideTotal` (parameterized, total stays as printed): a fee row between tax and total (`Service fee|1.00`, `Total|26.98`); a total differing in two or more digits; no tax row; the tie-breaker absent (no matching alternate, or equal confidences).
- The existing `TOTAL|14.50`, `TIP|3.50`, `TOTAL|18.00` case must still give `18.00`.
- Plain-text tests stay outside `VisionTests`; any test that calls Vision or CoreText goes in an `extension VisionTests`, or `swift test` hangs.

### 4e. Keep rule
```
swift run receipt-score --dir ~/ReceiptPhotos --floor 108 > $S/score/step4-after.txt 2>/dev/null
grep '^MISS' $S/score/step4-after.txt | cut -d: -f1 | sort > $S/score/step4-after.keys
tail -2 $S/score/step4-after.txt
comm -13 $S/score/step4-before.keys $S/score/step4-after.keys
```
Keep only if all hold: the private score is higher than before; the `comm -13` output is empty; synthetic is `20/20`; `swift test` passes. Otherwise revert everything (`git checkout -- Sources Tests` and delete new files), commit nothing, and report why in general words.

### Privacy (hard rule)
- Never open, quote or copy anything from `~/ReceiptPhotos` into the repo, a commit message or your reply; the dump and the miss lists stay in scratch. Name receipts by file id only.
- Before committing a kept fix: `git add -A`, then
  `git diff --cached main -- Sources Tests | python3 -I $S/privacy/sweep_added.py ~/ReceiptPhotos/expected.json`
  (script outside the repo; write it if missing). It checks added lines, case-insensitive, for whole vendor names, name parts (words of 4 or more letters, whole-word), total and tax amounts (`0.00` exempt), and dates in ISO and common printed forms; it prints `file:line kind` and counts, never the value. Fix hits, rerun to 0. Report counts only.

Done when:
- [ ] CHECK: `swift test 2>&1 | tail -1` ; EXPECT: `passed`, no `failed`
- [ ] CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2` ; EXPECT: `score: 20/20 (100%)` then `PASS`
- [ ] CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -2` ; EXPECT: `score: N/120`, N at 108 or more, then `PASS`
- [ ] CHECK: `grep -rnE "OCR_DUMP_DIR|OCRDumpTemp|wr-0[0-9]{2}" Sources Tests | wc -l` ; EXPECT: `0`
- [ ] Kept: score rose, no new miss key, sweep counts 0. Or reverted: `git status --porcelain | wc -l` prints `0`.

Report: KEPT (A or B) or REVERTED (why), score before and after, new and fixed miss keys (ids and field names only), sweep counts.

---

## Step 5
GATE: `specs/active/v1-hardening.md`, "## Steps" item 5.
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-v1-hardening`. Needs steps 2, 3 and 4 finished.

Goal: the floor in `CLAUDE.md` equals the final private score.

1. CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -2`
   Read N from `score: N/120`. Use `tail` always: other output lines hold private values. If the verdict is `FAIL` (N under 108), stop, change nothing and report.
2. In `CLAUDE.md`, section `## Rules`, the "Score floor" bullet: change only the number after `--floor` from `108` to N. Touch nothing else in the file, not a word of the line and no other line. If N is 108, make no edit and no commit.

Done when:
- [ ] CHECK: `grep -n "receipt-score --dir ~/ReceiptPhotos --floor" CLAUDE.md`
  EXPECT: one line, ending its command with `--floor N`
- [ ] CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor N | tail -1` ; EXPECT: `PASS`
- [ ] CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor $((N+1)) | tail -1` ; EXPECT: `FAIL`
- [ ] CHECK: `git diff main... --stat -- CLAUDE.md | tail -1`
  EXPECT: `1 file changed, 1 insertion(+)` (the one bullet from step 1, now with N)

Report: N, and whether the line changed.

---

## Step 6
GATE: `specs/active/v1-hardening.md`, "## Steps" item 6.
Look-only. No code, no commit, no fetch, no change to the repo, its refs or its history. No SKILLS, no VERIFY.

Goal: learn whether any commit on any branch ever held private receipt details, before any decision on going public.

Where things go: script and report in `/private/tmp/claude-501/s/856168692419/scratchpad/sweep/` (outside the repo). Nothing is written inside `/Users/bryanalarcon/Projects/receipt-reader` or any worktree.

Write `history_sweep.py` there and run it with `python3 -I`, passing the repo path (`/Users/bryanalarcon/Projects/receipt-reader`) and `~/ReceiptPhotos/expected.json` as arguments. The script reads git only through read-only commands (`git -C <repo> rev-list`, `log`, `ls-tree`, `cat-file`, `for-each-ref`, `ls-remote`).

Needles, built in memory from `expected.json` (a map of file name to vendor, date, total, tax) and never printed or written anywhere:
- `vendor-name`: each whole vendor name, case-insensitive.
- `vendor-part`: each word of 4 or more letters from a vendor name, whole-word, case-insensitive.
- `amount`: each total and tax value, not touching another digit. `0.00` is exempt.
- `date`: each date in ISO form and in common printed forms (`M/D/YY`, `MM/DD/YYYY`, `MM-DD-YY`, `D Mon YYYY`).

What to scan:
1. Every commit from `git rev-list --all`: its message, and its patch text (`git log --all -p`, added and removed lines).
2. Tree contents: for every commit, `git ls-tree -r`; scan each distinct blob once (key by blob hash, remember the first commit and path that used it). Skip binary blobs for text needles.
3. Images: every path ever committed with extension `jpg`, `jpeg`, `heic` or `png` that is not under `Tests/Fixtures/synthetic/` or `.agents/`; kind `image-file`.
4. Coverage note: list the refs scanned (`git for-each-ref`) and, from `git ls-remote origin`, any remote ref whose commit is not in the local object store (not scanned). Do not fetch.

Output, `history-report.txt` in the same scratch folder: one line per hit, `commit<TAB>file<TAB>kind` (for a message hit, file is `(message)`), then a count per kind, a total, and the coverage note. Never the matched value, never a line of file content. The same amount or common word can match made-up test text by chance: report it as a hit anyway; judging it is Bryan's call.

Privacy (hard rule): never open, quote or copy anything from `~/ReceiptPhotos` beyond what the script loads in memory; nothing from it goes into the repo, the report or your reply.

Done when:
- [ ] `/private/tmp/claude-501/s/856168692419/scratchpad/sweep/history-report.txt` exists and ends with the counts.
- [ ] CHECK: `grep -vcE '^[0-9a-f]{7,40}\t[^\t]+\t(vendor-name|vendor-part|amount|date|image-file)$' <the hit lines of the report>`
  EXPECT: `0` (every hit line has only commit, file, kind)
- [ ] CHECK: `git -C /Users/bryanalarcon/Projects/receipt-reader status --porcelain | wc -l` before and after the run
  EXPECT: the same number both times

Report: total hit count and count per kind, number of commits and refs scanned, any remote ref not scanned, and the report's full path. Counts only.

---

## Done when (whole plan)
- [ ] Tests pass.
  CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- [ ] Synthetic set still 100%.
  CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT: `score: 20/20 (100%)` then `PASS`
- [ ] Private set passes the final floor (108 or higher).
  CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor <number in the CLAUDE.md line> | tail -2`
  EXPECT: `score: N/120` with N at or above the floor, then `PASS`
- [ ] The floor rejects a score below it.
  CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 121 | tail -1`
  EXPECT: `FAIL`
- [ ] `CLAUDE.md` Rules has the floor line with the final number, and the file is under 100 lines.
  CHECK: `grep -c "receipt-score --dir ~/ReceiptPhotos --floor" CLAUDE.md; wc -l < CLAUDE.md`
  EXPECT: `1`, and a number under 100
- [ ] Each of edge cases a to d has at least one test; new Vision/CoreText tests sit under `VisionTests`.
- [ ] No debug leftovers and no private ids in code.
  CHECK: `grep -rnE "OCR_DUMP_DIR|OCRDumpTemp|wr-0[0-9]{2}" Sources Tests | wc -l`
  EXPECT: `0`
- [ ] Privacy sweep of this spec's diff against `expected.json`: 0 hits (critic reruns it from scratch).
- [ ] No new image files outside the synthetic fixtures.
  CHECK: `git ls-files | grep -iE '\.(jpe?g|heic|png)$' | grep -v '^Tests/Fixtures/synthetic/' | grep -v '^\.agents/' | wc -l`
  EXPECT: `0`
- [ ] The history sweep report exists in scratch; its hit count (count only) is in the spec's Run log.

## Out of scope
- GitHub CI; the guard is the local floor only.
- Store-name OCR fixes; retuning the 1.8x taller-line vendor rule.
- Rewriting git history, fetching, or making the repo public.
- The scorer's matching rules (`FieldMatch`), `expected.json`, the JSON contract, the synthetic fixtures.
- Image preprocessing, a trained model, new dependencies.
- Refund receipts with a negative total; the fallback picking a cash amount when no total label exists (note it, do not chase it).
- Everything in the spec's "Out of scope". New ideas go to `inbox.md`.

## Close-out
When "Done when" passes: tick the steps and boxes in `specs/active/v1-hardening.md` with their OUTPUT lines; add Run log lines (scores, steps 3 and 4 kept or reverted with the cause in general words, final floor, history sweep hit count only); open the PR from `feat/v1-hardening` with "Closes #7". The shipper runs the floor command from the `CLAUDE.md` line before landing and refuses on FAIL. Then the spec's own Close-out applies (move to `specs/done/`, `decisions.md`, `STATUS.md`).

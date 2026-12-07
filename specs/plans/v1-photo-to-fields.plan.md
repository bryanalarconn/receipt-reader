# Plan: receipt-reader v1, photo to fields (step 7, rule tuning)

Spec: `specs/active/v1-photo-to-fields.md` (approved 2026-12-06). Issue: bryanalarconn/receipt-reader#1
Loadout: ios
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-v1-step7` (branch `feat/v1-step7-tuning`)
GRAPH: `/Users/bryanalarcon/Projects/receipt-reader/graphify-out/graph.json`
Note: this file used to hold the plan for steps 1-5 (shipped in PR #3). That text is in git history; only step 7 is open.

## Goal
Tune the field rules until the private set (30 receipts, 120 fields) scores at least 108/120, without touching the scorer or the labels, and with the synthetic set still at 20/20. Baseline today: 90/120 (75%), FAIL. 18 more fields are needed.

## Read
- `CLAUDE.md`
- `specs/active/v1-photo-to-fields.md`: "## Steps" item 7, and the matching rules in item 3
- `.agents/skills/write-swift/SKILL.md`
- `Sources/ReceiptReader/Rules/` (all 8 files, about 150 lines together) and `Sources/ReceiptReader/TextLayer/TextRecognizer.swift`
- `Tests/ReceiptReaderTests/Rules/PlainText.swift` and the four `*RuleTests.swift` next to it
- `Tests/ReceiptReaderTests/VisionTests.swift` and `TextRecognizerTests.swift` (how a Vision suite hangs under the serialized parent)

## Hard rules (every sub-step)
- Privacy. Nothing from the private set enters the repo: no image, no label, no store name, address, amount, date or card digits. That covers code, tests, comments, commit messages and this plan. Name receipts only by file id (`wr-013`). Describe a cause in general words ("amount one line below its label").
- OCR dumps and notes go to `/private/tmp/claude-501/s/278170687206/scratchpad/ocr/`, never inside the worktree.
- Change only `Sources/ReceiptReader/Rules/`. Do not change `Sources/ReceiptTools/` (scorer, `FieldMatch`), `~/ReceiptPhotos/expected.json`, the JSON contract, or `Tests/Fixtures/synthetic/`.
- No overfitting. A rule may key on receipt vocabulary (TAX, CHANGE, TENDERED) and layout, never on one receipt's store, amount or position. Ask of each fix: "would this help on a receipt I have not seen?" If no, drop it.
- Every fix adds a plain-text test built with `PlainText.lines` and made-up text. Extend `PlainText` (for example an optional per-row y offset) if a layout cannot be expressed; that is a test helper, not a rule.
- A new test that calls Vision or CoreText goes in an `extension VisionTests`, or `swift test` hangs. Plain-text rule tests stay outside it.
- Keep-or-revert, after each fix group: run both scores. Keep the group only if the private score did not drop and synthetic is `20/20`. Otherwise revert that group (`git checkout -- Sources Tests`) and note why. Commit each kept group on its own.
  CHECK: `swift run receipt-score --dir ~/ReceiptPhotos | tail -2`
  CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT (second): `score: 20/20 (100%)` then `PASS`

## Step 7
GATE: `v1-photo-to-fields.md`, "## Steps" item 7.
SKILLS: .agents/skills/write-swift/SKILL.md (all sub-steps)

Files the builder will likely touch: `Rules/Amounts.swift`, `Rows.swift`, `TaxRule.swift`, `TotalRule.swift`, `DateRule.swift`, `VendorRule.swift` (maybe `RuleStrength.swift`), and `Tests/ReceiptReaderTests/Rules/{Tax,Total,Date,Vendor}RuleTests.swift`, `PlainText.swift`.

Baseline misses by field (ids only):
- tax, got nothing: wr-005, 007, 014, 017, 018, 019, 021, 025, 026, 030 (10). Two of these (007, 019) expect a printed zero tax.
- tax, wrong and too large: wr-013, 024 (2).
- total wrong: wr-002, 003, 008, 009, 014, 025, 026 (7). wr-002 looks like a one-digit OCR misread.
- date wrong: wr-001, 006 (2).
- vendor wrong: wr-005, 006, 009, 013, 014, 016, 017, 020, 027 (9). wr-009 is a scorer limit (spacing): skip it.

### 7a. Diagnosis (no rule change)
1. Add one temporary file `Tests/ReceiptReaderTests/OCRDumpTemp.swift`: a suite in `extension VisionTests` that does nothing unless the env var `OCR_DUMP_DIR` is set. When set, for every image in `~/ReceiptPhotos` it loads with `ImageLoader.load`, runs `TextRecognizer().recognize`, and writes `<OCR_DUMP_DIR>/<id>.txt`: one line per `TextLine` with the `Rows.group` row number, `x y width height` (3 decimals), confidence and text, then the four values `FieldRules.extract` picked.
2. Run `OCR_DUMP_DIR=/private/tmp/claude-501/s/278170687206/scratchpad/ocr swift test 2>&1 | tail -1`.
3. For each miss above, read its dump next to the scorer's `MISS` line and write `causes.md` in the same scratch folder: one line per miss, `id field cause-group`. Mark a miss `OCR-limited` when the right text is simply not in the dump. Expected groups, to confirm or correct:
   - T1 label and amount not in one row (tilted photo: the amount's vertical center is off by more than `Rows.group` allows, or the amount sits on the next line).
   - T2 tax label not matched (suffix or digit glued on, plural, abbreviation, OCR look-alike letters).
   - T3 amount not parsed (space or comma in place of the decimal point, trailing letter or flag, leading currency sign with a space).
   - T4 a percent rate or another row's amount taken as the tax.
   - S1 a later row beats the real total (change, cash, tendered, card payment, savings, item count, a zero balance).
   - S2 subtotal or a pre-tax total taken as the total.
   - D1 a non-date digit group read as a date; D2 two dates on the page.
   - V1 store name split over two lines; V2 a non-name line above or instead of the name.
4. Delete `OCRDumpTemp.swift` before finishing 7a. It is never committed.
Done when:
- [ ] `causes.md` lists all 30 misses with a group.
- [ ] CHECK: `git -C /Users/bryanalarcon/Projects/receipt-reader-v1-step7 status --porcelain | wc -l`
  EXPECT: `0`

### 7b. Label-to-amount pairing (T1, T3; helps tax and total at once)
Largest expected gain, so first. In `Amounts.labeled` / `Rows`:
- When the label's row has no amount, take the nearest line to the right whose vertical center is within about one label height; failing that, the line just below the label (within about 1.5 heights) that holds only an amount. Never reach past another label row.
- If the dumps show a steady tilt, pair by distance to the label's baseline extended to the right rather than by widening the tolerance for the whole page.
- `Amounts.find`: accept the T3 shapes the dumps show (for example `1 .40`, `1, 40` only next to a label, `$ 1.40`, `1.40 T`). Keep "two decimals only".
Tests: label with the amount one row lower on the right; label and amount with a small y offset; each accepted amount shape; an item row between a label and a far amount is not paired.

### 7c. Tax rule (T2, T4, zero tax)
- `isTaxRow`: match the label variants found in T2 as general patterns (digit or letter suffix such as `TAX1` / `TAX A`, `TAXES`, `SALES TAX`, a rate inside the label). Still reject `TAXABLE`, `TAX ID`, `TAXI`, and rows that are "total before tax" style.
- Skip a percent value (`8.25%`) when picking the amount; take the money amount after it.
- A printed `0.00` tax is a value, not missing.
- Several tax rows: prefer the one labeled as the tax total, else the last one above the total row.
- Sanity guard: a tax that is not smaller than the picked total is rejected (try the next tax row, else missing).
Tests: one per variant, rate-then-amount, zero tax, tax larger than total rejected, `TAXABLE` and `TAX ID` still missing.

### 7d. Total rule (S1, S2)
- Do not treat as a total row: change, cash, tendered, payment or card lines, savings or discount, item counts, tip suggestions. Use word lists with word boundaries.
- Order of trust: a `TOTAL` / `AMOUNT DUE` row first; `BALANCE` only when no such row exists (a zero balance after payment must not win).
- Cross-check: when a subtotal and a tax are both found and some labeled candidate equals subtotal + tax, prefer it. Never return a total smaller than the subtotal when a larger labeled candidate exists.
- Keep the spec's settled case: tip printed after the last total is not added.
Tests: total followed by cash and change rows; total followed by a zero balance; subtotal, tax, total where the cross-check decides; `TOTAL ITEMS 3` ignored; the existing tip-then-total test still passes.

### 7e. Date rule (D1, D2)
- Collect every candidate on the page, then rank instead of "first from the top": a line that also holds a clock time or a `DATE` label first, a four-digit year next, then top-most. Reject digit groups that are part of a longer code (more separators or digits glued on either side).
- For D2, decide from the dump which general signal separates the sale date from the other one (for example a "return by" or "expires" label on the same line gets skipped). If the dump shows the miss is day/month order on a US receipt, leave it: month-first is settled.
Tests: a code like `01-01-01-0042` is not a date; a date next to a time beats an earlier bare one; a "return by" date is skipped.

### 7f. Vendor rule (V1, V2), only if still under 108
- Join a top line with the next one when the first is a lone article or very short word, or when both are name-like, similar in height and stacked closely, before the address starts.
- Among name-like lines in the top area, prefer the clearly tallest (logo-size) one over a smaller line above it; skip greeting and slogan lines (`WELCOME TO`, `THANK YOU`).
- OCR-garbled names (wr-005, 014, 016, 017 as reported) are not chased with rules.
Tests: article line plus name line joins; two-line name joins; a tall name below a small line wins; an address is never joined in.

### 7g. Wrap-up
- Stop when the private score is at least 108/120, or when every remaining miss is `OCR-limited` or scorer-limited. Do not keep adding rules past 108.
- Report (in the builder's reply, not a repo file): final scores, kept and reverted groups, and each remaining miss as `id field cause`, in general words.
- If the score stays under 108, say so plainly and leave the spec box unticked; the orchestrator takes it to Bryan (the spec allows a model only by his call).

## Done when
- [ ] CHECK: `swift run receipt-score --dir ~/ReceiptPhotos | tail -1`
  EXPECT: `PASS`
- [ ] CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT: `score: 20/20 (100%)` then `PASS`
- [ ] CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- [ ] Only rule code and tests changed.
  CHECK: `git diff --name-only main... | grep -vE '^(Sources/ReceiptReader/Rules/|Tests/ReceiptReaderTests/Rules/|specs/)' | wc -l`
  EXPECT: `0`
- [ ] No debug leftovers and no private ids in code.
  CHECK: `grep -rnE "OCR_DUMP_DIR|OCRDumpTemp|wr-0[0-9]{2}" Sources Tests | wc -l`
  EXPECT: `0`
- [ ] Rules still import no Vision, and no image entered the repo.
  CHECK: `grep -rnE "import (Vision|CoreGraphics|AppKit|UIKit)" Sources/ReceiptReader/Rules | wc -l; git diff --name-only main... | grep -icE '\.(jpe?g|heic|png)$'`
  EXPECT: `0` and `0`
- [ ] Every kept fix group has at least one new made-up plain-text test (critic reads the test diff for real names, addresses, amounts copied from the private set).

## Out of scope
- The scorer, `FieldMatch`, `expected.json`, the JSON contract, the synthetic fixtures and `TextRecognizer` settings.
- Image preprocessing (deskew, contrast), a trained model, new dependencies.
- Misses that are OCR-limited or scorer-limited (wr-002 total, wr-009 vendor, garbled logos): report them, do not chase them.
- Everything in the spec's "Out of scope".

## Close-out
When "Done when" passes: tick step 7 and the private-set box in the spec with the OUTPUT line, add a Run log line (scores, groups kept, misses left by id and cause), open the PR from `feat/v1-step7-tuning` with "Closes #1". Then the spec's own Close-out applies (move to `specs/done/`, `decisions.md`, `STATUS.md`).

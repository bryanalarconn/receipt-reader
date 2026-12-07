# Plan: line-items

Spec: `specs/active/line-items.md` (approved 2026-12-06). Issue: bryanalarconn/receipt-reader#18
Loadout: ios
Worktree: `/Users/bryanalarcon/Projects/receipt-reader-line-items`, branch `feat/line-items` (all repo paths below are relative to it)
Scratch: `/private/tmp/claude-501/s/639075665409/scratchpad/line-items/` (called SCRATCH below; outside the repo)
Graph (from a worktree): `graphify query "<question>" --graph /Users/bryanalarcon/Projects/receipt-reader/graphify-out/graph.json`

## Questions for Bryan (answer both at the step 1 stop; neither blocks step 1 or step 2)

**Q1, blocks step 3. Where do the synthetic item expectations live?**
The spec's step 3 says the synthetic receipts get item expectations. Its last "Done when" box says `git ls-files` has no `expected-items.json`. A tracked `Tests/Fixtures/synthetic/expected-items.json` would break that box as written.
This plan takes the reading that keeps the box literal: the made-up item expectations go in `Sources/SyntheticRender/SyntheticReceipts.swift` (an `items` list per receipt) and the test reads them from there. No file named `expected-items.json` is ever tracked. The cost: `receipt-score --dir Tests/Fixtures/synthetic` prints no item line; item scoring is covered by `ScorerTests` with temp folders instead.
The other choice: track the synthetic file and reword the box to "no `expected-items.json` outside `Tests/Fixtures/synthetic/`". Say so and step 3c changes; nothing else does.
**Answered 2026-12-07 by Bryan: "Yes, in Swift".** Synthetic item expectations live in `SyntheticReceipts.swift`; no `expected-items.json` is tracked.

**Q2, blocks step 3 (the matcher is first used there) and decides what step 4's score means. Item names compare with spaces ignored?**
The raw WildReceipt text often has no spaces inside a box (the first line of `test.txt` shows two words run together in one box). `FieldMatch.vendor` keeps spaces, so a correct item read as two words would miss against a label written as one. This plan adds `FieldMatch.itemName`: the vendor rule's lowercase and letters-digits filter, then spaces removed, then "equal, or the read name contains the expected name". Step 1 prints how many label names hold no space at all, so the size of the problem is visible before the yes.
If the answer is "use the vendor match as it is", step 3b drops `itemName` and steps 3 and 4 call `FieldMatch.vendor`.
**Answered 2026-12-07 by Bryan: "Yes, ignore spaces".** Step 3b adds `FieldMatch.itemName` as planned.

Defaults this plan takes without asking (the lead can overturn any of them before the step named):
- Step 2: the v2 shape gets a new `schema/receipt.v2.schema.json`; `schema/receipt.v1.schema.json` stays as the record of v1. `README.md` line 8-17 moves to the v2 example. Neither file is named in the spec's step 2, but `ContractTests` reads the schema file and the README shows the shape.
- Step 2: decoding is strict v2. `lineItems: null` no longer decodes.
- Steps 1 and 3: an item price is never negative (the contract's money pattern has no sign). Discount rows are not items.
- Step 4: the score output prints item counts per receipt, never item text.
- Step 4: `--items-floor` with no `expected-items.json` in the folder is FAIL, not a silent pass.
- The brief says `expected.json` maps `wr-NNN.jpeg` to raw files. It does not; `~/ReceiptPhotos/wildreceipt-sources.json` does (`"wr-001.jpeg": "image_files/Image_1/0/<hash>.jpeg"`, one entry per receipt).

## Goal
The reader lists the items on a receipt, each with a name, a price and one confidence, in `lineItems` (schemaVersion 2). The private set scores items with its own floor. The four-field floor stays at 108. QuickInvoice is not changed.

## Read
- `specs/active/line-items.md`: Steps (line 19-26), Done when (line 29-39), Out of scope (line 42-45).
- `docs/contract.md` (whole file, 22 lines) and `schema/receipt.v1.schema.json` (47 lines).
- `Sources/ReceiptReader/Contract/ReceiptResult.swift`: `ReceiptField.init` line 9-12 (the clamp and round to copy), `ReceiptResult` line 29-76 (init line 35-41, decode guard line 54-57, encode line 67-68).
- `Sources/ReceiptReader/Rules/Rows.swift` line 4-16 (`Rows.group`, the rows the item rule walks).
- `Sources/ReceiptReader/Rules/Amounts.swift` line 5-13 (`find`; three-decimal numbers are not amounts) and line 16-22 (`labeled`).
- `Sources/ReceiptReader/Rules/TotalRule.swift` line 5 (`notATotal`), line 11 (total label words), line 15 (subtotal test). `Sources/ReceiptReader/Rules/TaxRule.swift` line 3-13 (`isTaxRow`, `isBeforeTaxRow`).
- `Sources/ReceiptReader/Rules/FieldRules.swift` line 4-9, `Sources/ReceiptReader/Rules/RuleStrength.swift`, `Sources/ReceiptReader/Rules/TextLine.swift`.
- `Sources/ReceiptTools/Expected.swift`, `Sources/ReceiptTools/Scorer.swift` (line 5-19 report, line 21-52 loop), `Sources/ReceiptTools/FieldMatch.swift` line 13-22, `Sources/ReceiptTools/ToolArguments.swift` line 7-12.
- `Sources/receipt-score/ReceiptScore.swift` line 10.
- `Sources/SyntheticRender/SyntheticReceipts.swift` (the five made-up receipts and their rows).
- `Tests/ReceiptReaderTests/ContractTests.swift` (line 6-23 schema helper, line 26-31 exact bytes), `Tests/ReceiptReaderTests/Rules/SyntheticSetTests.swift`, `Tests/ReceiptReaderTests/Rules/PlainText.swift`, `Tests/ReceiptReaderTests/ScorerTests.swift` line 9-26, `Tests/ReceiptReaderTests/VisionTests.swift`.
- Local only, never copied into the repo: `~/ReceiptPhotos/wildreceipt-raw/wildreceipt/class_list.txt` (11 = `Prod_item_value`, 15 = `Prod_price_value`), `~/ReceiptPhotos/wildreceipt-sources.json`, `~/ReceiptPhotos/wildreceipt-raw/wildreceipt/train.txt` and `test.txt`.
- `decisions.md` line 18 (made-up values only, swept) and line 26 (this spec).

## Steps

## Step 1. Item answer key, local only (no repo change, ends with a stop)
Gate: spec Steps, step 1 (line 19).

Files to touch:
- New, in SCRATCH only: `/private/tmp/claude-501/s/639075665409/scratchpad/line-items/build-items.py` and its printout `/private/tmp/claude-501/s/639075665409/scratchpad/line-items/items-report.txt`.
- New, local only: `~/ReceiptPhotos/expected-items.json`.
- Not touched: `~/ReceiptPhotos/expected.json`, anything under `~/ReceiptPhotos/wildreceipt-raw/`, anything in the repo.

Approach:
1. Raw format. `train.txt` and `test.txt` hold one JSON object per line: `file_name`, `height`, `width`, `annotations` (each `box` = eight pixel numbers, four x,y corners, y grows down; `text`; `label` = class number). Load `wildreceipt-sources.json`, then scan both files once and keep the 30 lines whose `file_name` is a value in that map. A receipt not found in either file: stop with its file id, do not guess.
2. Per receipt, keep label 11 boxes (names) and label 15 boxes (prices). For each box take min x, max x, center x, center y and height from its corners.
3. Tilt, with no text read. Slope of a box = sort its four corners by x, (mean y of the right pair - mean y of the left pair) / (mean x of the right pair - mean x of the left pair), only for boxes wider than three times their height, all classes. Receipt slope = the median. If every box is an upright rectangle (all slopes 0), use same-row pairs instead: for each key and value class pair (24 and 23 total, 18 and 17 subtotal, 20 and 19 tax), slope = (value center y - key center y) / (value center x - key center x) for the nearest pair with an x gap of at least a tenth of the image width; take the median, or 0 with none. Corrected y of a box = center y - slope x center x.
4. Name rows. Sort name boxes by corrected y; a box joins the current row when its corrected y is within half the smaller height of the row's first box (the rule in `Rows.swift` line 8-9). A row's name = its texts left to right, joined by one space.
5. Pair. A price can sit on a name row when its center x is right of the row's leftmost box and the corrected-y gap is at most the larger of the two heights. Match rows to prices in page order, most pairs first and smallest total gap second (the same order-keeping match as `Rows.swift` line 31-47). Two prices on one row: the rightmost pairs; the other counts as unpaired.
6. Price text to a decimal string: drop `$`, spaces and thousands commas, then require `^\d+\.\d{2}$`. A price that will not parse, a negative price, or a name with no letter or digit left after the `FieldMatch` filter drops the item and adds one to that receipt's `dropped` count.
7. Write `~/ReceiptPhotos/expected-items.json`: all 30 keys, each a list in page order of `{"name": "...", "price": "3.49"}`, `[]` for a receipt with none. The script takes the output path as an argument and refuses any basename other than `expected-items.json`, so it cannot overwrite `expected.json`.
8. Printout, numbers only: one line per receipt `file | name boxes | price boxes | items | unpaired names | unpaired prices | dropped`, then a totals line, then `names with no space: N of M`. The script never prints a `text` value, and it catches its own errors and prints the file id and error kind only.
9. Run from SCRATCH, Python in isolated mode, data passed as arguments:
   `cd /private/tmp/claude-501/s/639075665409/scratchpad/line-items && python3 -I build-items.py ~/ReceiptPhotos ~/ReceiptPhotos/expected-items.json > items-report.txt`
   No `python3` on the machine: write the same logic as one Swift script in SCRATCH (`swift build-items.swift ...`), same arguments, same printout.

How the checks prove it:
- CHECK: `python3 -I -c "import json,os;d=json.load(open(os.path.expanduser('~/ReceiptPhotos/expected-items.json')));print(len(d), sum(len(v) for v in d.values()))"`
  EXPECT: `30` and a total that equals the `items` total in `items-report.txt`
- CHECK: `grep -c '^wr-' /private/tmp/claude-501/s/639075665409/scratchpad/line-items/items-report.txt`
  EXPECT: `30`
- CHECK: `grep -n '[A-Za-z]\{4,\}' /private/tmp/claude-501/s/639075665409/scratchpad/line-items/items-report.txt`
  EXPECT: only words the script itself prints (column names, `totals`, `names with no space`), never receipt text
- CHECK: `git -C /Users/bryanalarcon/Projects/receipt-reader-line-items status --porcelain` before and after the step
  EXPECT: identical output
- CHECK: `ls -l ~/ReceiptPhotos/expected.json` before and after
  EXPECT: same size and time

STOP. The builder reports the table and the two totals to the lead. The lead shows Bryan the counts with Q1 and Q2 and waits for his yes. No step 2 work on the item rule or the scorer starts before that yes. If Bryan says the unpaired counts are too high, the only allowed change is to the pairing in the scratch script, then this step runs again.

Pitfalls:
- The report is safe to paste; `expected-items.json` is not. Never open it into a report, a spec, a commit message or a test.
- A name that wraps onto a second line with no price shows up as an unpaired name. That is expected and is what the count is for; do not glue rows together to hide it.
- Quantity boxes (class 13) and key boxes (12, 14, 16) are ignored on purpose.

## Step 2. Contract v2
Gate: spec Steps, step 2 (line 20). Can be built while the step 1 stop is open; it uses nothing from step 1.
SKILLS: .agents/skills/write-swift/SKILL.md

Files to touch:
- `Sources/ReceiptReader/Contract/ReceiptResult.swift`
- New: `schema/receipt.v2.schema.json` (`schema/receipt.v1.schema.json` stays, unchanged)
- `docs/contract.md`, `README.md` line 8-17
- `Tests/ReceiptReaderTests/ContractTests.swift`

Approach:
1. New public type `ReceiptLineItem` (`Codable, Sendable, Equatable`) in `ReceiptResult.swift`: `name: String`, `price: String`, `confidence: Double`. Its init clamps and rounds confidence exactly as `ReceiptField.init` does (line 11); decoding goes through that init.
2. `ReceiptResult`: add `public let lineItems: [ReceiptLineItem]`. The init gains a last parameter `lineItems: [ReceiptLineItem] = []`, so the callers in `FieldRules.swift`, `ScorerTests.swift` and `LabelerTests.swift` compile untouched. `schemaVersion = 2`. `empty` keeps `[]`.
3. Decode: `lineItems` decodes as an array (null now throws); `paymentMethod` must still be null, with the error text updated to v2. Encode: the array for `lineItems`, `encodeNil` for `paymentMethod`. `jsonData()` keeps `.sortedKeys`, so an item encodes as `confidence`, `name`, `price`.
4. `schema/receipt.v2.schema.json`: copy v1; `$id` and title say v2; `schemaVersion` const 2; `lineItems` is an array of a new `$defs/lineItem` (no extra keys; required `name`, `price`, `confidence`; `name` a string of length 1 or more; `price` the money pattern `^\d+\.\d{2}$`; `confidence` the existing def).
5. `docs/contract.md`: title and schema path to v2; the example shows two made-up items; the rules line for `lineItems` becomes: always an array, `[]` when none are found, each item `{"name", "price", "confidence"}`, price under the money rule, confidence under the confidence rule; `paymentMethod` is always `null`. Same example in `README.md`.
6. `ContractTests.swift`: `assertMatchesSchema` reads the v2 file and also checks each item's keys against the `lineItem` def's `required` list and its price against the pattern. `emptyEncodesExactly` expects `"lineItems":[]` and `"schemaVersion":2`. New tests: a round trip with two made-up items and exact bytes for one item; item confidence clamps and rounds; JSON with `"lineItems":null` fails to decode. Made-up values only (reuse names already in `SyntheticReceipts.swift`).

How the checks prove it:
- CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- CHECK: `grep -c '"schemaVersion":2' docs/contract.md; grep -c '"lineItems":\[' docs/contract.md; grep -c 'lineItems":null' docs/contract.md README.md`
  EXPECT: `1`, `1`, then `0` for both files (proves the spec's fourth Done-when box)
- CHECK: `git diff --stat main -- schema/receipt.v1.schema.json | wc -l`
  EXPECT: `0`
- CHECK: `git diff --name-only main -- Sources/ReceiptReader/Rules Sources/ReceiptReader/TextLayer | wc -l`
  EXPECT: `0` (no rule change yet, so no score run is owed for this step)

Pitfalls:
- The reader still returns `[]` for every receipt after this step. That is correct; the rule is step 3.
- Do not add a quantity or unit price key "for later" (spec Out of scope, line 42).

## Step 3. Item rule
Gate: spec Steps, step 3 (line 22). Starts only after Bryan's yes on step 1 and his answers to Q1 and Q2.
SKILLS: .agents/skills/write-swift/SKILL.md

Files to touch:
- New: `Sources/ReceiptReader/Rules/ItemRule.swift`
- `Sources/ReceiptReader/Rules/FieldRules.swift` (pass `lineItems:`), `Sources/ReceiptReader/Rules/RuleStrength.swift` (one constant), `Sources/ReceiptReader/Rules/TotalRule.swift` (visibility of two patterns only), `Sources/ReceiptReader/Rules/Amounts.swift` (one new function; `find` and `labeled` untouched)
- `Sources/ReceiptTools/FieldMatch.swift` (`itemName`, per Q2)
- `Sources/SyntheticRender/SyntheticReceipts.swift` (`items` per receipt, per Q1)
- New: `Tests/ReceiptReaderTests/Rules/ItemRuleTests.swift`; edits to `Tests/ReceiptReaderTests/Rules/SyntheticSetTests.swift` and `Tests/ReceiptReaderTests/FieldMatchTests.swift`
- SCRATCH only: `score-before.txt`, `misses-before.txt`, `score-after.txt`, `misses-after.txt`, the sweep script and its output.

Sub-steps, in order (one builder run each):

3a. Record the four-field baseline before any rule change.
- `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 > /private/tmp/claude-501/s/639075665409/scratchpad/line-items/score-before.txt`
- `grep '^MISS' /private/tmp/claude-501/s/639075665409/scratchpad/line-items/score-before.txt | awk '{print $2, $3}' | sort > /private/tmp/claude-501/s/639075665409/scratchpad/line-items/misses-before.txt`
- CHECK: `tail -1 /private/tmp/claude-501/s/639075665409/scratchpad/line-items/score-before.txt`
  EXPECT: `PASS`
- A baseline under 108: stop and report; do not build on it.

3b. Tests first, then the rule.
- `FieldMatch.itemName(expected:got:)`: the `normalize` filter at `FieldMatch.swift` line 19-22, then spaces removed; true when equal or when the read name contains the expected one; false for an empty expected name. Cases go in `FieldMatchTests.swift`.
- `ItemRuleTests.swift`, built with `PlainText.lines` (plain boxes, no Vision, no CoreText, so it is a plain suite and not under `VisionTests`). Cases, all made up:
  - item rows then SUBTOTAL, TAX, TOTAL: only the item rows come back, in page order, prices with two decimals;
  - rows below the total (CHANGE, CASH) are not items;
  - a TIP or discount row above the total is not an item; a row with a negative amount is not an item;
  - name and price inside one line (no `|` split) gives the same item as the split row;
  - a row with an amount and fewer than two letters is not an item;
  - no total row at all: item rows still come back;
  - no lines: `[]`;
  - confidence is the smaller of the name line's and the price line's confidence times the item strength, and never above 1.
  Run them against a stub that returns `[]` first: all but the empty case must fail.
- `ItemRule.pick(_ lines: [TextLine]) -> [ReceiptLineItem]`:
  1. `rows = Rows.group(lines)`.
  2. Cut: the index of the first row that carries an amount and whose joined text is a subtotal row (the test at `TotalRule.swift` line 15) or a total label (`TOTAL`, `AMOUNT DUE`, `BALANCE`, and not `notATotal`). No such row: the cut is the end of the page. Items come only from rows above the cut. To reuse the patterns, change `notATotal` in `TotalRule.swift` line 5 from `private` to internal and lift the two label strings at line 11 into one internal constant that line 11 then reads. No other edit to `TotalRule`.
  3. Skip a row above the cut when its joined text is a tax row (`isTaxRow`), a before-tax row (`isBeforeTaxRow`), or matches `notATotal` (change, cash, tender, payment, tip, gratuity, discount, savings, item count).
  4. Price: on the row's rightmost line that holds an amount, the last amount. Negative: skip the row.
  5. Name: the text of every line left of the price line, joined by one space, plus whatever sits before the amount inside the price line. This needs the amount's place in the string: add `Amounts.lastMatch(in:) -> (amount: Decimal, range: Range<String.Index>)?` beside `find`, built on the same regex, without editing `find`. Trim spaces and stray `$ : . * -` from both ends. Fewer than two letters left: skip the row.
  6. Item = `ReceiptLineItem(name:, price: MoneyString.format(amount), confidence: min(name line, price line) * RuleStrength.item)`; add `item = 0.8` to `RuleStrength.swift`.
- `FieldRules.extract` passes `lineItems: ItemRule.pick(lines)`.
- CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- CHECK: `grep -nE 'Vision|CoreText|CGImage|ImageLoader' Tests/ReceiptReaderTests/Rules/ItemRuleTests.swift | wc -l`
  EXPECT: `0`

3c. Synthetic item expectations, so CI covers items (shape per Q1).
- `SyntheticReceipt` gains `public let items: [SyntheticItem]` (`name`, `price`). Fill it from the rows already in the file; no new text, no re-render, so the PNGs and `Tests/Fixtures/synthetic/expected.json` do not change:
  - `grocery.png`: Apples 4.50, Bread 3.25, Milk 2.99, Cheese 6.80
  - `gas.png`: Fuel 35.86 only (the `10.250` and `3.499` rows are not two-decimal amounts, `Amounts.swift` line 4)
  - `restaurant.png`: Soup 8.00, Pasta 18.50, Salad 16.00 (TIP sits below SUBTOTAL)
  - `hardware.png`: Nails 5.99, Paint 24.99, Brush 7.50, Gloves 12.00 (no subtotal; TAX is skipped, BALANCE is the cut)
  - `no-tax.png`: Novel 14.00, Atlas 22.50
- `SyntheticSetTests.fixtureMatches` (already under `VisionTests`, stays there): look up the receipt in `syntheticReceipts` by file name; expect the same item count, and for each position `FieldMatch.money` on the price and `FieldMatch.itemName` on the name. The schema check on `grocery.png` now covers a result with items.
- CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- CHECK: `git status --porcelain Tests/Fixtures | wc -l`
  EXPECT: `0`
- CHECK: `git ls-files | grep -c 'expected-items.json'`
  EXPECT: `0`

3d. Four-field floor, sweep, commit.
- `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 > /private/tmp/claude-501/s/639075665409/scratchpad/line-items/score-after.txt`, then the same `grep | awk | sort` into `misses-after.txt`.
- CHECK: `tail -1 /private/tmp/claude-501/s/639075665409/scratchpad/line-items/score-after.txt`
  EXPECT: `PASS`
- CHECK: `diff /private/tmp/claude-501/s/639075665409/scratchpad/line-items/misses-before.txt /private/tmp/claude-501/s/639075665409/scratchpad/line-items/misses-after.txt | wc -l`
  EXPECT: `0` (the `TotalRule` and `Amounts` edits moved no field)
- Privacy sweep, script and output in SCRATCH: check the branch diff against `main` plus untracked files against `~/ReceiptPhotos/expected.json` and `~/ReceiptPhotos/expected-items.json`. Kinds: vendor, vendor part, date, total or tax amount, item name, item name part (four letters or more), and item name with its price on the same line. The printout is one count per kind, never a value. A lone price that also exists in the private set is counted apart as `price only` and is not a hit when the value was already in `SyntheticReceipts.swift` on `main`.
  EXPECT: every kind 0; any hit means change the made-up value and sweep again
- Commit on `feat/line-items` (rule, tests and synthetic items together).

Pitfalls:
- No item value is ever tuned by looking at a private receipt's text. The rule is fixed by the list above; the private set only measures it (step 5).
- A change here that drops the four-field score is not traded for items: fix it or take the offending edit out.
- `Rows.group` already pairs a lone amount with the label beside it. Do not add a second pairing pass in `ItemRule`.
- The skip list is what keeps `extra` low. Add a word to it only with a made-up test that needs it.

## Step 4. Item score
Gate: spec Steps, step 4 (line 24).
SKILLS: .agents/skills/write-swift/SKILL.md

Files to touch:
- `Sources/ReceiptTools/Expected.swift`, `Sources/ReceiptTools/Scorer.swift`, `Sources/ReceiptTools/ToolArguments.swift`, `Sources/receipt-score/ReceiptScore.swift`
- `Tests/ReceiptReaderTests/ScorerTests.swift`
- Nothing under `Sources/ReceiptReader/`.

Approach:
1. `Expected.swift`: `ExpectedItem` (`name`, `price`, `Codable, Sendable, Equatable`) and `typealias ExpectedItemsFile = [String: [ExpectedItem]]`, the shape step 1 wrote.
2. `ToolArguments.itemsFloor(from:)`: same rules as `floor` (line 7-12) for the flag `--items-floor`; share one private helper that takes the flag name. `--floor` is matched as a whole argument, so it does not collide with `--items-floor`.
3. `scoreFolder` gains `itemsFloor: Int? = nil`. After the four-field loop's setup, if `expected-items.json` exists in `dir`, decode it. For each receipt key in `expected.json` that also has an items entry:
   - match one to one, in order: for each expected item, the first unused read item whose price passes `FieldMatch.money` and whose name passes `FieldMatch.itemName`;
   - `itemsCorrect += matched`, `itemsTotal += expected count`, `itemsExtra += read count - matched`;
   - an unreadable image adds its expected count to the total and nothing else.
   A key in the items file with no entry in `expected.json` adds a `WARN <file>: in expected-items.json, not in expected.json` line and is not scored.
4. `ScoreReport`: optional item numbers (nil when the file is absent), `itemsFloor`, and a list of per-receipt lines for receipts that are not perfect: `ITEMS <file>: <matched>/<expected> extra <n>`. Counts only; no item name or price is printed.
5. `passed`: the four-field verdict as today, and, when `itemsFloor` is set, also `itemsCorrect >= itemsFloor`. `itemsFloor` set with no items file: FAIL, with a `WARN --items-floor set, no expected-items.json` line.
6. `summaryLines`: warnings, misses, `ITEMS` lines, the `score:` line, then `items: X/Y` and `extra: N` when the file was read, then the verdict. With no items file the list is exactly today's (the `suffix(2)` assertions in `ScorerTests` line 30, 40 and 51 keep passing untouched, which is the proof of "old output unchanged").
7. `ReceiptScore.swift` line 10 passes `itemsFloor: try ToolArguments.itemsFloor(from: CommandLine.arguments)`.
8. `ScorerTests.swift`: a helper that writes an `expected-items.json` into the temp folder from `makeDir`, and a result builder that carries items. Cases, made-up values: all items match (`items: 2/2`, `extra: 0`, PASS); wrong price is a miss; a read name that contains the expected name with different spacing matches; two read items cannot both claim one expected item; invented items raise `extra` and do not change X; items floor at X passes and at X+1 fails while the four-field score is perfect; four-field FAIL stays FAIL when the items floor passes; no items file gives the old two last lines; floor set with no file is FAIL; `itemsFloor` argument parsing (good value, missing, bad values).

How the checks prove it:
- CHECK: `swift test 2>&1 | tail -1`
  EXPECT: a line containing `passed` and no `failed`
- CHECK: `swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2`
  EXPECT: `score: 20/20 (100%)` then `PASS`, with no `items:` line (no items file there; old output unchanged)
- CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -4`
  EXPECT: a `score:` line at 108/120 or more, an `items: X/Y` line where Y is the step 1 items total, an `extra: N` line, then `PASS`
- CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 --items-floor 100000 | tail -1`
  EXPECT: `FAIL`
- Sweep again as in 3d over the new diff; EXPECT every kind 0. Commit.

Pitfalls:
- The existing `MISS` lines print expected and read field values. They stay local; only `score:`, `items:`, `extra:`, `ITEMS` and the verdict may reach a report.
- The shipper's floor command reads the last line. The verdict stays the last line.
- Scorer tests copy a fixture PNG and call `ImageLoader` only, as the existing ones do. A new test that runs the real reader (Vision) or renders text (CoreText) goes under the `VisionTests` serialized parent instead.

## Step 5. Set the items floor
Gate: spec Steps, step 5 (line 26).

Files to touch:
- `CLAUDE.md` line 32 (the score-floor rule), in the worktree.
- `specs/active/line-items.md`: the lead writes X into the second Done-when box (line 33).
- No source or test file.

Approach:
1. Run `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -4` twice. Both runs must print the same `items: X/Y` and `extra: N`. Different numbers: stop and report; a floor on a moving score is no floor.
2. X is the items floor as measured. It is not rounded down for margin and the rule is not tuned to lift it in this round.
3. In `CLAUDE.md` line 32 replace the command with `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 --items-floor <X>` (the number, not the placeholder). The rest of the line stays.
4. Report to the lead: X, Y, `extra`, and the `ITEMS` lines (file id and counts). The lead gives Bryan the numbers at the ship gate.

How the checks prove it:
- CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 --items-floor <X> | tail -1`
  EXPECT: `PASS`
- CHECK: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 --items-floor <X+1> | tail -1`
  EXPECT: `FAIL` (the floor sits exactly at the measured score)
- CHECK: `grep -c -- '--floor 108 --items-floor [0-9]' CLAUDE.md`
  EXPECT: `1`

## Done when
- [ ] Bryan said yes to the step 1 counts and answered Q1 and Q2; the lead noted it in the spec.
- [ ] The four-field floor still passes.
  CHECK: swift run receipt-score --dir ~/ReceiptPhotos --floor 108 | tail -1
  EXPECT: `PASS`, with the `score:` line at 108/120 or more
- [ ] The item score prints and passes its own floor.
  CHECK: swift run receipt-score --dir ~/ReceiptPhotos --floor 108 --items-floor <X from step 5> | tail -4
  EXPECT: a `score:` line, an `items: X/Y` line, an `extra: N` line, then `PASS`
- [ ] Tests pass, item tests included.
  CHECK: swift test 2>&1 | tail -1
  EXPECT: a line containing `passed` and no `failed`
- [ ] `docs/contract.md` shows schemaVersion 2 and the `lineItems` item shape.
  CHECK: grep -c '"schemaVersion":2' docs/contract.md
  EXPECT: `1`
- [ ] Four-field misses did not move.
  CHECK: diff /private/tmp/claude-501/s/639075665409/scratchpad/line-items/misses-before.txt /private/tmp/claude-501/s/639075665409/scratchpad/line-items/misses-after.txt | wc -l
  EXPECT: `0`
- [ ] No private data in the repo.
  CHECK: git ls-files | grep -c 'expected-items.json'
  EXPECT: `0`
  CHECK: git ls-files | grep -iE '(^|/)wr-[0-9]+\.|\.(jpe?g|heic)$' | grep -v '^\.agents/' | wc -l
  EXPECT: `0`
  CHECK: the sweep from step 3d over the whole branch diff
  EXPECT: every kind 0
- [ ] `CLAUDE.md` line 32 carries `--floor 108 --items-floor <X>`.

## Out of scope
- Quantity and unit price per item.
- Any QuickInvoice change.
- Payment method; the Android port.
- Raising the 108 floor, or tuning the item rule to lift X in this round.
- Editing `Amounts.find`, `Rows.group`, `TotalRule.pick`'s logic, or anything under `Sources/ReceiptReader/TextLayer/`.
- Removing `schema/receipt.v1.schema.json`.
- Committing anything from SCRATCH or from `~/ReceiptPhotos`.
Point new ideas at `inbox.md`.

## Close-out
When every "Done when" box passes: the lead moves the spec to `specs/done/`, the PR says "Closes #18", the lead adds a line to `decisions.md` and rewrites `STATUS.md`. Before landing, the shipper runs the new `CLAUDE.md` floor command (`--floor 108 --items-floor <X>`) and refuses to land on FAIL. The ship shipper writes the `CHANGELOG.md` entry in the PR branch. If Bryan says no at the step 1 stop, the run ends there and the lead asks him what happens to the spec.

# Spec: receipt-reader v1, photo to fields

Drafted 2026-12-06 from a war room. Status: done (Bryan approved and shipped at Gate 2, 2026-12-06).
Issue: bryanalarconn/receipt-reader#1
Loadout: ios

## Goal
A Swift package that takes one receipt photo and returns vendor, date, total and tax, each with a confidence score, as one fixed JSON shape. It runs fully on-device: Apple Vision reads the text, then plain rules pick the fields. No network, no account, and no knowledge of invoices or clients. It is good enough when at least 90% of fields are correct on Bryan's private set of 30 real receipt photos.

## Read
- `CLAUDE.md`
- `decisions.md` (the 2026-12-06 lines hold the v1 defaults)
- this spec
- `.agents/skills/write-swift/SKILL.md`

## Settled (from the war room, 2026-12-06)
- v1 fields: vendor, date, total, tax. `lineItems` and `paymentMethod` exist in the shape and are always `null` in v1.
- Receipts in scope: printed store receipts photographed with a phone, including faded or crumpled ones a person can still read. Handwritten receipts are out.
- Method: Vision text recognition plus rules. No trained model in v1. Consider a model only if the rules stop improving below 90%.
- Pass score: at least 90% of fields correct over the private set (4 fields × about 30 photos).
- Privacy: real photos and their expected answers never enter the repo. They live in a private folder on Bryan's Mac (default `~/ReceiptPhotos/`, overridable with `RECEIPT_PHOTOS_DIR`). The repo holds only synthetic (made-up) receipts.
- License: MIT. The repo stays private until v1 passes; Bryan then decides about going public.
- Android (ML Kit) will copy the JSON shape later, so the shape is the contract. Change it only with a `schemaVersion` bump.

## Steps
- [x] 1. Package skeleton and the contract. Swift package `ReceiptReader`, platforms iOS 17+ and macOS 14+ (macOS so `swift test` runs on the Mac without a simulator). Public API: `ReceiptReader().read(_ image: CGImage) async throws -> ReceiptResult`, with `ReceiptResult` `Codable`. JSON shape, documented in `docs/contract.md` with a JSON Schema at `schema/receipt.v1.schema.json`:
  `{"schemaVersion":1,"vendor":{"value":String|null,"confidence":0-1},"date":{"value":"YYYY-MM-DD"|null,"confidence":0-1},"total":{"value":"12.34"|null,"confidence":0-1},"tax":{same as total},"lineItems":null,"paymentMethod":null}`.
  Money is a decimal string (not a float), so iOS and Android give the same bytes. A missing field is `value: null, confidence: 0`. Add `LICENSE` (MIT, Bryan Alarcon) and a short `README.md` (what it is, the JSON shape, a 5-line usage example).
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 2. Text layer. Wrap `VNRecognizeTextRequest` (accurate level, language correction on) to return an ordered list of text lines, each with its string, bounding box and Vision confidence. Keep it separate from the rules, so the rules can be tested on plain text with no image.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 3. Synthetic set and scorer. A small generator renders 5 made-up receipts to PNG in `Tests/Fixtures/synthetic/`, with an `expected.json` (one entry per image: the four expected values). Cover different layouts: grocery with tax, gas station, restaurant with tip, hardware store, a receipt with no tax line. Add an executable target `receipt-score`: `swift run receipt-score --dir <folder>` reads every image and `expected.json` in the folder, prints one line per field miss, then `score: X/Y (Z%)` and `PASS` or `FAIL` against 90%. A field counts as correct when: total and tax are an exact decimal match; date is an exact `YYYY-MM-DD` match; vendor matches case-insensitively, ignoring punctuation and extra spaces, or the expected name is contained in the result.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 4. Rules, first version. Total: the amount on or right of a line labeled TOTAL / AMOUNT DUE / BALANCE (skip SUBTOTAL), with "largest amount near the bottom" as fallback. Tax: the amount on a TAX / HST / GST / VAT line. Date: common US formats (`12/06/2026`, `12-06-26`, `Dec 6, 2026`, `2026-12-06`), US month-first when ambiguous, and not in the future. Vendor: the first strong text line in the top part of the receipt that is not an address, phone number, URL or date. Confidence per field = Vision line confidence × a rule-strength factor (labeled match is higher than fallback). Unit tests on plain text lines for each rule. The synthetic set scores 100%.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 5. Labeling helper. `swift run receipt-label --dir ~/ReceiptPhotos` runs the reader on every photo that has no entry yet and writes a draft `expected.json` into that same private folder, for Bryan to correct by hand. It writes nothing inside the repo.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 6. Bryan: photograph about 30 of his own receipts with his iPhone (gas, groceries, hardware, restaurants, a few faded or crumpled), put them in `~/ReceiptPhotos/`, run step 5, and fix the draft answers. This step is Bryan's, not a builder's. Steps 1-5 do not wait for it.
  DONE 2026-12-06 with a public set instead (Bryan's call): 30 US receipts from WildReceipt in `~/ReceiptPhotos/`, labels from the dataset, hand-checked. See Run log.
- [x] 7. Tune the rules against the private set until `receipt-score` passes 90%. Every fix adds a plain-text unit test for the case it fixes, with the text made up (no real vendor names, addresses or card digits in tests). The synthetic set must stay at 100%.
  SKILLS: .agents/skills/write-swift/SKILL.md

## Done when
- [x] The package builds and all tests pass.
  CHECK: swift test 2>&1 | tail -1
  EXPECT: a line containing `passed` and no `failed`
  OUTPUT: `✔ Test run with 39 tests in 12 suites passed after 0.541 seconds.` (critic, step 7 round 3; 3/3 runs)
- [x] The synthetic set scores 100%.
  CHECK: swift run receipt-score --dir Tests/Fixtures/synthetic | tail -2
  EXPECT: `score: 20/20 (100%)` then `PASS`
  OUTPUT: `score: 20/20 (100%)` / `PASS` (orchestrator, step 7 round 3)
- [x] The private set passes on Bryan's Mac.
  CHECK: swift run receipt-score --dir ~/ReceiptPhotos | tail -1
  EXPECT: `PASS`
  OUTPUT: `PASS` (`score: 108/120 (90%)`, orchestrator, step 7 round 3; baseline was 90/120)
- [x] No network code in the package.
  CHECK: grep -rnE "URLSession|Network\.framework|import Network" Sources | wc -l
  EXPECT: `0`
  OUTPUT: `0`
- [x] No real receipt photos in the repo: every image file is under the synthetic folder.
  CHECK: git ls-files | grep -iE '\.(jpe?g|heic|png)$' | grep -v '^Tests/Fixtures/synthetic/' | wc -l
  EXPECT: `0`
  OUTPUT: `1`: `.agents/skills/performance-profiling/demo/preview.jpg` (Quartermaster skill gear from the stamp, not a receipt). WAIVED by Bryan at Gate 2, 2026-12-06 ("Approve and ship").
- [x] `docs/contract.md`, `schema/receipt.v1.schema.json`, `LICENSE` and `README.md` exist, and a sample output from the synthetic set validates against the schema.
  OUTPUT: 4 files present; empty and filled results pass `assertMatchesSchema` in ContractTests/SyntheticSetTests (keys = schema `required`, values match schema patterns).

## Out of scope
- Line items, payment method, currency detection, handwriting (later rounds; add to `inbox.md` when they come up).
- Android / ML Kit port.
- Adding the package to QuickInvoice v2.
- A trained model.
- Making the repo public (Bryan's call after v1 passes).

## Close-out
When every "Done when" box passes: move this file to `specs/done/`, close its issue (the card moves to Done), add a line to `decisions.md`, rewrite `STATUS.md`.

## Run log
- 2026-12-06 step 1 PASS, 2 rounds (round 1 REDO: .gitignore overwritten; restored + Swift lines). Plan-only `swift build` check dropped: floor refuses it, `swift test` covers it.
- 2026-12-06 step 2 PASS, 1 round. Critic found no defect; its only REDO reason was the plan-only `swift test --filter` check, which the floor refuses. Full `swift test` (spec CHECK) ran and passed, 6 tests incl. TextRecognizerTests. Plan-only checks dropped from critic briefs from here on.
- 2026-12-06 step 3 PASS, 1 round. Synthetic set scores 1/20 FAIL (reader still empty, expected). 13 tests pass.
- 2026-12-06 step 4 PASS, 1 round. Synthetic 20/20 PASS, 24 tests. DateRule also takes day-first month-name dates (`27 Aug 2026`), needed by the no-tax fixture.
- 2026-12-06 step 5 PASS, 2 rounds (round 1 REDO: swift test hung at 0% CPU; fix: Vision perform serialized with a static NSLock in TextRecognizer; hang not reproduced since, 6/6 clean runs). Plan-only `swift run receipt-label` CLI check refused by the floor; guard judged from code + LabelerTests.
- 2026-12-06 step 5 round 3 (after Gate 2): hang came back while shipping. `sample` showed all cooperative threads blocked in Vision/CoreText/NSLock. Fix: lock removed, Vision tests serialized under `VisionTests`, other tests copy committed PNGs. Critic PASS, 3/3 runs; builder 5/5. Steps 6-7 waived for PR #3 by Bryan (deferred).
- 2026-12-06 scout (step 6): public set instead of own photos? WildReceipt: 1765 images, labels per text box (Store_name_value 1, Date_value 7, Tax_value 19, Total_value 23), mostly US; license "N/A" in MMOCR (unlicensed research data), size unconfirmed; URL download.openmmlab.com/mmocr/data/wildreceipt.tar. Decision pending with Bryan.
- 2026-12-06 step 6 (Bryan OK): WildReceipt (185 MB) downloaded to ~/ReceiptPhotos/wildreceipt-raw. 30 test-split receipts (>=500px, one date, one total) copied as wr-001..030.jpeg; expected.json built from its labels, source map in wildreceipt-sources.json. Labels need a hand pass: vendor text has spaces stripped, tax 0.00 vs none, two 0.00 totals.
- 2026-12-06 step 6 label pass: swapped wr-004 (Dutch), wr-010 (Mexican), wr-018 ("NOT A RECEIPT", handwriting), wr-029 (comped $0.00) for 4 US receipts; vendor names set to the printed store name with spaces; tax rule kept: printed tax line = its value (0.00 included), no tax line = null. Open: wr-023 Grand Total 12.00, card charged 14.16 with tip; A1 unclear here, left 12.00.
- 2026-12-06 wr-023 settled by Bryan: total stays 12.00 (last printed total; tip below it not added). Logged in decisions.md. Step 6 labels done.
- 2026-12-06 step 7 baseline 90/120 (75%) FAIL. Planner wrote the step 7 plan (misses by file id only).
- 2026-12-06 step 7 round 1: 5 fix groups kept, none reverted (label/amount row pairing + spaced decimals; tax label variants; tiered total labels excluding savings/cash/change; date codes; two-line vendor join + much-taller top line). Private 108/120 PASS, synthetic 20/20. Critic REDO: tests copied amounts and a date from the private labels.
- 2026-12-06 step 7 round 2: test values made up, whole-value sweep 0 hits. Critic REDO: a doc comment held a real vendor name split in two.
- 2026-12-06 step 7 round 3: comment fixed. Critic PASS (full privacy sweep 0 hits in current files; swift test 3/3, 39 tests). Private 108/120 (90%) PASS, exactly the line. Left: 12 misses, mostly OCR-garbled vendors; wr-002 total digit misread; wr-005 tax not in OCR; wr-006 vendor (leading number read as street number) and date; wr-009 vendor spacing (scorer); wr-014 total (tilt pairs total with cash row); wr-018 tax. Non-blocking risks: "10% off" row read as tax when no tax label; negative amount dropped; zero BALANCE picked when no TOTAL row; no tests for BEFORE TAX / PRE-TAX / EXCL.

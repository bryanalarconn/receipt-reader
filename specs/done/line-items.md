# Spec: line-items

Drafted 2026-12-06 from a war room. Status: approved 2026-12-06.
Issue: bryanalarconn/receipt-reader#18
Loadout: ios

## Goal
The reader also lists the items bought on a receipt, each with a name, a price and one confidence, in the existing `lineItems` slot (schemaVersion 2). QuickInvoice needs name and price per item; it is not changed in this round.

## Read
- `docs/contract.md`
- `Sources/ReceiptReader/Contract/ReceiptResult.swift`
- `Sources/ReceiptReader/Rules/Rows.swift`, `Sources/ReceiptReader/Rules/Amounts.swift`, `Sources/ReceiptReader/Rules/FieldRules.swift`
- `Sources/ReceiptTools/Expected.swift`, `Sources/ReceiptTools/Scorer.swift`, `Sources/ReceiptTools/FieldMatch.swift`
- `Sources/receipt-score/ReceiptScore.swift`
- `~/ReceiptPhotos/wildreceipt-raw/wildreceipt/class_list.txt` (local only)

## Steps
- [x] 1. Item answer key, local only. A scratch script outside the repo reads the raw WildReceipt annotations for the 30 private receipts, keeps class 11 (`Prod_item_value`) and class 15 (`Prod_price_value`) boxes, and pairs each name with the price on its row. It writes `~/ReceiptPhotos/expected-items.json` (`{"wr-001.jpeg":[{"name":"…","price":"3.49"}, …]}`, prices as decimal strings). `expected.json` is not touched. It prints, per receipt, the item count and any name or price box left unpaired, with no item text in the report. Stop and show Bryan the counts; he says yes before step 2. Nothing from this step enters the repo.
- [x] 2. Contract v2. `lineItems` becomes an array of `{"name": string, "price": decimal string, "confidence": number}`; `[]` when none are found. `schemaVersion` becomes 2. `paymentMethod` stays always `null`. Update `docs/contract.md`, `ReceiptResult.swift` and `ContractTests`, with made-up values only.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 3. Item rule. A new rule under `Sources/ReceiptReader/Rules/` finds rows above the total that end in a price, takes the left text as the name, and skips the total, subtotal, tax and change rows. Rule tests use made-up values only (swept against the private labels, as in decisions 2026-12-06). Synthetic receipts get item expectations, so `swift test` covers items in CI.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 4. Item score. `receipt-score` reads `expected-items.json` when it is in `--dir` and prints `items: X/Y`: an item counts when its price matches exactly and its name passes the loose name match in `FieldMatch`. Extra items the reader invents are printed as `extra: N`. Add `--items-floor N`: FAIL when X < N. With no `expected-items.json`, the item line is skipped and the old output is unchanged.
  SKILLS: .agents/skills/write-swift/SKILL.md
- [x] 5. Set the items floor. Run the score on the private set; the X from that run becomes the items floor. Update the CLAUDE.md score-floor line to `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 --items-floor <X>`.

## Done when
- [x] The four-field floor still passes.
  CHECK: swift run receipt-score --dir ~/ReceiptPhotos --floor 108
  EXPECT: PASS, 108/120 or more
  OUTPUT (lead, 2026-12-07): `score: 108/120 (90%)`, `PASS`
- [x] The item score prints and passes its own floor.
  CHECK: swift run receipt-score --dir ~/ReceiptPhotos --floor 108 --items-floor 99
  EXPECT: an `items: X/Y` line and PASS
  OUTPUT (lead, 2026-12-07): `score: 108/120 (90%)`, `items: 99/107`, `extra: 28`, `PASS`
- [x] Tests pass.
  CHECK: swift test
  EXPECT: all tests pass, items tests included
  OUTPUT (step 4 critic; the floor hook stops the lead running test suites; step 5 changed only CLAUDE.md): `Test run with 72 tests in 14 suites passed`
- [x] `docs/contract.md` shows schemaVersion 2 and the `lineItems` item shape.
  OUTPUT (lead): `grep -c '"schemaVersion":2' docs/contract.md` gives 1; the example and rules line show `{"name", "price", "confidence"}`
- [x] No private data in the repo: `git ls-files` has no `expected-items.json`, no `wr-*` image, and no item text from the private labels.
  OUTPUT (lead): `git ls-files | grep -c expected-items.json` gives 0; tracked wr-*/jpeg/heic outside .agents gives 0; privacy sweep over the branch diff after step 4 gives 0 for every kind (step 5 changed only CLAUDE.md)

## Out of scope
- Quantity and unit price per item.
- Any QuickInvoice change (its own round: "QuickInvoice v2 dependency").
- Payment method; the Android port.
- Raising the 108 floor.

## Close-out
When every "Done when" box passes: move this file to `specs/done/`, close its issue (the card moves to Done), add a line to `decisions.md`, rewrite `STATUS.md`.

# Status

_Rewrite this file at the end of every session. Don't append._

**Updated:** 2026-12-07

## Now
No active spec. `line-items` (issue #18) is built and shipping as sprint-5: the reader fills `lineItems` with `{name, price, confidence}` per item, schemaVersion 2 (`docs/contract.md`, `schema/receipt.v2.schema.json`). QuickInvoice is not changed yet. The repo is public (MIT). `test` (workflow `swift-test`, `swift test` on macos-26) is a required check on `main`; 72 tests. The private set (30 WildReceipt receipts in `~/ReceiptPhotos/`, never in the repo) scores 108/120 (90%) on the four fields and 99/107 on items, with 28 invented (`extra`) items, guarded locally by `swift run receipt-score --dir ~/ReceiptPhotos --floor 108 --items-floor 99`. The item answer key `~/ReceiptPhotos/expected-items.json` is local only. Synthetic 20/20.

## Next
1. Choose the next round. Candidates: QuickInvoice v2 dependency (read `lineItems` in QuickInvoice), cutting `extra` items (28), or margin over the 108 floor.

## Open questions
- 28 invented items: no floor on `extra` yet; the worst receipts are wr-008 (5) and wr-016 (4).
- The answer key leaves 29 names and 11 prices unpaired (worst: wr-030, wr-003); those items are not scored.
- Both floors sit exactly at the measured score: one lost field or item fails.
- WildReceipt has no stated license: never commit its images, labels or item text. Any new test value is swept against the private labels.
- Any new test that calls Vision or CoreText goes under the `VisionTests` serialized parent.
- The floor hook reads approvals and ticks from the main folder's `specs/active/` copy, and lets critics run CHECK lines only byte for byte.

## Time-sensitive
Nothing within a week.

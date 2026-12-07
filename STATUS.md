# Status

_Rewrite this file at the end of every session. Don't append._

**Updated:** 2026-12-06

## Now
Active spec: `specs/active/line-items.md` (issue #18, card in Next), drafted from a war room, not started. The reader will fill the existing `lineItems` slot with `{name, price, confidence}` per item (schemaVersion 2), because QuickInvoice needs name and price per item. QuickInvoice itself is not changed in this round. The repo is public (MIT). `test` (workflow `swift-test`, `swift test` on macos-26) is a required check on `main`. The private set (30 WildReceipt receipts in `~/ReceiptPhotos/`, never in the repo) scores 108/120 (90%), guarded locally by `swift run receipt-score --dir ~/ReceiptPhotos --floor 108`. Synthetic 20/20.

## Next
1. Build `line-items` with `/orchestrate`. Step 1 builds the item answer key `~/ReceiptPhotos/expected-items.json` from the raw WildReceipt labels (classes 11 and 15), then stops for Bryan's yes on the per-receipt counts.

## Open questions
- Row pairing of names and prices in the raw labels may miss on tilted or two-column receipts; step 1's unpaired-box report shows how often.
- Still no margin at 90%; one lost field fails the 108 floor. Tilt is ruled out for wr-014; wr-002 has no general fix.
- WildReceipt has no stated license: never commit its images, labels or item text.
- Any new test that calls Vision or CoreText goes under the `VisionTests` serialized parent.
- The floor hook will not spawn a shipper while a "confirm CI on the PR" step is open.

## Time-sensitive
Nothing within a week.

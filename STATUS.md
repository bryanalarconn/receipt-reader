# Status

_Rewrite this file at the end of every session. Don't append._

**Updated:** 2026-12-06

## Now
The repo is public (https://github.com/bryanalarconn/receipt-reader, MIT). No spec is active. `per-region-tilt` closed after its look-only step: wr-027's tilt is steady down the page, so a per-region slope has nothing to correct and cannot buy wr-014's total; no code changed. The private set (30 WildReceipt receipts in `~/ReceiptPhotos/`, never in the repo) still scores 108/120 (90%), guarded by `swift run receipt-score --dir ~/ReceiptPhotos --floor 108` before any change under `Sources/ReceiptReader/Rules/` or `TextLayer/` lands. 51 tests pass; synthetic 20/20.

## Next
1. Optional: GitHub CI running `swift test` (free now the repo is public; it cannot run the score floor).
2. Later rounds: line items, payment method, Android port, QuickInvoice v2 dependency.

## Open questions
- Still no margin at 90%; the floor stops regressions but one lost field fails it. Tilt is ruled out as the route for wr-014 (page-wide and per-region); wr-002 has no general fix.
- The 1.8x taller-line vendor rule was set on two receipts.
- WildReceipt has no stated license: never commit or redistribute its images or labels. Public repo makes this stricter, not looser.
- Any new test that calls Vision or CoreText goes under the `VisionTests` serialized parent.

## Time-sensitive
Nothing within a week.

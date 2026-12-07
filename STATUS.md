# Status

_Rewrite this file at the end of every session. Don't append._

**Updated:** 2026-12-06

## Now
Spec `v1-hardening` is done (`specs/done/`, issue #7). The private set (30 WildReceipt receipts in `~/ReceiptPhotos/`) still scores 108/120 (90%), now guarded: `swift run receipt-score --dir ~/ReceiptPhotos --floor 108` must PASS before any change under `Sources/ReceiptReader/Rules/` or `TextLayer/` lands (CLAUDE.md, Rules). Four edge cases fixed with tests: percent-discount rows, negative amounts, zero BALANCE, before-tax lines. 51 tests pass; synthetic 20/20.

## Next
1. Bryan: decide whether to make the repo public. The history sweep (look-only) found 95 hits, all read as chance matches: common dictionary words and amounts in text written before the private set existed. No store names, dates or images in any commit.
2. Optional margin work: wr-014 tilt fix needs a per-region slope (a page-wide slope traded wr-014 for wr-027). wr-002 has no general fix.
3. Later rounds: line items, payment method, Android port, QuickInvoice v2 dependency. GitHub CI if the repo goes public.

## Open questions
- Still no margin at 90%; the floor stops regressions but one lost field fails it.
- The 1.8x taller-line vendor rule was set on two receipts.
- WildReceipt has no stated license: never commit or redistribute its images or labels.
- Any new test that calls Vision or CoreText goes under the `VisionTests` serialized parent.

## Time-sensitive
Nothing within a week.

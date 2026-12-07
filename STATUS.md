# Status

_Rewrite this file at the end of every session. Don't append._

**Updated:** 2026-12-06

## Now
The repo is public (https://github.com/bryanalarconn/receipt-reader, MIT). No spec is active. `swift-test-ci` is done: the GitHub Actions workflow `swift-test` (job `test`) runs `swift test` on a macos-26 runner for every pull request and every push to `main`. Its first run passed on Swift 6.3.3 (51 tests, about 50s). Since 2026-12-06 `test` is a required check on `main` (branch protection, pinned to GitHub Actions; branch need not be up to date; no required reviews; admins can bypass; force pushes and deleting `main` blocked). It cannot run the score floor. The private set (30 WildReceipt receipts in `~/ReceiptPhotos/`, never in the repo) still scores 108/120 (90%), guarded locally by `swift run receipt-score --dir ~/ReceiptPhotos --floor 108` before any change under `Sources/ReceiptReader/Rules/` or `TextLayer/` lands. Synthetic 20/20.

## Next
1. Later rounds: line items, payment method, Android port, QuickInvoice v2 dependency. Bryan picks which.

## Open questions
- Still no margin at 90%; the floor stops regressions but one lost field fails it. Tilt is ruled out as the route for wr-014 (page-wide and per-region); wr-002 has no general fix.
- The 1.8x taller-line vendor rule was set on two receipts.
- WildReceipt has no stated license: never commit or redistribute its images or labels. Public repo makes this stricter, not looser.
- Every PR, records-only ones too, now waits about 50s for the `test` check before it can merge.
- Any new test that calls Vision or CoreText goes under the `VisionTests` serialized parent.
- The floor hook will not spawn a shipper while a "confirm CI on the PR" step is open, so such a step is done by a builder (push and open the PR) and graded by a critic first.

## Time-sensitive
Nothing within a week.

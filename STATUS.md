# Status

_Rewrite this file at the end of every session. Don't append._

**Updated:** 2026-12-06

## Now
Spec `specs/active/v1-photo-to-fields.md` (issue #1): steps 1-5 built and shipped (PR from `feat/v1-photo-to-fields`, no "Closes #1"). Synthetic set scores 20/20; 30 tests pass. It is a Swift package (library + Mac command-line tools), not an app.

## Next
1. Bryan (step 6): photograph ~30 of his own receipts into `~/ReceiptPhotos/`, run `swift run receipt-label`, then correct the draft `expected.json` by hand.
2. Step 7: tune the rules until `swift run receipt-score --dir ~/ReceiptPhotos` passes 90%. Fresh chat, `/orchestrate`.

## Open questions
- The `swift test` hang in step 5 was fixed by serializing Vision calls but never reproduced. If a test run stalls at 0% CPU again, look there first.

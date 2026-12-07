# Status

_Rewrite this file at the end of every session. Don't append._

**Updated:** 2026-12-06

## Now
Spec `specs/active/v1-photo-to-fields.md` (issue #1): steps 1-5 shipped in PR #3 (release `sprint-1`). Step 6 done with a public set instead of Bryan's own photos: 30 US receipts from WildReceipt sit in `~/ReceiptPhotos/` (`wr-001.jpeg`..`wr-030.jpeg`) with a hand-checked `expected.json`. It is a Swift package (library + Mac command-line tools), not an app.

## Next
1. Step 7, fresh chat, `/orchestrate`: tune the rules until `swift run receipt-score --dir ~/ReceiptPhotos` passes 90%. Synthetic set stays 100%.
2. Then close out the spec (move to `specs/done/`, close issue #1).

## Open questions
- WildReceipt has no stated license ("N/A" in MMOCR). Fine for private local testing; never commit or redistribute its images or labels.
- Labels: vendor is the printed store name (scorer accepts a read that contains it); tax line printed = its value, `0.00` included, no tax line = `null`; total = last printed total line, tip below it not added.
- Any new test that calls Vision or CoreText must go under the `VisionTests` serialized parent, or `swift test` can hang at 0% CPU.
- Many parallel `read` calls from library callers could hit the same thread-pool starvation; watch for it in step 7.

## Time-sensitive
Nothing within a week.

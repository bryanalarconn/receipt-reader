## sprint-5 — 2026-12-07

Spec: line-items (issue 18). Spec moved to done.
- Contract v2: lineItems is an array of {name, price, confidence}, [] when none are found; schemaVersion 2; new schema/receipt.v2.schema.json (v1 schema kept).
- Item rule: rows above the subtotal or total that end in a price become items. Total, subtotal, tax, change, tip and discount rows are skipped.
- receipt-score: prints items: X/Y and extra: N when expected-items.json is in --dir; new --items-floor N. Output is unchanged with no items file.
- Tests: 72 tests in 14 suites (was 51). Synthetic receipts carry item expectations.
- Private set: 108/120 (90%) on four fields, items 99/107, PASS at --floor 108 --items-floor 99.

## sprint-4 — 2026-12-06

Spec: swift-test-ci (issue 14). Spec moved to done.
- CI: GitHub Actions workflow swift-test (job test) runs swift test on a macos-26 runner for every pull request and every push to main (20-minute timeout, read-only token). First run: Swift 6.3.3, 51 tests in 13 suites passed.
- CI does not run the score floor; the private set stays local and the floor stays 108.

## sprint-3 — 2026-12-06

Spec: v1-hardening (issue 7). Spec moved to done.
- Score floor: receipt-score --floor N. With it, PASS means at least N correct fields. CLAUDE.md rule: changes under the Rules and TextLayer folders run the floor command (floor 108) before landing.
- Fixes: percent-discount rows no longer read as tax; negative amounts read as negative; a zero BALANCE no longer picked as total; before-tax and excl lines no longer picked as tax or total.
- Tests: 51 tests in 13 suites (was 39).
- Private set unchanged: 108/120 (90%) PASS at floor 108.
- Look-only history sweep of the repo; nothing changed in the repo or its history.

## sprint-2 — 2026-12-06

Spec: v1-photo-to-fields, step 7 (v1 rule tuning). Spec moved to done.
- Rules tuned: label and amount pairing across rows, including spaced decimals.
- Tax: label variants and rate rows.
- Total: tiered total labels, excluding savings, cash and change lines.
- Date: long codes no longer read as dates.
- Vendor: two-line vendor names, and a much-taller top line.
- Private set (Bryan's photos, not published): 90/120 (75%) -> 108/120 (90%) PASS.
- Synthetic set: 20/20 (100%) PASS.
- 39 tests.

## sprint-1 — 2026-12-06

Spec: v1-photo-to-fields, steps 1-5.
- Swift package ReceiptReader (iOS 17+, macOS 14+).
- JSON contract v1 plus schema.
- Vision text layer.
- Rules v1: vendor, date, total and tax, each with a confidence.
- Synthetic set of 5 made-up receipts, and receipt-score: 20/20 (100%) PASS.
- receipt-label draft labeler for a private folder.
- Steps 6-7 (Bryan's photos, tuning to 90%) still open.

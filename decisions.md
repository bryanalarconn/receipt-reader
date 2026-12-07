# Decisions

One line each: date | decision | why
- 2026-12-06 | v1 reads vendor, date, total and tax; lineItems and paymentMethod are null slots in the shape | tax is nearly free next to total; slots keep the contract stable for Android
- 2026-12-06 | Printed phone-photo receipts in (faded or crumpled if readable); handwritten out | covers real contractor receipts without the hardest case
- 2026-12-06 | Vision text plus rules, no trained model in v1 | simplest thing that can hit the score; a model only if rules stall below 90%
- 2026-12-06 | Pass = 90% of fields on ~30 of Bryan's own receipt photos; photos and answers stay in ~/ReceiptPhotos, never in the repo; repo holds synthetic receipts only | measured "good state" without real details in records
- 2026-12-06 | MIT license; repo private until v1 passes, then Bryan decides on public | standard open-source license; no rush to publish
- 2026-12-06 | Money is a decimal string in the JSON; shape changes only with a schemaVersion bump | same bytes on iOS and Android; the shape is the contract
- 2026-12-06 | v1 steps 1-5 shipped (package, contract, Vision text layer, synthetic set + receipt-score, rules v1, receipt-label); synthetic 20/20 | Bryan can label his photos now; issue #1 stays open until the private set passes
- 2026-12-06 | Tests that call Vision or CoreText run one at a time under a `@Suite(.serialized)` parent (`VisionTests`); other tests copy committed PNGs instead of rendering; no lock in the library | parallel tests blocked every Swift cooperative thread in synchronous Vision/CoreText calls and `swift test` hung at 0% CPU (seen in a `sample`); an NSLock made it worse
- 2026-12-06 | CLAUDE.md `Check:` set to `swift test` | package exists now; Bryan's yes at Gate 2
- 2026-12-06 | Done-when "no real photos" check waived for `.agents/skills/performance-profiling/demo/preview.jpg` | Quartermaster gear from the stamp, not a receipt; Bryan's yes at Gate 2
- 2026-12-06 | `total` = the last printed total line; a tip written below it with no new total is not added (refines A1) | wr-023: Bryan kept 12.00
- 2026-12-06 | Step 6 private set = 30 US receipts from the public WildReceipt set, not Bryan's own photos | Bryan's call; quicker, labels come with it; no stated license, so kept local only
- 2026-12-06 | Private-set tax label: printed tax line = its value (`0.00` included), no tax line = `null` | matches what the reader can see on the receipt
- 2026-12-06 | v1 passes: private set 108/120 (90%) with rules only, no trained model; spec `v1-photo-to-fields` done | step 7 tuning reached the line; Bryan's "Approve and ship" at Gate 2
- 2026-12-06 | Rule tests use made-up values only, swept against the private labels (names, name parts, amounts, dates) | two critic REDOs caught copied values; the sweep stays outside the repo
- 2026-12-06 | Hardening spec `v1-hardening`: local score floor (no CI), four edge-case tests, try wr-014 and wr-002 under a keep-only-if-no-regression rule, look-only history sweep | the 90% pass has no margin; protect it first, raise it only with general fixes; check history before any public decision
- 2026-12-06 | v1-hardening done: score floor `--floor 108` guards rule changes; four edge cases fixed with tests; wr-014 tilt fix reverted (traded one miss for another), wr-002 has no general fix; history sweep found only chance matches | protect the 90% pass before more tuning; Bryan's "Approve and ship" at Gate 2
- 2026-12-06 | Repo made public (MIT); personal email left in 9 old commits, no history rewrite | history sweep and a final check found no dataset images, labels or secrets; a rewrite would break old PR links
- 2026-12-06 | Spec `per-region-tilt`: per-region slope for row pairing, target 109/120 with no regression; look-only dump of wr-014/wr-027 first, stop and report if wr-027 tilt is steady | one field of margin over the 108 floor; the page-wide slope traded wr-014 for wr-027
- 2026-12-06 | per-region-tilt closed after step 1 (STOP): per-region tilt ruled out as the route for wr-014; floor stays 108 | wr-027 tilt is steady (spread 0.0000 vs wr-014 0.0202), so a per-region slope has nothing to correct; Bryan: "Yes, close it"
- 2026-12-06 | GitHub Actions `swift-test` runs `swift test` on macos-26 for every PR and push to main; not a required check; score floor stays local at 108 (supersedes v1-hardening's "no CI") | repo is public so macOS minutes are free; CI cannot see the private set; first run green on Swift 6.3.3, 51 tests in 50s; Bryan: "Approve and ship"
- 2026-12-06 | `test` (workflow `swift-test`) made a required check on `main`: pinned to GitHub Actions, not strict, no required reviews, admins not enforced | CI is green and fast (about 50s); blocks merges that break `swift test`; admin bypass kept for emergencies; Bryan: "Make it required"
- 2026-12-06 | Spec `line-items`: `lineItems` = array of {name, price, confidence}, schemaVersion 2; scored on the private set with its own items floor; quantity, unit price and QuickInvoice changes out | QuickInvoice needs name and price per item; WildReceipt labels already mark item and price boxes; Bryan: "Yes, write it"

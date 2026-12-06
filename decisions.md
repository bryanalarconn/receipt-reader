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

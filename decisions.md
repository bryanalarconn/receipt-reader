# Decisions

One line each: date | decision | why
- 2026-12-06 | v1 reads vendor, date, total and tax; lineItems and paymentMethod are null slots in the shape | tax is nearly free next to total; slots keep the contract stable for Android
- 2026-12-06 | Printed phone-photo receipts in (faded or crumpled if readable); handwritten out | covers real contractor receipts without the hardest case
- 2026-12-06 | Vision text plus rules, no trained model in v1 | simplest thing that can hit the score; a model only if rules stall below 90%
- 2026-12-06 | Pass = 90% of fields on ~30 of Bryan's own receipt photos; photos and answers stay in ~/ReceiptPhotos, never in the repo; repo holds synthetic receipts only | measured "good state" without real details in records
- 2026-12-06 | MIT license; repo private until v1 passes, then Bryan decides on public | standard open-source license; no rush to publish
- 2026-12-06 | Money is a decimal string in the JSON; shape changes only with a schemaVersion bump | same bytes on iOS and Android; the shape is the contract

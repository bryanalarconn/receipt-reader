# Journal

The reasoning behind decisions, newest first. `/handoff` adds an entry; `/pickup` reads the top three.

## 2026-12-06 · Stamp and v1 war room
Project stamped from Battle Station (ios loadout, private repo, board 3). The idea: a standalone receipt reader that QuickInvoice v2 can later take as a dependency, with a JSON shape that an Android port can copy. Bryan was unsure about the open questions, so the war room set defaults instead of interviewing: vendor, date, total and tax in v1, with lineItems and paymentMethod as null slots; printed phone-photo receipts in, handwritten out; Vision plus rules, no trained model; 90% of fields on about 30 of his own receipts. One correction during the talk: the expected answers stay private with the photos, not only the photos, because they show where and when he shopped. MIT license, repo private until v1 passes. Spec `v1-photo-to-fields` approved the same day. Open: the `Check:` line in CLAUDE.md is still a placeholder until the package exists.

import Foundation

enum ItemRule {
    /// Rows above the first subtotal or total row that end in a price: the left text is the name.
    static func pick(_ lines: [TextLine]) -> [ReceiptLineItem] {
        let rows = Rows.group(lines)
        func text(_ row: [TextLine]) -> String { row.map(\.text).joined(separator: " ") }
        let cut = rows.firstIndex { row in
            let t = text(row)
            guard row.contains(where: { !Amounts.find(in: $0.text).isEmpty }) else { return false }
            if t.contains(/\bSUB\.?[ -]?TOTAL\b/.ignoresCase()) { return true }
            return TotalRule.totalLabels.contains { p in (try? Regex(p).ignoresCase()).map { t.contains($0) } ?? false }
                && !t.contains(TotalRule.notATotal)
        } ?? rows.count
        let trim = CharacterSet(charactersIn: " $:.*-")
        var items: [ReceiptLineItem] = []
        for (r, row) in rows[..<cut].enumerated() {
            let t = text(row)
            if isTaxRow(t) || isBeforeTaxRow(t) || t.contains(TotalRule.notATotal) { continue }
            let p = row.lastIndex(where: { !Amounts.find(in: $0.text).isEmpty })
            let price = p.flatMap { Amounts.lastMatch(in: row[$0].text) }
            let label = p.map { (row[..<$0].map(\.text) + [String(row[$0].text[..<price!.range.lowerBound])]).joined(separator: " ") } ?? t
            // "Regular Price" / "VIP Price" / "Discount" / "Savings" rows modify the item above; they are never items.
            if label.contains(/(price|discount|savings?)\s*:?[^\p{L}]*$/.ignoresCase()) {
                guard label.contains(/price\s*:?[^\p{L}]*$/.ignoresCase()),
                      let final = price?.amount ?? lenientPrice(t), final >= 0 else { continue }
                let conf = row.map(\.confidence).min()! * RuleStrength.item
                // The item's own line (SKU digits then name) sits up to 3 rows above, before any other price row.
                let above = rows[max(0, r - 3)..<r].reversed().prefix { !$0.contains { !Amounts.find(in: $0.text).isEmpty } }
                if let skuRow = above.last(where: { text($0).contains(/^\d{6,}\s+\p{L}{2,}/) }) {
                    let name = text(skuRow).replacing(/^\d+/, with: "").replacing(/[^\x00-\x7F]+$/, with: "")  // shortcut: OCR junk glyphs at the end are non-ASCII; real accented names there get cut
                        .trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
                    items.append(ReceiptLineItem(name: name, price: MoneyString.format(final), confidence: min(conf, skuRow.map(\.confidence).min()! * RuleStrength.item)))
                } else if let last = items.popLast() {
                    items.append(ReceiptLineItem(name: last.name, price: MoneyString.format(final), confidence: min(conf, last.confidence)))
                }
                continue
            }
            guard let p, let price, price.amount >= 0 else { continue }
            let name = label.trimmingCharacters(in: trim)
            guard name.filter(\.isLetter).count >= 2 else { continue }
            items.append(ReceiptLineItem(name: name, price: MoneyString.format(price.amount), confidence: row[...p].map(\.confidence).min()! * RuleStrength.item))
        }
        return items
    }

    /// shortcut: a trailing flag letter (the "T" after "$143.95T") is sometimes read as a digit, so "143.951"; drop one trailing digit. Upgrade if real prices lose a digit.
    private static func lenientPrice(_ t: String) -> Decimal? {
        guard let m = t.firstMatch(of: /(\d[\d,]*\.\d{2})\d\D*$/) else { return nil }
        return Decimal(string: String(m.1).replacing(",", with: ""), locale: Locale(identifier: "en_US_POSIX"))
    }
}

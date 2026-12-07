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
        return rows[..<cut].compactMap { row in
            let t = text(row)
            if isTaxRow(t) || isBeforeTaxRow(t) || t.contains(TotalRule.notATotal) { return nil }
            guard let p = row.lastIndex(where: { !Amounts.find(in: $0.text).isEmpty }),
                  let price = Amounts.lastMatch(in: row[p].text), price.amount >= 0 else { return nil }
            let name = (row[..<p].map(\.text) + [String(row[p].text[..<price.range.lowerBound])])
                .joined(separator: " ").trimmingCharacters(in: trim)
            guard name.filter(\.isLetter).count >= 2 else { return nil }
            let confidence = row[...p].map(\.confidence).min()! * RuleStrength.item
            return ReceiptLineItem(name: name, price: MoneyString.format(price.amount), confidence: confidence)
        }
    }
}

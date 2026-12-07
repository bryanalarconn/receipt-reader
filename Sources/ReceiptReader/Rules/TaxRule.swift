import Foundation

func isTaxRow(_ text: String) -> Bool {
    text.contains(/\b(TAXES|TAX\d?|HST|GST|VAT)\b(?!\s*ID\b)/.ignoresCase())
        && !text.contains(/\d\.\d{2}\s*(TAX|HST|GST|VAT)\b/.ignoresCase())              // "49.99 HST" is a price flag
        && !text.contains(/\bSUB\w*\W.{0,8}(TAX|HST|GST|VAT)\b/.ignoresCase())
        && !isBeforeTaxRow(text)
}

/// "TOTAL BEFORE TAX", "PRE-TAX", "EXCL. TAX", "EXCLUDING GST": a total without tax, not the tax and not the total.
func isBeforeTaxRow(_ text: String) -> Bool {
    text.contains(/\b(BEFORE\s+|PRE[\s-]?|EXCL(UDING|\.)?\s*)(TAX|HST|GST|VAT)\b/.ignoresCase())
}

enum TaxRule {
    static func pick(_ lines: [TextLine]) -> Candidate? {
        let rows = Rows.group(lines)
        for row in rows {
            if let hit = Amounts.labeled(row, isTaxRow) { return candidate(hit.amount, hit.line) }
        }
        // No tax label: a "7% - Town" rate row between the subtotal and the total is the tax.
        let isSub: (String) -> Bool = { $0.contains(/\bSUB[ -]?TOTAL\b/.ignoresCase()) }
        guard let sub = rows.firstIndex(where: { $0.contains { isSub($0.text) } }) else { return nil }
        for row in rows[(sub + 1)...] {
            if row.contains(where: { $0.text.contains(/\bTOTAL\b/.ignoresCase()) }) { break }
            let isRate: (String) -> Bool = { $0.contains(/\d\s*%/) }
            let text = row.map(\.text).joined(separator: " ")
            if text.contains(/\b(OFF|DISCOUNT|DISC|SAVE|SAVED|SAVINGS|COUPON|PROMO\w*|MARKDOWN|REBATE)\b/.ignoresCase()) { continue }
            if row.contains(where: { isRate($0.text) }), !row.contains(where: { Amounts.find(in: $0.text).contains { $0 < 0 } }),
               let hit = Amounts.labeled(row, isRate) {
                return candidate(hit.amount, hit.line)
            }
        }
        return nil
    }

    private static func candidate(_ amount: Decimal, _ line: TextLine) -> Candidate {
        Candidate(value: MoneyString.format(amount), confidence: line.confidence * RuleStrength.labeled)
    }
}

import Foundation

func isTaxRow(_ text: String) -> Bool {
    text.contains(/\b(TAXES|TAX\d?|HST|GST|VAT)\b(?!\s*ID\b)/.ignoresCase())
        && !text.contains(/\d\.\d{2}\s*(TAX|HST|GST|VAT)\b/.ignoresCase())              // "49.99 HST" is a price flag
        && !text.contains(/\b(SUB\w*\W.{0,8}|BEFORE\s+|PRE\W?|EXCL\w*\s+)(TAX|HST|GST|VAT)\b/.ignoresCase())  // total before tax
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
            if row.contains(where: { $0.text.contains(/\d\s*%/) }), let hit = Amounts.labeled(row, { $0.contains(/\d\s*%/) }) {
                return candidate(hit.amount, hit.line)
            }
        }
        return nil
    }

    private static func candidate(_ amount: Decimal, _ line: TextLine) -> Candidate {
        Candidate(value: MoneyString.format(amount), confidence: line.confidence * RuleStrength.labeled)
    }
}

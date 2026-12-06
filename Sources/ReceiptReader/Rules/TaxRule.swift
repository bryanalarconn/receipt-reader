func isTaxRow(_ text: String) -> Bool {
    text.contains(/\b(TAX|HST|GST|VAT)\b(?!\s*ID\b)/.ignoresCase())
}

enum TaxRule {
    static func pick(_ lines: [TextLine]) -> Candidate? {
        for row in Rows.group(lines) {
            if let hit = Amounts.labeled(row, isTaxRow) {
                return Candidate(value: MoneyString.format(hit.amount), confidence: hit.line.confidence * RuleStrength.labeled)
            }
        }
        return nil
    }
}

import Foundation

enum TotalRule {
    /// Rows that hold a payment, a count or a saving rather than the amount owed.
    static var notATotal: Regex<(Substring, Substring)> { /\b(SAVED|SAVINGS?|SAVING|ITEMS?|COUNT|CHANGE|CASH|TENDER\w*|PAYMENT|TIP|GRATUITY|DISCOUNT)\b/.ignoresCase() }

    /// A plain TOTAL, then AMOUNT DUE / BALANCE.
    static let totalLabels = ["\\bTOTAL\\b", "\\b(AMOUNT DUE|BALANCE)\\b"]

    static func pick(_ lines: [TextLine]) -> Candidate? {
        let rows = Rows.group(lines)
        var hit: (amount: Decimal, line: TextLine)?, zero: (amount: Decimal, line: TextLine)?
        // A plain TOTAL beats AMOUNT DUE / BALANCE, which read zero after the payment.
        for pattern in totalLabels where hit == nil {
            guard let word = try? Regex(pattern).ignoresCase() else { continue }
            for row in rows.reversed() {
                let text = row.map(\.text).joined(separator: " ")
                if text.contains(/\bSUB\.?[ -]?TOTAL\b/.ignoresCase()) || isTaxRow(text) || isBeforeTaxRow(text) { continue }
                guard let found = Amounts.labeled(row, { $0.contains(word) && !$0.contains(notATotal) }) else { continue }
                // A zero AMOUNT DUE / BALANCE is the post-payment line: keep looking up the page.
                if found.amount == 0, pattern != totalLabels[0] { zero = zero ?? found; continue }
                hit = found
                break
            }
        }
        if let hit {
            return Candidate(value: MoneyString.format(hit.amount), confidence: hit.line.confidence * RuleStrength.labeled)
        }
        var best: (amount: Decimal, line: TextLine)?
        for line in lines where line.box.y + line.box.height / 2 >= 0.5 {
            for a in Amounts.find(in: line.text) where a >= 0 && (best == nil || a > best!.amount) { best = (a, line) }
        }
        if let best { return Candidate(value: MoneyString.format(best.amount), confidence: best.line.confidence * RuleStrength.fallback) }
        return zero.map { Candidate(value: MoneyString.format($0.amount), confidence: $0.line.confidence * RuleStrength.labeled) }
    }
}

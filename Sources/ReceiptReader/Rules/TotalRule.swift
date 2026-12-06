import Foundation

enum TotalRule {
    static func pick(_ lines: [TextLine]) -> Candidate? {
        let rows = Rows.group(lines)
        let hit = rows.reversed().lazy.compactMap { row -> (amount: Decimal, line: TextLine)? in
            let text = row.map(\.text).joined(separator: " ")
            guard !text.contains(/\bSUB[ -]?TOTAL\b/.ignoresCase()), !isTaxRow(text) else { return nil }
            return Amounts.labeled(row) { $0.contains(/\b(TOTAL|AMOUNT DUE|BALANCE)\b/.ignoresCase()) }
        }.first
        if let hit {
            return Candidate(value: MoneyString.format(hit.amount), confidence: hit.line.confidence * RuleStrength.labeled)
        }
        var best: (amount: Decimal, line: TextLine)?
        for line in lines where line.box.y + line.box.height / 2 >= 0.5 {
            for a in Amounts.find(in: line.text) where best == nil || a > best!.amount { best = (a, line) }
        }
        return best.map { Candidate(value: MoneyString.format($0.amount), confidence: $0.line.confidence * RuleStrength.fallback) }
    }
}

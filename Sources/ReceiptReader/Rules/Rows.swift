enum Rows {
    /// Groups lines that share a row (center within half the smaller height), left to right.
    /// A row holding only amounts is moved onto the label-only row it sits beside (tilted photos split them).
    static func group(_ lines: [TextLine]) -> [[TextLine]] {
        func midY(_ l: TextLine) -> Double { l.box.y + l.box.height / 2 }
        var rows: [[TextLine]] = []
        for line in lines.sorted(by: { midY($0) < midY($1) }) {
            if let first = rows.last?.first,
               abs(midY(first) - midY(line)) < min(first.box.height, line.box.height) / 2 {
                rows[rows.count - 1].append(line)
            } else {
                rows.append([line])
            }
        }
        return pairOrphans(rows.map { $0.sorted { $0.box.x < $1.box.x } })
    }

    private static func pairOrphans(_ rows: [[TextLine]]) -> [[TextLine]] {
        func midY(_ l: TextLine) -> Double { l.box.y + l.box.height / 2 }
        func hasAmount(_ l: TextLine) -> Bool { !Amounts.find(in: l.text).isEmpty }
        let orphans = rows.indices.filter { rows[$0].allSatisfy(hasAmount) }
        let lonely = rows.indices.filter { i in
            !rows[i].contains(where: hasAmount) && rows[i].contains { $0.text.filter(\.isLetter).count >= 2 }
        }
        // cost of putting orphan o on lonely row l: vertical gap, or nil when it is not beside the label.
        func cost(_ l: Int, _ o: Int) -> Double? {
            let label = rows[l].last!, amount = rows[o].first!
            let dy = abs(midY(label) - midY(amount))
            return amount.box.x > label.box.x + label.box.width / 2 && dy <= max(label.box.height, amount.box.height) ? dy : nil
        }
        // Order-preserving matching that maximizes pairs, then minimizes the gaps (a bonus of 1 per pair).
        var best = Array(repeating: Array(repeating: 0.0, count: orphans.count + 1), count: lonely.count + 1)
        for i in lonely.indices {
            for j in orphans.indices {
                best[i + 1][j + 1] = min(best[i][j + 1], best[i + 1][j])
                if let c = cost(lonely[i], orphans[j]) { best[i + 1][j + 1] = min(best[i + 1][j + 1], best[i][j] + c - 1) }
            }
        }
        var merged = rows, moved = Set<Int>()
        var i = lonely.count, j = orphans.count
        while i > 0, j > 0 {
            if let c = cost(lonely[i - 1], orphans[j - 1]), best[i][j] == best[i - 1][j - 1] + c - 1 {
                merged[lonely[i - 1]] += rows[orphans[j - 1]]
                moved.insert(orphans[j - 1])
                i -= 1; j -= 1
            } else if best[i][j] == best[i - 1][j] { i -= 1 } else { j -= 1 }
        }
        return merged.indices.filter { !moved.contains($0) }.map { merged[$0].sorted { $0.box.x < $1.box.x } }
    }
}

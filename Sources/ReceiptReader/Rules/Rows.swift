enum Rows {
    /// Groups lines that share a row (center within half the smaller height), left to right.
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
        return rows.map { $0.sorted { $0.box.x < $1.box.x } }
    }
}

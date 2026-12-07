import Foundation

enum DateRule {
    private static let months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
    private static let mon = "(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\\.?"

    static func pick(_ lines: [TextLine], today: Date) -> Candidate? {
        for line in lines {
            if let d = dates(in: line.text, today: today).first {
                return Candidate(value: d, confidence: line.confidence * RuleStrength.date)
            }
        }
        return nil
    }

    /// Valid, not-future dates in a line as YYYY-MM-DD, left to right.
    static func dates(in text: String, today: Date) -> [String] {
        var found: [(Int, Int, Int, Int)] = []  // position, y, m, d
        func add(_ s: Substring, _ text: String, _ y: Int, _ m: Int, _ d: Int) {
            found.append((text.distance(from: text.startIndex, to: s.startIndex), y, m, d))
        }
        func year(_ s: Substring) -> Int { s.count == 2 ? 2000 + Int(s)! : Int(s)! }
        func month(_ s: Substring) -> Int { months.firstIndex(of: s.lowercased())! + 1 }

        for m in text.matches(of: /(?:^|[^\d\/-])(\d{1,2})[\/-](\d{1,2})[\/-](\d{4}|\d{2})(?!\d|[\/-]\d)/) {
            add(m.1, text, year(m.3), Int(m.1)!, Int(m.2)!)
        }
        for m in text.matches(of: /(?:^|\D)(\d{4})-(\d{2})-(\d{2})(?!\d)/) {
            add(m.1, text, Int(m.1)!, Int(m.2)!, Int(m.3)!)
        }
        if let re = try? Regex("(?:^|[^A-Za-z])\(mon)\\s+(\\d{1,2}),?\\s+(\\d{4})(?!\\d)").ignoresCase() {
            for m in text.matches(of: re) {
                add(m.output[1].substring!, text, Int(m.output[3].substring!)!, month(m.output[1].substring!), Int(m.output[2].substring!)!)
            }
        }
        // Day-first with a month name is unambiguous, so it is allowed too.
        if let re = try? Regex("(?:^|\\D)(\\d{1,2})\\s+\(mon)\\s+(\\d{4})(?!\\d)").ignoresCase() {
            for m in text.matches(of: re) {
                add(m.output[1].substring!, text, Int(m.output[3].substring!)!, month(m.output[2].substring!), Int(m.output[1].substring!)!)
            }
        }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let t = cal.dateComponents([.year, .month, .day], from: today)
        let now = t.year! * 10000 + t.month! * 100 + t.day!
        return found.sorted { $0.0 < $1.0 }.compactMap { _, y, m, d in
            guard let date = cal.date(from: DateComponents(year: y, month: m, day: d)),
                  cal.dateComponents([.year, .month, .day], from: date) == DateComponents(year: y, month: m, day: d),
                  y * 10000 + m * 100 + d <= now else { return nil }
            return String(format: "%04d-%02d-%02d", y, m, d)
        }
    }
}

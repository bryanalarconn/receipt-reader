import Foundation

enum VendorRule {
    static func pick(_ lines: [TextLine]) -> Candidate? {
        let rows = Rows.group(lines)
        let found = rows.enumerated().flatMap { i, row in row.filter { (i < 3 || $0.box.y < 0.3) && isVendor($0) }.map { (i, $0) } }
        guard var (i, line) = found.first else { return nil }
        // A clearly taller (logo-size) name at the very top beats a small stray line above it.
        if let big = found.first(where: { $0.1.box.y < 0.15 && $0.1.box.height >= 1.8 * line.box.height }) { (i, line) = big }
        var name = line.text.trimmingCharacters(in: .whitespaces)
        if i + 1 < rows.count, rows[i + 1].count == 1, isSecondHalf(rows[i + 1][0], of: line) {
            name += " " + rows[i + 1][0].text.trimmingCharacters(in: .whitespaces)
        }
        return Candidate(value: name, confidence: line.confidence * RuleStrength.vendor)
    }

    /// A short name line stacked right under a short name line of the same size ("Copper Kettle" / "Diner").
    private static func isSecondHalf(_ next: TextLine, of line: TextLine) -> Bool {
        func shortWords(_ t: String) -> Bool { t.split(separator: " ").count <= 2 && t.allSatisfy { $0.isLetter || $0 == " " } }
        let a = line.box, b = next.box
        return isVendor(next) && shortWords(line.text) && shortWords(next.text)
            && min(a.height, b.height) / max(a.height, b.height) >= 0.7
            && b.y - (a.y + a.height) < a.height / 2
            && abs((a.x + a.width / 2) - (b.x + b.width / 2)) < 0.1
    }

    private static func isVendor(_ line: TextLine) -> Bool {
        let t = line.text
        let letters = t.filter(\.isLetter).count, digits = t.filter(\.isNumber).count
        return letters >= 3 && line.confidence >= 0.5 && digits <= letters
            && !t.contains(/^\s*\d+\s/)                                   // house number
            && !t.contains(/,\s*[A-Z]{2}\s+\d{5}/)                         // City, ST 12345
            && !t.contains(/\(?\d{3}\)?[-.\s]\d{3}[-.\s]\d{4}/)            // phone
            && !t.contains(/(https?:|www\.|@|\.(com|net|org)\b)/.ignoresCase())
            && DateRule.dates(in: t, today: .distantFuture).isEmpty
    }
}

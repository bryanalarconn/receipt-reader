import Foundation

enum VendorRule {
    static func pick(_ lines: [TextLine]) -> Candidate? {
        let rows = Rows.group(lines)
        for (i, row) in rows.enumerated() {
            for line in row where (i < 3 || line.box.y < 0.3) && isVendor(line) {
                return Candidate(value: line.text.trimmingCharacters(in: .whitespaces), confidence: line.confidence * RuleStrength.vendor)
            }
        }
        return nil
    }

    private static func isVendor(_ line: TextLine) -> Bool {
        let t = line.text
        let letters = t.filter(\.isLetter).count, digits = t.filter(\.isNumber).count
        return letters >= 3 && line.confidence >= 0.5 && digits <= letters
            && !t.contains(/^\s*\d+\s/)                                   // street number
            && !t.contains(/,\s*[A-Z]{2}\s+\d{5}/)                         // City, ST 12345
            && !t.contains(/\(?\d{3}\)?[-.\s]\d{3}[-.\s]\d{4}/)            // phone
            && !t.contains(/(https?:|www\.|@|\.(com|net|org)\b)/.ignoresCase())
            && DateRule.dates(in: t, today: .distantFuture).isEmpty
    }
}

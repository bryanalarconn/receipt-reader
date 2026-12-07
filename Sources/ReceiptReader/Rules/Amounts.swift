import Foundation

enum Amounts {
    /// "$1,234.56" -> 1234.56. A "-" before it makes it a discount, not an amount. Two-decimal amounts only, so "3.499" is not one. OCR sometimes leaves a space: "73. 52".
    static func find(in text: String) -> [Decimal] {
        text.matches(of: /(?:^|[^\d.\-])\$?(\d[\d,]*\.\s?\d{2})(?!\d)(?!\s*%)/).compactMap {
            Decimal(string: String($0.output.1).replacing(",", with: "").replacing(" ", with: ""), locale: Locale(identifier: "en_US_POSIX"))
        }
    }

    /// The amount on the row's label line, else on a line to its right. Last amount on a line wins.
    static func labeled(_ row: [TextLine], _ isLabel: (String) -> Bool) -> (amount: Decimal, line: TextLine)? {
        guard let i = row.firstIndex(where: { isLabel($0.text) }) else { return nil }
        for line in row[i...] {
            if let a = find(in: line.text).last { return (a, line) }
        }
        return nil
    }
}

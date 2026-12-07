import Foundation

enum Amounts {
    /// "$1,234.56" -> 1234.56. Negative as "-2.00", "-$2.00", "$-2.00", "2.00-" or "(2.00)". A "-" glued to a letter or digit before it is a hyphen, so "12-3.45" has no amount. Two-decimal amounts only, so "3.499" is not one. OCR sometimes leaves a space: "73. 52".
    static func find(in text: String) -> [Decimal] {
        text.matches(of: /(^|[^\d.\-])(-?\$?-?)(\d[\d,]*\.\s?\d{2})(?!\d)(?!\s*%)(\)|-(?!\d))?/).compactMap { m in
            let (_, before, lead, digits, tail) = m.output
            if lead.first == "-", before.last?.isLetter == true { return nil }
            guard let value = Decimal(string: String(digits).replacing(",", with: "").replacing(" ", with: ""), locale: Locale(identifier: "en_US_POSIX")) else { return nil }
            let negative = lead.contains("-") || tail == "-" || (tail == ")" && before == "(")
            return negative ? -value : value
        }
    }

    /// The last amount in the text with its place (sign and "$" included), signed like `find`.
    static func lastMatch(in text: String) -> (amount: Decimal, range: Range<String.Index>)? {
        for m in text.matches(of: /(^|[^\d.\-])(-?\$?-?)(\d[\d,]*\.\s?\d{2})(?!\d)(?!\s*%)(\)|-(?!\d))?/).reversed() {
            let (_, before, lead, digits, tail) = m.output
            if lead.first == "-", before.last?.isLetter == true { continue }
            guard let value = Decimal(string: String(digits).replacing(",", with: "").replacing(" ", with: ""), locale: Locale(identifier: "en_US_POSIX")) else { continue }
            let negative = lead.contains("-") || tail == "-" || (tail == ")" && before == "(")
            return (negative ? -value : value, lead.startIndex..<digits.endIndex)
        }
        return nil
    }

    /// The amount on the row's label line, else on a line to its right. Last non-negative amount on a line wins.
    static func labeled(_ row: [TextLine], _ isLabel: (String) -> Bool) -> (amount: Decimal, line: TextLine)? {
        guard let i = row.firstIndex(where: { isLabel($0.text) }) else { return nil }
        for line in row[i...] {
            if let a = find(in: line.text).last(where: { $0 >= 0 }) { return (a, line) }
        }
        return nil
    }
}

import Foundation

enum MoneyString {
    /// "12.34": two decimals, "." separator, no grouping, rounded half-up, locale-free.
    static func format(_ amount: Decimal) -> String {
        var input = amount
        var rounded = Decimal()
        NSDecimalRound(&rounded, &input, 2, .plain)
        let negative = rounded < 0
        let cents = NSDecimalNumber(decimal: abs(rounded) * 100).int64Value
        let text = "\(cents / 100)." + (cents % 100 < 10 ? "0" : "") + "\(cents % 100)"
        return negative ? "-" + text : text
    }
}

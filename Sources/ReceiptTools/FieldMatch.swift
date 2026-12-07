import Foundation

public enum FieldMatch {
    public static func money(expected: String?, got: String?) -> Bool {
        guard let expected, let got else { return expected == nil && got == nil }
        guard let a = Decimal(string: expected, locale: Locale(identifier: "en_US_POSIX")),
              let b = Decimal(string: got, locale: Locale(identifier: "en_US_POSIX")) else { return false }
        return a == b
    }

    public static func date(expected: String?, got: String?) -> Bool { expected == got }

    public static func vendor(expected: String?, got: String?) -> Bool {
        guard let expected, let got else { return expected == nil && got == nil }
        let e = normalize(expected), g = normalize(got)
        return e == g || g.contains(e)
    }

    /// Like `vendor`, with spaces ignored: raw boxes often run the words together.
    public static func itemName(expected: String, got: String) -> Bool {
        let e = normalize(expected).filter { $0 != " " }, g = normalize(got).filter { $0 != " " }
        return !e.isEmpty && g.contains(e)
    }

    private static func normalize(_ s: String) -> String {
        let kept = s.lowercased().filter { $0.isLetter || $0.isNumber || $0 == " " }
        return kept.split(separator: " ").joined(separator: " ")
    }
}

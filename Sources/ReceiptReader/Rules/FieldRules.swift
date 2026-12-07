import Foundation

enum FieldRules {
    static func extract(from lines: [TextLine], today: Date) -> ReceiptResult {
        func field(_ c: Candidate?) -> ReceiptField { c.map { ReceiptField(value: $0.value, confidence: $0.confidence) } ?? .missing }
        return ReceiptResult(
            vendor: field(VendorRule.pick(lines)), date: field(DateRule.pick(lines, today: today)),
            total: field(TotalRule.pick(lines)), tax: field(TaxRule.pick(lines)),
            lineItems: ItemRule.pick(lines))
    }
}

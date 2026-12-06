import Testing
@testable import ReceiptReader

struct TaxRuleTests {
    @Test(arguments: ["TAX", "HST", "GST", "VAT"])
    func labels(label: String) {
        #expect(TaxRule.pick(PlainText.lines(["Store", "\(label)|1.40", "TOTAL|9.00"]))?.value == "1.40")
    }

    @Test(arguments: [["Store", "TAXABLE|10.00", "TOTAL|9.00"], ["Store", "TAX ID|123.45"], ["Store", "TOTAL|9.00"]])
    func missing(rows: [String]) {
        #expect(TaxRule.pick(PlainText.lines(rows)) == nil)
    }
}

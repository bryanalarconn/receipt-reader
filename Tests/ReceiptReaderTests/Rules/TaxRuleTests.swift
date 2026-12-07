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

    @Test(arguments: [
        (["Store", "TAXES:|$0.00", "TOTAL|9.00"], "0.00"),
        (["Store", "Subtotal|9.00", "Total Taxes|$0.37", "Grand Total|9.37"], "0.37"),
        (["Store", "TAX2|$1.72", "CR CARD|$38.46"], "1.72"),
        (["Store", "Sales Tax 8.25%|1.28", "TOTAL|9.00"], "1.28"),
        (["Store", "Item 27.45 HST", "HST|0.77", "TOTAL|4.88"], "0.77"),
        (["Store", "Sub w/Tax:|31.48", "Total:|31.48", "Tax:|2.36"], "2.36"),
        (["Store", "Subtotal|8.14", "7.0% - Town|0.57", "Total Due|8.71"], "0.57"),
    ])
    func variants(rows: [String], expected: String) {
        #expect(TaxRule.pick(PlainText.lines(rows))?.value == expected)
    }

    @Test(arguments: [
        ["Store", "Subtotal|20.00", "10% off|2.00", "Total|18.00"],
        ["Store", "Subtotal|20.00", "Discount 15%|3.00", "Total|17.00"],
        ["Store", "Subtotal|20.00", "10% Coupon|-2.00", "Total|18.00"],
    ])
    func percentDiscountIsNotTax(rows: [String]) {
        #expect(TaxRule.pick(PlainText.lines(rows)) == nil)
    }

    @Test func taxLabelStillWinsOverPercentOff() {
        #expect(TaxRule.pick(PlainText.lines(["Store", "Subtotal|20.00", "10% off|2.00", "TAX|1.44", "Total|19.44"]))?.value == "1.44")
    }

    @Test(arguments: ["TOTAL BEFORE TAX", "PRE-TAX TOTAL", "PRETAX", "PRE TAX", "TOTAL EXCL TAX", "EXCL. TAX", "TOTAL EXCLUDING GST"])
    func beforeTaxIsNotTax(label: String) {
        #expect(TaxRule.pick(PlainText.lines(["Store", "\(label)|18.00", "TOTAL|18.00"])) == nil)
    }

    @Test func realTaxAfterBeforeTaxLine() {
        #expect(TaxRule.pick(PlainText.lines(["Store", "Total before tax|18.00", "Tax|1.49", "Total|19.49"]))?.value == "1.49")
    }
}

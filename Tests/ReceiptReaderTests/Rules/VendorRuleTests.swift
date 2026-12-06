import Testing
@testable import ReceiptReader

struct VendorRuleTests {
    @Test(arguments: ["12 Main Street", "Springfield, IL 62704", "(555) 123-4567", "555-123-4567", "www.example.com", "shop@example.com", "11/14/2026", "Dec 6, 2026"])
    func skipsNonVendor(above: String) {
        #expect(VendorRule.pick(PlainText.lines([above, "Golden Spoon", "TOTAL|5.00"]))?.value == "Golden Spoon")
    }

    @Test func emptyPageIsMissing() { #expect(VendorRule.pick([]) == nil) }

    @Test func confidence() throws {
        let c = try #require(VendorRule.pick(PlainText.lines(["Golden Spoon"], confidence: 0.9)))
        #expect(abs(c.confidence - 0.72) < 1e-9)
    }
}

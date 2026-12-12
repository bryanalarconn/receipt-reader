import Testing
@testable import ReceiptReader

struct VendorRuleTests {
    @Test(arguments: ["12 Oak Avenue", "Springfield, IL 62704", "(555) 123-4567", "555-123-4567", "www.example.com", "shop@example.com", "11/14/2026", "Dec 6, 2026"])
    func skipsNonVendor(above: String) {
        #expect(VendorRule.pick(PlainText.lines([above, "Golden Spoon", "TOTAL|5.00"]))?.value == "Golden Spoon")
    }

    @Test func twoLineNameJoins() {
        let lines = [TextLine(text: "Copper Kettle", box: Box(x: 0.3, y: 0.10, width: 0.3, height: 0.04), confidence: 1),
                     TextLine(text: "Diner", box: Box(x: 0.35, y: 0.14, width: 0.2, height: 0.035), confidence: 1)]
        #expect(VendorRule.pick(lines)?.value == "Copper Kettle Diner")
    }

    @Test func addressLineIsNeverJoined() {
        #expect(VendorRule.pick(PlainText.lines(["Copper Kettle", "Oak Avenue Plaza Annex", "TOTAL|5.00"]))?.value == "Copper Kettle")
    }

    @Test func tallNameBeatsSmallStrayLineAbove() {
        let lines = [TextLine(text: "Gem", box: Box(x: 0.9, y: 0.03, width: 0.07, height: 0.02), confidence: 1),
                     TextLine(text: "Golden Spoon", box: Box(x: 0.3, y: 0.06, width: 0.4, height: 0.04), confidence: 1)]
        #expect(VendorRule.pick(lines)?.value == "Golden Spoon")
    }

    @Test func threeLetterVendorIsKept() {
        #expect(VendorRule.pick(PlainText.lines(["CVS", "PHARMACY", "TOTAL|5.00"]))?.value == "CVS")
    }

    @Test func emptyPageIsMissing() { #expect(VendorRule.pick([]) == nil) }

    @Test func confidence() throws {
        let c = try #require(VendorRule.pick(PlainText.lines(["Golden Spoon"], confidence: 0.9)))
        #expect(abs(c.confidence - 0.72) < 1e-9)
    }
}

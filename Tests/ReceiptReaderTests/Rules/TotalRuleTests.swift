import Testing
@testable import ReceiptReader

struct TotalRuleTests {
    @Test(arguments: [
        (["Store", "TOTAL $12.34"], "12.34"),
        (["Store", "Total|$1,234.56"], "1234.56"),
        (["Store", "SUBTOTAL|10.00", "TOTAL|11.00"], "11.00"),
        (["Store", "SUBTOTAL|10.00", "SUB TOTAL|10.00", "TOTAL TAX|1.00", "TOTAL|11.00"], "11.00"),
        (["Store", "AMOUNT DUE|7.25"], "7.25"),
        (["Store", "BALANCE|9.99"], "9.99"),
        (["Store", "TOTAL|14.50", "TIP|3.50", "TOTAL|18.00"], "18.00"),
        (["Store", "Sub. Total:|9.00", "Total:|9.41"], "9.41"),
        (["Store", "Total|52.64", "Cash|-$52.64", "Amount Due|$0.00"], "52.64"),
        (["Store", "Order Total|14.75", "Gift Card|14.75", "Balance Remaining: $22.25"], "14.75"),
        (["Store", "TOTAL|15.46", "TOTAL SAVED:|$38.20"], "15.46"),
        (["Store", "TOTAL|9.00", "CASH|20.00", "CHANGE|11.00", "TOTAL ITEMS|3.00"], "9.00"),
        (["Store", "Subtotal|41. 07", "Total|47. 29"], "47.29"),
    ])
    func labeled(rows: [String], expected: String) {
        #expect(TotalRule.pick(PlainText.lines(rows))?.value == expected)
    }

    @Test func fallbackLargestBottomAmountWithLowerConfidence() throws {
        let rows = ["Store", "Top 99.00", "a", "b", "Item|5.00", "Item|8.50"]
        let fb = try #require(TotalRule.pick(PlainText.lines(rows)))
        #expect(fb.value == "8.50")
        let labeled = try #require(TotalRule.pick(PlainText.lines(["Store", "TOTAL|8.50"])))
        #expect(fb.confidence < labeled.confidence)
    }

    @Test func confidenceIsVisionTimesStrength() throws {
        let c = try #require(TotalRule.pick(PlainText.lines(["TOTAL|5.00"], confidence: 0.8)))
        #expect(abs(c.confidence - 0.76) < 1e-9)
    }
}

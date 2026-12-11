import Testing
@testable import ReceiptReader

struct ItemRuleTests {
    private func items(_ rows: [String]) -> [String] {
        ItemRule.pick(PlainText.lines(rows)).map { "\($0.name)=\($0.price)" }
    }

    @Test func itemsThenTotals() {
        #expect(items(["Store", "Apple Pie|4.50", "Rye Bread|3.25", "SUBTOTAL|7.75", "TAX|0.62", "TOTAL|8.37"])
                == ["Apple Pie=4.50", "Rye Bread=3.25"])
    }

    @Test func rowsBelowTotalAreNotItems() {
        #expect(items(["Store", "Pen|2.00", "TOTAL|2.00", "CASH|5.00", "CHANGE|3.00"]) == ["Pen=2.00"])
    }

    @Test func tipDiscountAndNegativeRowsAreNotItems() {
        #expect(items(["Store", "Pen|2.00", "TIP|1.00", "Discount|1.00", "Coupon Cola|-1.00", "Gum|1.35", "TOTAL|3.35"]) == ["Pen=2.00", "Gum=1.35"])
    }

    @Test func nameAndPriceInOneLine() {
        #expect(items(["Store", "Pen  2.00", "Gum|1.35", "TOTAL|3.35"]) == ["Pen=2.00", "Gum=1.35"])
    }

    @Test func tooFewLettersIsNotAnItem() {
        #expect(items(["Store", "A|2.00", "12|3.00", "Gum|1.35", "TOTAL|6.50"]) == ["Gum=1.35"])
    }

    @Test func noTotalRowStillGivesItems() { #expect(items(["Store", "Pen|2.00", "Gum|1.35"]) == ["Pen=2.00", "Gum=1.35"]) }

    @Test func priceModifierRowsFoldIntoTheItemAbove() {
        #expect(items(["Store", "7615537205885 Cloud 6", "1000047771 PRLWH", "Regular Price:|$159.95", "VIP Discount:|($16.00)", "VIP Price:|$143.951", "Subtotal|$143.95", "Total|$155.11"])
                == ["Cloud 6=143.95"])
        #expect(items(["Store", "Pen|2.00", "Sale Price|1.50", "TOTAL|1.50"]) == ["Pen=1.50"])
    }

    @Test func noLines() { #expect(ItemRule.pick([]).isEmpty) }

    @Test func confidenceIsSmallerLineTimesStrength() {
        let name = TextLine(text: "Pen", box: Box(x: 0.05, y: 0.2, width: 0.3, height: 0.02), confidence: 0.5)
        let price = TextLine(text: "2.00", box: Box(x: 0.6, y: 0.2, width: 0.3, height: 0.02), confidence: 0.9)
        #expect(ItemRule.pick([name, price]).first?.confidence == 0.4)
        let sure = [name, price].map { var l = $0; l.confidence = 1; return l }
        #expect(ItemRule.pick(sure).first?.confidence == RuleStrength.item)
    }
}

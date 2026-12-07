import Foundation
import Testing
@testable import ReceiptReader

struct RowsTests {
    private func line(_ text: String, x: Double, y: Double) -> TextLine {
        TextLine(text: text, box: Box(x: x, y: y, width: 0.15, height: 0.03), confidence: 1)
    }

    @Test func amountBesideLabelButOneLineHigher() {
        let lines = [line("Store", x: 0.3, y: 0.05), line("Subtotal", x: 0.1, y: 0.50), line("9.00", x: 0.7, y: 0.50),
                     line("Tax:", x: 0.1, y: 0.60), line("0.37", x: 0.7, y: 0.58), line("Total:", x: 0.1, y: 0.66), line("9.37", x: 0.7, y: 0.64)]
        #expect(TaxRule.pick(lines)?.value == "0.37")
        #expect(TotalRule.pick(lines)?.value == "9.37")
    }

    @Test func amountFarFromEveryLabelIsNotPaired() {
        let lines = [line("Store", x: 0.3, y: 0.05), line("Tax:", x: 0.1, y: 0.60), line("0.37", x: 0.7, y: 0.80)]
        #expect(TaxRule.pick(lines) == nil)
    }

    @Test func eachAmountGoesToItsOwnLabel() {
        let lines = [line("Tax:", x: 0.1, y: 0.60), line("0.37", x: 0.7, y: 0.575), line("Total:", x: 0.1, y: 0.64), line("9.37", x: 0.7, y: 0.615)]
        #expect(TaxRule.pick(lines)?.value == "0.37")
    }

    @Test func spaceAfterDecimalPoint() {
        #expect(Amounts.find(in: "73. 52") == [Decimal(string: "73.52")!])
    }
}

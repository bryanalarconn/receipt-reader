import Foundation
import Testing
@testable import ReceiptReader

struct AmountsTests {
    @Test(arguments: [
        ("-2.00", [Decimal(string: "-2.00")!]),
        ("-$2.00", [Decimal(string: "-2.00")!]),
        ("$-2.00", [Decimal(string: "-2.00")!]),
        ("2.00-", [Decimal(string: "-2.00")!]),
        ("(2.00)", [Decimal(string: "-2.00")!]),
        ("($2.00)", [Decimal(string: "-2.00")!]),
        ("Coupon 3.50 -1.25", [Decimal(string: "3.50")!, Decimal(string: "-1.25")!]),
        ("12-3.45", []),
    ])
    func signs(text: String, expected: [Decimal]) {
        #expect(Amounts.find(in: text) == expected)
    }

    @Test(arguments: [
        ("$1,234.56", ["1234.56"]), ("41. 07", ["41.07"]), ("3.499", []), ("8.25%", []), ("TOTAL 12.34", ["12.34"]),
    ])
    func unchanged(text: String, expected: [String]) {
        #expect(Amounts.find(in: text) == expected.map { Decimal(string: $0)! })
    }
}

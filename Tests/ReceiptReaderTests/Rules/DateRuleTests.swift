import Foundation
import Testing
@testable import ReceiptReader

struct DateRuleTests {
    static let today = Date(timeIntervalSince1970: 1_796_515_200)  // 2026-12-06 UTC

    @Test(arguments: [
        ("12/06/2026", "2026-12-06"), ("12-06-26", "2026-12-06"), ("Dec 6, 2026", "2026-12-06"),
        ("2026-12-06", "2026-12-06"), ("01/02/2026", "2026-01-02"), ("6 Dec 2026", "2026-12-06"),
        ("Date: 11/14/2026  10:42 AM", "2026-11-14"),
    ])
    func formats(text: String, expected: String) {
        #expect(DateRule.pick(PlainText.lines(["Store", text]), today: Self.today)?.value == expected)
    }

    @Test func codeLineDoesNotHideTheRealDate() {
        let lines = PlainText.lines(["Store", "Receipt: 1-01-1-01-001303", "Date: 02/27/12 Time: 01:27"])
        #expect(DateRule.pick(lines, today: Self.today)?.value == "2012-02-27")
    }

    @Test(arguments: ["12/07/2026", "13/45/2026", "02/30/2026", "no date here", "Tender Detail#: 1-01-1-01-001303"])
    func dropped(text: String) {
        #expect(DateRule.pick(PlainText.lines(["Store", text]), today: Self.today) == nil)
    }
}

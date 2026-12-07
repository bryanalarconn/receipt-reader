import Testing
@testable import ReceiptTools

struct FieldMatchTests {
    @Test(arguments: [("12.30", "12.3", true), ("12.34", "12.35", false), (nil, nil, true), (nil, "1.00", false)] as [(String?, String?, Bool)])
    func money(e: String?, g: String?, ok: Bool) { #expect(FieldMatch.money(expected: e, got: g) == ok) }

    @Test(arguments: [("Acme Market", "ACME  MARKET, INC.", true), ("Acme Market", "ACME", false)])
    func vendor(e: String, g: String, ok: Bool) { #expect(FieldMatch.vendor(expected: e, got: g) == ok) }

    @Test(arguments: [("Green Tea", "GREEN  TEA 12oz", true), ("Green Tea", "GreenTea", true), ("Green Tea", "Green", false), ("", "Green", false)])
    func itemName(e: String, g: String, ok: Bool) { #expect(FieldMatch.itemName(expected: e, got: g) == ok) }

    @Test func date() {
        #expect(FieldMatch.date(expected: "2026-11-14", got: "2026-11-14"))
        #expect(!FieldMatch.date(expected: "2026-11-14", got: "2026-11-15"))
    }
}

import Foundation
import ReceiptTools
import SyntheticRender
import Testing
@testable import ReceiptReader

extension VisionTests {
@Suite struct SyntheticSetTests {
    static let dir = RepoPaths.root().appendingPathComponent("Tests/Fixtures/synthetic")
    static let today = Date(timeIntervalSince1970: 1_796_515_200)  // 2026-12-06 UTC

    @Test(arguments: ["discount.png", "gas.png", "grocery.png", "hardware.png", "no-tax.png", "restaurant.png"])
    func fixtureMatches(name: String) async throws {
        let expected = try JSONDecoder().decode(ExpectedFile.self, from: Data(contentsOf: Self.dir.appendingPathComponent("expected.json")))
        let e = try #require(expected[name])
        let r = try await ReceiptReader(today: { Self.today }).read(ImageLoader.load(Self.dir.appendingPathComponent(name)))
        #expect(FieldMatch.vendor(expected: e.vendor, got: r.vendor.value))
        #expect(FieldMatch.date(expected: e.date, got: r.date.value))
        #expect(FieldMatch.money(expected: e.total, got: r.total.value))
        #expect(FieldMatch.money(expected: e.tax, got: r.tax.value))
        let items = try #require(syntheticReceipts.first { $0.file == name }).items
        #expect(r.lineItems.count == items.count)
        for (got, want) in zip(r.lineItems, items) {
            #expect(FieldMatch.money(expected: want.price, got: got.price))
            #expect(FieldMatch.itemName(expected: want.name, got: got.name))
        }
        if name == "grocery.png" { try assertMatchesSchema(r.jsonData()) }
    }
}
}

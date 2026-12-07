import CoreGraphics
import Foundation
import ReceiptReader
import Testing
@testable import ReceiptTools

struct ScorerTests {
    /// Temp folder with `n` receipts .
    func makeDir(_ n: Int) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var exp: ExpectedFile = [:]
        for i in 0..<n {
            let name = "r\(i).png"
            try FileManager.default.copyItem(at: RepoPaths.root().appendingPathComponent("Tests/Fixtures/synthetic/gas.png"), to: dir.appendingPathComponent(name))
            exp[name] = ExpectedEntry(vendor: "SHOP", date: "2026-01-01", total: "1.00", tax: "0.10")
        }
        try JSONEncoder().encode(exp).write(to: dir.appendingPathComponent("expected.json"))
        return dir
    }

    func result(wrong: Int) -> ReceiptResult {
        func f(_ v: String, _ bad: Bool) -> ReceiptField { ReceiptField(value: bad ? "x" : v, confidence: 1) }
        return ReceiptResult(vendor: f("SHOP", wrong > 0), date: f("2026-01-01", wrong > 1),
                             total: f("1.00", wrong > 2), tax: f("0.10", wrong > 3))
    }

    @Test func allRight() async throws {
        let r = try await scoreFolder(try makeDir(2)) { _ in result(wrong: 0) }
        #expect(r.summaryLines.suffix(2) == ["score: 8/8 (100%)", "PASS"])
    }

    @Test(arguments: [(3, "score: 17/20 (85%)", "FAIL"), (2, "score: 18/20 (90%)", "PASS")])
    func threshold(misses: Int, line: String, verdict: String) async throws {
        var left = misses  // spend the miss budget across calls, one field at a time
        let r = try await scoreFolder(try makeDir(5)) { _ in
            let k = min(left, 4); left -= k
            return result(wrong: k)
        }
        #expect(r.summaryLines.suffix(2) == [line, verdict])
    }

    @Test(arguments: [(3, 17, "PASS"), (3, 18, "FAIL"), (2, 18, "PASS"), (2, 19, "FAIL")])
    func floorDecidesVerdict(misses: Int, floor: Int, verdict: String) async throws {
        var left = misses
        let r = try await scoreFolder(try makeDir(5), floor: floor) { _ in
            let k = min(left, 4); left -= k
            return result(wrong: k)
        }
        #expect(r.summaryLines.last == verdict)
        #expect(r.summaryLines.suffix(2).first == "score: \(20 - misses)/20 (\((20 - misses) * 5)%)")
    }

    @Test func floorArgument() throws {
        #expect(try ToolArguments.floor(from: ["receipt-score", "--dir", "x", "--floor", "108"]) == 108)
        #expect(try ToolArguments.floor(from: ["receipt-score"]) == nil)
        for args in [["--floor"], ["--floor", "abc"], ["--floor", "-1"], ["--floor", "10.5"]] {
            #expect(throws: ToolArgumentError.self) { try ToolArguments.floor(from: args) }
        }
    }

    @Test func missingImageCostsFour() async throws {
        let dir = try makeDir(1)
        try FileManager.default.removeItem(at: dir.appendingPathComponent("r0.png"))
        let r = try await scoreFolder(dir) { _ in result(wrong: 0) }
        #expect(r.total == 4 && r.correct == 0)
    }

    @Test func fixtureExpectedMatchesPNGs() throws {
        let dir = RepoPaths.root().appendingPathComponent("Tests/Fixtures/synthetic")
        let exp = try JSONDecoder().decode(ExpectedFile.self, from: Data(contentsOf: dir.appendingPathComponent("expected.json")))
        let pngs = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".png") }
        #expect(Set(exp.keys) == Set(pngs) && pngs.count == 5)
    }

    // MARK: items (made-up values)

    func writeItems(_ dir: URL, _ items: [ExpectedItem]) throws {
        let file: ExpectedItemsFile = ["r0.png": items]
        try JSONEncoder().encode(file).write(to: dir.appendingPathComponent("expected-items.json"))
    }

    func withItems(_ items: [(String, String)]) -> ReceiptResult {
        let r = result(wrong: 0)
        return ReceiptResult(vendor: r.vendor, date: r.date, total: r.total, tax: r.tax,
                             lineItems: items.map { ReceiptLineItem(name: $0.0, price: $0.1, confidence: 1) })
    }

    let two = [ExpectedItem(name: "Milk", price: "4.37"), ExpectedItem(name: "Bread", price: "6.21")]

    func itemReport(read: [(String, String)], expected: [ExpectedItem]? = nil, itemsFloor: Int? = nil,
                    floor: Int? = nil, wrong: Int = 0) async throws -> ScoreReport {
        let dir = try makeDir(1)
        try writeItems(dir, expected ?? two)
        let got = withItems(read)
        return try await scoreFolder(dir, floor: floor, itemsFloor: itemsFloor) { _ in
            ReceiptResult(vendor: result(wrong: wrong).vendor, date: got.date, total: got.total, tax: got.tax, lineItems: got.lineItems)
        }
    }

    @Test func itemsAllMatch() async throws {
        let r = try await itemReport(read: [("Milk", "4.37"), ("Bread", "6.21")])
        #expect(r.summaryLines.suffix(4) == ["score: 4/4 (100%)", "items: 2/2", "extra: 0", "PASS"])
    }

    @Test func itemWrongPriceIsMiss() async throws {
        let r = try await itemReport(read: [("Milk", "4.37"), ("Bread", "6.22")])
        #expect(r.itemsCorrect == 1 && r.itemsTotal == 2 && r.itemsExtra == 1)
        #expect(r.itemLines == ["ITEMS r0.png: 1/2 extra 1"])
    }

    @Test func itemNameIgnoresSpacing() async throws {
        let r = try await itemReport(read: [("WHOLEMILK 1L", "4.37"), ("Bre ad", "6.21")])
        #expect(r.itemsCorrect == 2)
    }

    @Test func oneReadItemClaimsOnlyOneExpected() async throws {
        let twin = [ExpectedItem(name: "Milk", price: "4.37"), ExpectedItem(name: "Milk", price: "4.37")]
        let r = try await itemReport(read: [("Milk", "4.37")], expected: twin)
        #expect(r.itemsCorrect == 1 && r.itemsTotal == 2 && r.itemsExtra == 0)
    }

    @Test func inventedItemsAreExtra() async throws {
        let r = try await itemReport(read: [("Milk", "4.37"), ("Bread", "6.21"), ("Gum", "5.19")])
        #expect(r.itemsCorrect == 2 && r.itemsExtra == 1)
        #expect(r.summaryLines.suffix(2).first == "extra: 1")
    }

    @Test(arguments: [(2, "PASS"), (3, "FAIL")])
    func itemsFloorDecides(floor: Int, verdict: String) async throws {
        let r = try await itemReport(read: [("Milk", "4.37"), ("Bread", "6.21")], itemsFloor: floor)
        #expect(r.summaryLines.last == verdict)
    }

    @Test func fieldFailStaysFailWhenItemsFloorPasses() async throws {
        let r = try await itemReport(read: [("Milk", "4.37"), ("Bread", "6.21")], itemsFloor: 1, floor: 4, wrong: 1)
        #expect(r.summaryLines.last == "FAIL")
    }

    @Test func itemsFloorWithoutFileFails() async throws {
        let r = try await scoreFolder(try makeDir(1), itemsFloor: 0) { _ in result(wrong: 0) }
        #expect(r.summaryLines.last == "FAIL" && r.summaryLines.first == "WARN --items-floor set, no expected-items.json")
        #expect(!r.summaryLines.contains { $0.hasPrefix("items:") })
    }

    @Test func itemsFloorArgument() throws {
        #expect(try ToolArguments.itemsFloor(from: ["--floor", "108", "--items-floor", "7"]) == 7)
        #expect(try ToolArguments.itemsFloor(from: ["--floor", "108"]) == nil)
        for args in [["--items-floor"], ["--items-floor", "abc"], ["--items-floor", "-1"], ["--items-floor", "1.5"]] {
            #expect(throws: ToolArgumentError.self) { try ToolArguments.itemsFloor(from: args) }
        }
    }
}

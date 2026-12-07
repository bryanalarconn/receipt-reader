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
}

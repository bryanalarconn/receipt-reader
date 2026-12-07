import CoreGraphics
import Foundation
import ReceiptReader

public struct ScoreReport: Sendable {
    public var misses: [String]
    public var warnings: [String]
    public var correct: Int
    public var total: Int
    public var floor: Int? = nil
    public var itemLines: [String] = []
    public var itemsCorrect: Int? = nil  // nil: no expected-items.json
    public var itemsTotal = 0
    public var itemsExtra = 0
    public var itemsFloor: Int? = nil
    public var passed: Bool {
        let fields = floor.map { correct >= $0 } ?? (correct * 10 >= total * 9)
        guard let itemsFloor else { return fields }
        guard let itemsCorrect else { return false }
        return fields && itemsCorrect >= itemsFloor
    }
    public var summaryLines: [String] {
        let pct = total == 0 ? 0 : correct * 100 / total
        var items: [String] = []
        if let itemsCorrect { items = ["items: \(itemsCorrect)/\(itemsTotal)", "extra: \(itemsExtra)"] }
        return warnings + misses + itemLines + ["score: \(correct)/\(total) (\(pct)%)"] + items + [passed ? "PASS" : "FAIL"]
    }
}

nonisolated(nonsending) public func scoreFolder(_ dir: URL, floor: Int? = nil, itemsFloor: Int? = nil, read: (CGImage) async throws -> ReceiptResult) async throws -> ScoreReport {
    let expected = try JSONDecoder().decode(
        ExpectedFile.self, from: Data(contentsOf: dir.appendingPathComponent("expected.json")))
    let exts: Set<String> = ["jpg", "jpeg", "heic", "png"]
    let onDisk = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        .filter { exts.contains(($0 as NSString).pathExtension.lowercased()) }
    var report = ScoreReport(misses: [], warnings: [], correct: 0, total: 0, floor: floor, itemsFloor: itemsFloor)
    let itemsURL = dir.appendingPathComponent("expected-items.json")
    var expectedItems: ExpectedItemsFile?
    if FileManager.default.fileExists(atPath: itemsURL.path) {
        expectedItems = try JSONDecoder().decode(ExpectedItemsFile.self, from: Data(contentsOf: itemsURL))
        report.itemsCorrect = 0
        for name in expectedItems!.keys.sorted() where expected[name] == nil {
            report.warnings.append("WARN \(name): in expected-items.json, not in expected.json")
        }
    } else if itemsFloor != nil {
        report.warnings.append("WARN --items-floor set, no expected-items.json")
    }
    for name in onDisk.sorted() where expected[name] == nil {
        report.warnings.append("WARN \(name): no entry in expected.json")
    }
    for name in expected.keys.sorted() {
        let e = expected[name]!
        report.total += 4
        let result: ReceiptResult?
        if let img = try? ImageLoader.load(dir.appendingPathComponent(name)) {
            result = try? await read(img)
        } else { result = nil }
        let fields: [(String, String?, String?, Bool)] = [
            ("vendor", e.vendor, result?.vendor.value, FieldMatch.vendor(expected: e.vendor, got: result?.vendor.value)),
            ("date", e.date, result?.date.value, FieldMatch.date(expected: e.date, got: result?.date.value)),
            ("total", e.total, result?.total.value, FieldMatch.money(expected: e.total, got: result?.total.value)),
            ("tax", e.tax, result?.tax.value, FieldMatch.money(expected: e.tax, got: result?.tax.value)),
        ]
        for (field, exp, got, ok) in fields {
            // An unreadable image is always a miss, even for an expected null.
            if ok && result != nil { report.correct += 1 } else {
                report.misses.append("MISS \(name) \(field): expected \(exp ?? "null") got \(got ?? "null")")
            }
        }
        if let want = expectedItems?[name] {
            var unused = result?.lineItems ?? []
            var matched = 0
            for w in want {
                if let j = unused.firstIndex(where: { FieldMatch.money(expected: w.price, got: $0.price) && FieldMatch.itemName(expected: w.name, got: $0.name) }) {
                    unused.remove(at: j); matched += 1
                }
            }
            report.itemsCorrect! += matched
            report.itemsTotal += want.count
            report.itemsExtra += unused.count
            if matched < want.count || !unused.isEmpty {
                report.itemLines.append("ITEMS \(name): \(matched)/\(want.count) extra \(unused.count)")
            }
        }
    }
    return report
}

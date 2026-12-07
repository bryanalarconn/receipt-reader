import CoreGraphics
import Foundation
import ReceiptReader

public struct ScoreReport: Sendable {
    public var misses: [String]
    public var warnings: [String]
    public var correct: Int
    public var total: Int
    public var floor: Int? = nil
    public var passed: Bool {
        if let floor { return correct >= floor }
        return correct * 10 >= total * 9
    }
    public var summaryLines: [String] {
        let pct = total == 0 ? 0 : correct * 100 / total
        return warnings + misses + ["score: \(correct)/\(total) (\(pct)%)", passed ? "PASS" : "FAIL"]
    }
}

nonisolated(nonsending) public func scoreFolder(_ dir: URL, floor: Int? = nil, read: (CGImage) async throws -> ReceiptResult) async throws -> ScoreReport {
    let expected = try JSONDecoder().decode(
        ExpectedFile.self, from: Data(contentsOf: dir.appendingPathComponent("expected.json")))
    let exts: Set<String> = ["jpg", "jpeg", "heic", "png"]
    let onDisk = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        .filter { exts.contains(($0 as NSString).pathExtension.lowercased()) }
    var report = ScoreReport(misses: [], warnings: [], correct: 0, total: 0, floor: floor)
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
    }
    return report
}

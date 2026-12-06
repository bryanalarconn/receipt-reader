import CoreGraphics
import Foundation
import ReceiptReader

public struct LabelReport: Sendable {
    public var added: [String]
    public var kept: Int
    public var failed: [String]
    /// One line per added photo (values and confidences), a summary, and the reminder.
    public var lines: [String]
}

public enum LabelError: Error {
    case notADirectory(URL), insidePackage(URL), unreadableExpected(URL)
}

nonisolated(nonsending) public func labelFolder(_ dir: URL, read: (CGImage) async throws -> ReceiptResult) async throws -> LabelReport {
    let fm = FileManager.default
    let dir = dir.resolvingSymlinksInPath()
    var isDir: ObjCBool = false
    guard fm.fileExists(atPath: dir.path, isDirectory: &isDir), isDir.boolValue else { throw LabelError.notADirectory(dir) }
    // Real photos never go into the repo: refuse any folder at or under a Swift package.
    var up = dir
    while true {
        if fm.fileExists(atPath: up.appendingPathComponent("Package.swift").path) { throw LabelError.insidePackage(dir) }
        if up.path == "/" { break }
        up = up.deletingLastPathComponent()
    }
    let file = dir.appendingPathComponent("expected.json")
    var expected: ExpectedFile = [:]
    if fm.fileExists(atPath: file.path) {
        guard let data = try? Data(contentsOf: file), let decoded = try? JSONDecoder().decode(ExpectedFile.self, from: data)
        else { throw LabelError.unreadableExpected(file) }
        expected = decoded
    }
    let exts: Set<String> = ["jpg", "jpeg", "heic", "png"]
    let names = try fm.contentsOfDirectory(atPath: dir.path)
        .filter { exts.contains(($0 as NSString).pathExtension.lowercased()) }.sorted()
    var report = LabelReport(added: [], kept: 0, failed: [], lines: [])
    for name in names {
        if expected[name] != nil { report.kept += 1; continue }
        guard let img = try? ImageLoader.load(dir.appendingPathComponent(name)),
              let r = try? await read(img) else { report.failed.append(name); continue }
        expected[name] = ExpectedEntry(vendor: r.vendor.value, date: r.date.value, total: r.total.value, tax: r.tax.value)
        report.added.append(name)
        func f(_ x: ReceiptField) -> String { "\(x.value ?? "null") (\(x.confidence))" }
        report.lines.append("\(name): vendor \(f(r.vendor)) date \(f(r.date)) total \(f(r.total)) tax \(f(r.tax))")
    }
    if !report.added.isEmpty {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try enc.encode(expected).write(to: file, options: .atomic)
    }
    report.lines += report.failed.map { "FAILED \($0): not labeled" }
    report.lines.append("added \(report.added.count), kept \(report.kept)")
    report.lines.append("These are drafts: correct \(file.path) by hand before scoring.")
    return report
}

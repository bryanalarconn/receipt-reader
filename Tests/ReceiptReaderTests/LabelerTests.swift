import CoreGraphics
import Foundation
import ReceiptReader
import SyntheticRender
import Testing
@testable import ReceiptTools

struct LabelerTests {
    func makeDir(_ names: [String]) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for (i, n) in names.enumerated() {
            try writePNG(renderTextImage(rows: [RenderRow(left: "R\(i)")], width: 200 + i), to: dir.appendingPathComponent(n))
        }
        return dir
    }

    func fake(_ v: String = "SHOP") -> (CGImage) async throws -> ReceiptResult {
        { _ in ReceiptResult(vendor: ReceiptField(value: v, confidence: 0.9), date: ReceiptField(value: "2026-01-01", confidence: 0.8),
                             total: ReceiptField(value: "1.00", confidence: 0.7), tax: .missing) }
    }

    func entries(_ dir: URL) throws -> ExpectedFile {
        try JSONDecoder().decode(ExpectedFile.self, from: Data(contentsOf: dir.appendingPathComponent("expected.json")))
    }

    @Test func writesDraftsAndNothingElse() async throws {
        let dir = try makeDir(["a.png", "B.PNG"])
        let r = try await labelFolder(dir, read: fake())
        #expect(r.added == ["B.PNG", "a.png"])
        #expect(try entries(dir).count == 2)
        #expect(try entries(dir)["a.png"] == ExpectedEntry(vendor: "SHOP", date: "2026-01-01", total: "1.00", tax: nil))
        let files = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        #expect(files == ["B.PNG", "a.png", "expected.json"])
    }

    @Test func keepsExistingEntries() async throws {
        let dir = try makeDir(["a.png", "b.png"])
        let old = ExpectedEntry(vendor: "WRONG", date: nil, total: "9.99", tax: nil)
        try JSONEncoder().encode(["a.png": old]).write(to: dir.appendingPathComponent("expected.json"))
        let r = try await labelFolder(dir, read: fake())
        #expect(r.added == ["b.png"] && r.kept == 1)
        #expect(try entries(dir)["a.png"] == old)
    }

    @Test func nothingToAddWritesNothing() async throws {
        let dir = try makeDir(["a.png"])
        _ = try await labelFolder(dir, read: fake())
        let file = dir.appendingPathComponent("expected.json")
        let before = try FileManager.default.attributesOfItem(atPath: file.path)[.modificationDate] as? Date
        let r = try await labelFolder(dir, read: fake("OTHER"))
        #expect(r.added.isEmpty && r.kept == 1)
        #expect(try FileManager.default.attributesOfItem(atPath: file.path)[.modificationDate] as? Date == before)
    }

    @Test func brokenExpectedThrowsAndIsUntouched() async throws {
        let dir = try makeDir(["a.png"])
        let file = dir.appendingPathComponent("expected.json")
        try Data("{ nope".utf8).write(to: file)
        await #expect(throws: LabelError.self) { try await labelFolder(dir, read: fake()) }
        #expect(try Data(contentsOf: file) == Data("{ nope".utf8))
    }

    @Test func failedPhotoIsListedAndRunContinues() async throws {
        let dir = try makeDir(["a.png", "b.png"])
        var calls = 0
        let r = try await labelFolder(dir) { _ in
            calls += 1
            if calls == 1 { throw CocoaError(.fileReadCorruptFile) }
            return ReceiptResult.empty
        }
        #expect(r.failed == ["a.png"] && r.added == ["b.png"])
    }

    @Test func refusesFolderInsidePackage() async throws {
        let fixtures = RepoPaths.root().appendingPathComponent("Tests/Fixtures/synthetic")
        let file = fixtures.appendingPathComponent("expected.json")
        let before = try Data(contentsOf: file)
        await #expect(throws: LabelError.self) { try await labelFolder(fixtures, read: fake()) }
        #expect(try Data(contentsOf: file) == before)
    }
}

import CoreGraphics
import Testing
import SyntheticRender
@testable import ReceiptReader

extension VisionTests {
@Suite struct TextRecognizerTests {
    private func norm(_ s: String) -> String { s.trimmingCharacters(in: .whitespaces).lowercased() }

    @Test func readsRowsInOrder() throws {
        let image = renderTextImage(rows: [
            RenderRow(left: "ACME MARKET"), RenderRow(left: "11/14/2026"),
            RenderRow(left: "TAX", right: "1.52"), RenderRow(left: "TOTAL", right: "23.47"),
        ])
        let lines = try TextRecognizer().recognize(image)
        let texts = lines.map { norm($0.text) }
        let expected = ["acme market", "11/14/2026", "tax", "1.52", "total", "23.47"]
        let idx = try expected.map { e in try #require(texts.firstIndex(of: e), "missing \(e)") }
        #expect(idx == idx.sorted())
        for l in lines {
            #expect((0...1).contains(l.confidence))
            #expect(l.box.x >= 0 && l.box.y >= 0 && l.box.x + l.box.width <= 1 && l.box.y + l.box.height <= 1)
        }
        let total = lines[idx[4]], amount = lines[idx[5]]
        #expect(abs((total.box.y + total.box.height / 2) - (amount.box.y + amount.box.height / 2)) < total.box.height / 2)
        #expect(total.box.x < amount.box.x)
    }

    @Test func blankImageIsEmpty() throws {
        let image = renderTextImage(rows: [])
        #expect(try TextRecognizer().recognize(image).isEmpty)
    }
}
}

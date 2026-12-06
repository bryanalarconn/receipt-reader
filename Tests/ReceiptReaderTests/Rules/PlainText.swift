@testable import ReceiptReader

enum PlainText {
    /// One string per row; "|" splits a row into a left and a right line. Rows are spaced evenly down the page.
    static func lines(_ rows: [String], confidence: Double = 1.0) -> [TextLine] {
        var out: [TextLine] = []
        for (i, row) in rows.enumerated() {
            let y = 0.05 + 0.9 * Double(i) / Double(max(rows.count, 1))
            for (j, part) in row.split(separator: "|", omittingEmptySubsequences: false).enumerated() {
                out.append(TextLine(text: String(part), box: Box(x: j == 0 ? 0.05 : 0.6, y: y, width: 0.3, height: 0.02), confidence: confidence))
            }
        }
        return out
    }
}

import Foundation
import SyntheticRender

@main struct ReceiptSynth {
    static func main() async {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--out"), i + 1 < args.count else {
            FileHandle.standardError.write(Data("usage: receipt-synth --out <folder>\n".utf8))
            exit(2)
        }
        let dir = URL(fileURLWithPath: (args[i + 1] as NSString).expandingTildeInPath)
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            var expected: [String: [String: String?]] = [:]
            for s in syntheticReceipts {
                try writePNG(renderTextImage(rows: s.rows), to: dir.appendingPathComponent(s.file))
                expected[s.file] = ["vendor": s.vendor, "date": s.date, "total": s.total, "tax": s.tax]
            }
            let enc = JSONEncoder()
            enc.outputFormatting = [.sortedKeys, .prettyPrinted]
            try enc.encode(expected).write(to: dir.appendingPathComponent("expected.json"))
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            exit(1)
        }
    }
}

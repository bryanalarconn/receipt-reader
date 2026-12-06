import Foundation
import ReceiptReader
import ReceiptTools

@main struct ReceiptLabel {
    static func main() async {
        let dir = ToolArguments.directory(from: CommandLine.arguments)
        let reader = ReceiptReader()
        do {
            let report = try await labelFolder(dir) { try await reader.read($0) }
            print(report.lines.joined(separator: "\n"))
        } catch {
            let msg = (error as? LabelError).map { e -> String in
                switch e {
                case .notADirectory(let u): "not a folder: \(u.path)"
                case .insidePackage(let u): "refusing: \(u.path) is inside a Swift package; use a private folder outside the repo"
                case .unreadableExpected(let u): "cannot read \(u.path); fix or remove it, nothing was written"
                }
            } ?? "\(error)"
            FileHandle.standardError.write(Data("\(msg)\n".utf8))
            exit(2)
        }
    }
}

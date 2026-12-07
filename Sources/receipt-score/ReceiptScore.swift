import Foundation
import ReceiptReader
import ReceiptTools

@main struct ReceiptScore {
    static func main() async {
        let dir = ToolArguments.directory(from: CommandLine.arguments)
        let reader = ReceiptReader()
        do {
            let report = try await scoreFolder(dir, floor: try ToolArguments.floor(from: CommandLine.arguments),
                                          itemsFloor: try ToolArguments.itemsFloor(from: CommandLine.arguments)) { try await reader.read($0) }
            print(report.summaryLines.joined(separator: "\n"))
            exit(report.passed ? 0 : 1)
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            exit(2)
        }
    }
}

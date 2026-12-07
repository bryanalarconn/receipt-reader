import Foundation

public enum ToolArgumentError: Error, Equatable { case badFloor(String) }

public enum ToolArguments {
    /// `--floor N` (whole number, 0 or more), else nil. A bad value throws, never falls back.
    public static func floor(from args: [String]) throws -> Int? {
        guard let i = args.firstIndex(of: "--floor") else { return nil }
        let raw = i + 1 < args.count ? args[i + 1] : ""
        guard let n = Int(raw), n >= 0, raw.allSatisfy(\.isNumber) else { throw ToolArgumentError.badFloor(raw) }
        return n
    }

    /// `--dir`, else `RECEIPT_PHOTOS_DIR`, else `~/ReceiptPhotos`; a leading `~` is expanded.
    public static func directory(from args: [String],
                                 environment: [String: String] = ProcessInfo.processInfo.environment) -> URL {
        let path: String
        if let i = args.firstIndex(of: "--dir"), i + 1 < args.count { path = args[i + 1] }
        else { path = environment["RECEIPT_PHOTOS_DIR"] ?? "~/ReceiptPhotos" }
        return URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    }
}

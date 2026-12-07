import Foundation

public enum ToolArgumentError: Error, Equatable { case badFloor(String), badItemsFloor(String) }

public enum ToolArguments {
    /// `--floor N` (whole number, 0 or more), else nil. A bad value throws, never falls back.
    public static func floor(from args: [String]) throws -> Int? {
        try count(flag: "--floor", args) { .badFloor($0) }
    }

    /// `--items-floor N`, same rules as `--floor`.
    public static func itemsFloor(from args: [String]) throws -> Int? {
        try count(flag: "--items-floor", args) { .badItemsFloor($0) }
    }

    private static func count(flag: String, _ args: [String], bad: (String) -> ToolArgumentError) throws -> Int? {
        guard let i = args.firstIndex(of: flag) else { return nil }
        let raw = i + 1 < args.count ? args[i + 1] : ""
        guard let n = Int(raw), n >= 0, raw.allSatisfy(\.isNumber) else { throw bad(raw) }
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

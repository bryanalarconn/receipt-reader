import Foundation

public enum ToolArguments {
    /// `--dir`, else `RECEIPT_PHOTOS_DIR`, else `~/ReceiptPhotos`; a leading `~` is expanded.
    public static func directory(from args: [String],
                                 environment: [String: String] = ProcessInfo.processInfo.environment) -> URL {
        let path: String
        if let i = args.firstIndex(of: "--dir"), i + 1 < args.count { path = args[i + 1] }
        else { path = environment["RECEIPT_PHOTOS_DIR"] ?? "~/ReceiptPhotos" }
        return URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    }
}

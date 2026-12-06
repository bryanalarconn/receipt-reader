import CoreGraphics
import Foundation

public struct ReceiptReader: Sendable {
    private let today: @Sendable () -> Date

    public init() { today = Date.init }

    init(today: @escaping @Sendable () -> Date) { self.today = today }

    public func read(_ image: CGImage) async throws -> ReceiptResult {
        FieldRules.extract(from: try TextRecognizer().recognize(image), today: today())
    }
}

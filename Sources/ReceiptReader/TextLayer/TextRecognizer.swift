import CoreGraphics
import Foundation
import Vision

struct TextRecognizer: Sendable {
    // Concurrent Vision requests in one process can hang (0% CPU); run one at a time.
    private static let visionLock = NSLock()

    /// Lines ordered top to bottom, then left to right.
    func recognize(_ image: CGImage) throws -> [TextLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["en-US"]
        try Self.visionLock.withLock { try VNImageRequestHandler(cgImage: image, options: [:]).perform([request]) }

        let lines: [TextLine] = (request.results ?? []).compactMap { obs in
            guard let top = obs.topCandidates(1).first else { return nil }
            let b = obs.boundingBox  // bottom-left origin
            return TextLine(
                text: top.string,
                box: Box(x: b.minX, y: 1 - b.maxY, width: b.width, height: b.height),
                confidence: Double(top.confidence))
        }
        return Self.ordered(lines)
    }

    static func ordered(_ lines: [TextLine]) -> [TextLine] {
        func midY(_ l: TextLine) -> Double { l.box.y + l.box.height / 2 }
        // Same row when centers differ by < half the smaller height. Not a strict weak
        // order, so group greedily by vertical center first, then sort each row by x.
        var rows: [[TextLine]] = []
        for line in lines.sorted(by: { midY($0) < midY($1) }) {
            if let last = rows.last?.first,
               abs(midY(last) - midY(line)) < min(last.box.height, line.box.height) / 2 {
                rows[rows.count - 1].append(line)
            } else {
                rows.append([line])
            }
        }
        return rows.flatMap { $0.sorted { $0.box.x < $1.box.x } }
    }
}

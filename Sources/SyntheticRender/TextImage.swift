import CoreGraphics
import CoreText

public struct RenderRow: Sendable {
    public var left: String
    public var right: String?  // right-aligned
    public init(left: String, right: String? = nil) { self.left = left; self.right = right }
}

public func renderTextImage(rows: [RenderRow], width: Int = 1000, fontSize: Double = 34) -> CGImage {
    let margin = 60.0, lineHeight = fontSize * 1.5
    let height = Int(margin * 2 + lineHeight * Double(max(rows.count, 1)))
    let ctx = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(CGColor(gray: 1, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

    let font = CTFontCreateWithName("Menlo" as CFString, fontSize, nil)
    let attrs: [CFString: Any] = [
        kCTFontAttributeName: font, kCTForegroundColorAttributeName: CGColor(gray: 0, alpha: 1),
    ]
    func line(_ s: String) -> CTLine {
        CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, s as CFString, attrs as CFDictionary)!)
    }
    for (i, row) in rows.enumerated() {
        let y = Double(height) - margin - lineHeight * Double(i + 1) + fontSize * 0.4
        ctx.textPosition = CGPoint(x: margin, y: y)
        CTLineDraw(line(row.left), ctx)
        if let right = row.right {
            let l = line(right)
            let w = CTLineGetTypographicBounds(l, nil, nil, nil)
            ctx.textPosition = CGPoint(x: Double(width) - margin - w, y: y)
            CTLineDraw(l, ctx)
        }
    }
    return ctx.makeImage()!
}

import CoreGraphics
import Foundation
import ImageIO

public enum ImageLoader {
    /// Applies EXIF orientation (the plain image call ignores it).
    public static func load(_ url: URL) throws -> CGImage {
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 4032,
        ]
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
              let img = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary)
        else { throw CocoaError(.fileReadCorruptFile) }
        return img
    }
}

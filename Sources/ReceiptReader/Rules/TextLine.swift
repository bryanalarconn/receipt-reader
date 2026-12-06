/// Normalized box, 0...1, origin top-left.
struct Box: Sendable, Equatable { var x, y, width, height: Double }

struct TextLine: Sendable, Equatable {
    var text: String
    var box: Box
    var confidence: Double
}

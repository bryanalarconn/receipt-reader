// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "ReceiptReader",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "ReceiptReader", targets: ["ReceiptReader"])],
    targets: [
        .target(name: "ReceiptReader"),
        .target(name: "SyntheticRender"),
        .target(name: "ReceiptTools", dependencies: ["ReceiptReader"]),
        .executableTarget(name: "receipt-synth", dependencies: ["SyntheticRender"]),
        .executableTarget(name: "receipt-score", dependencies: ["ReceiptTools"]),
        .executableTarget(name: "receipt-label", dependencies: ["ReceiptTools"]),
        .testTarget(name: "ReceiptReaderTests", dependencies: ["ReceiptReader", "SyntheticRender", "ReceiptTools"]),
    ]
)

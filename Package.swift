// swift-tools-version:5.3
import PackageDescription

let package = Package(
    name: "TOStackView",
    platforms: [.iOS("9.0")],
    products: [.library(name: "TOStackView", targets: ["TOStackView"])],
    targets: [
        .target(name: "TOStackView", path: "TOStackView", publicHeadersPath: ".")
    ]
)

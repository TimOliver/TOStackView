// swift-tools-version:5.3
import PackageDescription

let package = Package(
    name: "TOStackViewPackageSmokeTest",
    platforms: [.iOS("15.0")],
    products: [.library(name: "TOStackViewPackageSmokeTest", targets: ["SmokeTest"])],
    dependencies: [.package(path: "../..")],
    targets: [.target(name: "SmokeTest", dependencies: [.product(name: "TOStackView", package: "TOStackView")])]
)

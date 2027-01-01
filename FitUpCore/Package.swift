// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FitUpCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "FitUpCore", targets: ["FitUpCore"])],
    targets: [
        .target(name: "FitUpCore"),
        .testTarget(name: "FitUpCoreTests", dependencies: ["FitUpCore"]),
    ]
)

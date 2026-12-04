// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "RopCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "RopCore", targets: ["RopCore"])],
    targets: [
        .target(name: "RopCore"),
        .testTarget(name: "RopCoreTests", dependencies: ["RopCore"])
    ]
)

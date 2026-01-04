// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TextTractor",
    platforms: [
        .macOS(.v13) // iOS?
    ],
    products: [
        // the library for other apps to import
        .library(name: "TextTractorCore", targets: ["TextTractorCore"]),
        // and the command line tool
        .executable(name: "text-tractor", targets: ["TextTractorCLI"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.2.0"),
    ],
    targets: [
        // (x1)
        .target(
            name: "TextTractorCore",
            dependencies: []
        ),
        // (x2)
        .executableTarget(
            name: "TextTractorCLI",
            dependencies: [
                "TextTractorCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ]
        ),
    ]
)

// swift-tools-version:6.4
import PackageDescription

let package = Package(
    name: "MathRuler",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(url: "https://github.com/elementary-swift/elementary-ui.git", from: "0.9.0"),
        .package(url: "https://github.com/swiftwasm/JavaScriptKit.git", .upToNextMinor(from: "0.63.0")),
    ],
    targets: [
        .target(name: "RulerKit", swiftSettings: [.enableExperimentalFeature("Extern")]),
        .executableTarget(
            name: "MathRuler",
            dependencies: [
                "RulerKit",
                .product(name: "ElementaryUI", package: "elementary-ui"),
                .product(name: "JavaScriptKit", package: "JavaScriptKit"),
            ],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(name: "RulerKitTests", dependencies: ["RulerKit"]),
    ]
)

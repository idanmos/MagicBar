// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MagicBar",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "MagicBar", targets: ["MagicBar"])
    ],
    targets: [
        .executableTarget(
            name: "MagicBar",
            path: "Sources/MagicBar"
        )
    ]
)

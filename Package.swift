// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MoleBar",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "MoleBarCore", targets: ["MoleBarCore"]),
        .executable(name: "MoleBar", targets: ["MoleBar"])
    ],
    targets: [
        .target(
            name: "MoleBarCore"
        ),
        .executableTarget(
            name: "MoleBar",
            dependencies: ["MoleBarCore"]
        ),
        .testTarget(
            name: "MoleBarTests",
            dependencies: ["MoleBarCore"]
        )
    ]
)

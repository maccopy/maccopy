// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Maccopy",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "MaccopyCore",
            path: "Sources/MaccopyCore"
        ),
        .executableTarget(
            name: "Maccopy",
            dependencies: ["MaccopyCore"],
            path: "Sources/Maccopy",
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .testTarget(
            name: "MaccopyCoreTests",
            dependencies: ["MaccopyCore"],
            path: "Tests/MaccopyCoreTests"
        ),
    ]
)

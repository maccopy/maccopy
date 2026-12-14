// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Maccopy",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0"),
    ],
    targets: [
        .target(
            name: "MaccopyCore",
            path: "Sources/MaccopyCore"
        ),
        .target(
            name: "MaccopyApp",
            dependencies: [
                "MaccopyCore",
                .product(name: "Sparkle", package: "Sparkle"),
            ],
            path: "Sources/MaccopyApp",
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .executableTarget(
            name: "Maccopy",
            dependencies: ["MaccopyApp"],
            path: "Sources/Maccopy",
            linkerSettings: [
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"]),
            ]
        ),
        .executableTarget(
            name: "VerifyUpdateSignature",
            dependencies: ["MaccopyCore"],
            path: "Sources/VerifyUpdateSignature"
        ),
        .testTarget(
            name: "MaccopyCoreTests",
            dependencies: ["MaccopyCore"],
            path: "Tests/MaccopyCoreTests"
        ),
        .testTarget(
            name: "MaccopyAppTests",
            dependencies: ["MaccopyApp", "MaccopyCore"],
            path: "Tests/MaccopyAppTests"
        ),
    ]
)

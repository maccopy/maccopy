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
        .executableTarget(
            name: "Maccopy",
            dependencies: [
                "MaccopyCore",
                .product(name: "Sparkle", package: "Sparkle"),
            ],
            path: "Sources/Maccopy",
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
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
    ]
)

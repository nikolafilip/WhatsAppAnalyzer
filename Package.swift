// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "WhatsAppAnalyzer",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "WhatsAppAnalyzer", targets: ["WhatsAppAnalyzer"])
    ],
    targets: [
        .executableTarget(
            name: "WhatsAppAnalyzer",
            dependencies: [],
            path: "Sources/WhatsAppAnalyzer",
            exclude: ["Resources/Info.plist"],
            resources: [
                .process("Resources")
            ]
        ),
    ]
)

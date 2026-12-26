// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "QuotaKite",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "QuotaKite", resources: [.copy("ProviderIcons"), .copy("../../Resources/AppIcon.icns")], swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "QuotaKiteTests", dependencies: ["QuotaKite"], swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)

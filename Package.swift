// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "MacMox",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "MacMoxCore",
            targets: ["MacMoxCore"]
        ),
        .executable(
            name: "MacMox",
            targets: ["MacMox"]
        )
    ],
    targets: [
        .target(
            name: "MacMoxCore",
            linkerSettings: [
                .linkedFramework("Cocoa"),
                .linkedFramework("IOKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("Carbon")
            ]
        ),
        .executableTarget(
            name: "MacMox",
            dependencies: ["MacMoxCore"]
        ),
        .testTarget(
            name: "MacMoxTests",
            dependencies: ["MacMoxCore"]
        )
    ]
)

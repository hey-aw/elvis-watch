// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ElvisWatch",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "ElvisCore",
            targets: ["ElvisCore"]
        ),
        .executable(
            name: "ElvisCoreChecks",
            targets: ["ElvisCoreChecks"]
        )
    ],
    targets: [
        .target(
            name: "ElvisCore",
            path: "Sources/ElvisCore"
        ),
        .executableTarget(
            name: "ElvisCoreChecks",
            dependencies: ["ElvisCore"],
            path: "Checks/ElvisCoreChecks"
        ),
        .testTarget(
            name: "ElvisCoreTests",
            dependencies: ["ElvisCore"],
            path: "Tests/ElvisCoreTests"
        ),
    ]
)

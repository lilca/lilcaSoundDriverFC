// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "mml2nes",
    targets: [
        .executableTarget(
            name: "mml2nes",
            path: "Sources/mml2nes"
        )
    ]
)

// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SlapTalk",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "SlapTalk",
            path: "SlapTalk"
        )
    ]
)

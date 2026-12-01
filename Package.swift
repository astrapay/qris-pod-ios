// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AstraPayQrisSdk",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "AstraPayQrisSdk", targets: ["AstraPayQrisSdk"])
    ],
    targets: [
        .binaryTarget(
            name: "AstraPayQrisSdk",
            path: "AstraPayQrisSdk.xcframework"
        )
    ]
)

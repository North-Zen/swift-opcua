// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "swift-opcua",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "OPCUA", targets: ["OPCUA"]),
        .executable(name: "opcua-demo", targets: ["opcua-demo"]),
    ],
    targets: [
        // open62541 itself is fetched/built by Conan (see conanfile.txt);
        // SwiftPM locates it through the pkg-config file Conan generates.
        .systemLibrary(name: "COpen62541", pkgConfig: "open62541"),
        .target(name: "OPCUA", dependencies: ["COpen62541"]),
        .executableTarget(name: "opcua-demo", dependencies: ["OPCUA"]),
        .testTarget(name: "OPCUATests", dependencies: ["OPCUA"]),
    ]
)

// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "geomview",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Geomview", targets: ["Geomview"]),
        .library(name: "Geomview OFF", targets: ["Geomview OFF"]),
        .library(name: "Geomview OFF Mesh", targets: ["Geomview OFF Mesh"]),
    ],
    traits: [
        .trait(name: "Mesh", description: "Conversions between an OFF document and a mesh")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/binary", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(url: "https://github.com/rule-codes/mesh", branch: "main"),
        .package(url: "https://github.com/rule-codes/point", branch: "main"),
        .package(url: "https://github.com/rule-codes/polygon", branch: "main"),
        .package(url: "https://github.com/rule-codes/vector", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(name: "Geomview"),
        .target(
            name: "Geomview OFF",
            dependencies: [
                .target(name: "Geomview"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Index", package: "index"),
                .product(name: "Point", package: "point"),
                .product(name: "Vector", package: "vector"),
            ]
        ),
        .target(
            name: "Geomview OFF Mesh",
            dependencies: [
                .target(name: "Geomview OFF"),
                .product(name: "Mesh", package: "mesh", condition: .when(traits: ["Mesh"])),
                .product(name: "Point", package: "point", condition: .when(traits: ["Mesh"])),
                .product(name: "Polygon", package: "polygon", condition: .when(traits: ["Mesh"])),
            ]
        ),
        .testTarget(
            name: "Geomview OFF Tests",
            dependencies: [
                .target(name: "Geomview OFF"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Point", package: "point"),
                .product(name: "Vector", package: "vector"),
                .product(name: "File System", package: "file-system"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            exclude: ["Fixtures"]
        ),
        .testTarget(
            name: "Geomview OFF Mesh Tests",
            dependencies: [
                .target(name: "Geomview OFF"),
                .target(name: "Geomview OFF Mesh"),
                .product(name: "Mesh", package: "mesh", condition: .when(traits: ["Mesh"])),
                .product(name: "Point", package: "point", condition: .when(traits: ["Mesh"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}

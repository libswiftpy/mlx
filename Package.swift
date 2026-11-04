// swift-tools-version: 6.4
import Foundation
import PackageDescription

// MLX as a Swift package: mlx.core built in, mlx.nn and the rest of the Python
// package as bytecode in a zip. Adds about 15.6 MB to an iOS app: 11.9 of code,
// 3.4 of Metal kernels and 0.2 of Python. The core is a prebuilt static library per SDK,
// published as a release by Swift/build-mlx.sh: rebuild it for a new MLX or a new
// Python minor version, not for a patch release.
let cpythonOverride = ProcessInfo.processInfo.environment["SWIFTPY_CPYTHON_PATH"]

// Resource targets can't vary by platform, so each Metal platform's kernels get
// one of their own; a simulator slice has no Metal.
let kernels = [("macos", Platform.macOS), ("ios", .iOS), ("xros", .visionOS)].map { os, platform in
    (
        Target.target(name: "mlx_metal_\(os)", path: "Swift/Sources/mlx_metal_\(os)", resources: [.copy("default.metallib")]),
        Target.Dependency.target(name: "mlx_metal_\(os)", condition: .when(platforms: [platform]))
    )
}

let package = Package(
    name: "mlx",
    platforms: [.macOS("15.4"), .iOS("18.4"), .visionOS("2.4")],
    products: [
        .library(name: "mlx", targets: ["mlx"]),
    ],
    dependencies: [
        cpythonOverride.map { .package(path: $0) }
            ?? .package(url: "https://github.com/libswiftpy/cpython.git", exact: "3.15.2-swiftpy.2"),
    ],
    targets: kernels.map(\.0) + [
        .binaryTarget(
            name: "MLXCore",
            url: "https://github.com/libswiftpy/mlx/releases/download/0.32.4-swiftpy.1/MLXCore.xcframework.zip",
            checksum: "aec34abc29fa2d8af10fb904be26cc24c33e3b6dc849dd7f9290c0e6ea3da773"
        ),
        .target(
            name: "Cmlxcore",
            dependencies: ["MLXCore"],
            path: "Swift/Sources/Cmlxcore",
            linkerSettings: [
                .linkedLibrary("c++"),
                .linkedFramework("Accelerate"),
                .linkedFramework("Metal"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("Foundation"),
            ]
        ),
        .target(
            name: "mlx",
            dependencies: [.product(name: "PythonModules", package: "cpython"), "Cmlxcore"] + kernels.map(\.1),
            path: "Swift/Sources/mlx",
            exclude: ["modules.txt"],
            plugins: [.plugin(name: "StageStdlib", package: "cpython")]
        ),
        .testTarget(
            name: "MLXTests",
            dependencies: ["mlx", .product(name: "Python", package: "cpython")],
            path: "Swift/Tests/MLXTests"
        ),
    ]
)

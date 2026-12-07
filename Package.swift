// swift-tools-version: 6.2
import Foundation
import PackageDescription

let packageRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path
let rustCoreLibrary = "\(packageRoot)/core/target/release/libopenboard_core.a"
// Release builds optimize for size; build.sh retries with -O if a compiler crashes on that.
let releaseOptimization = ProcessInfo.processInfo.environment["OPENBOARD_SWIFT_OPTIMIZE"] ?? "-Osize"
// Swift 6.2.4 emits incomplete DWARF 5 name indexes (including KeyPath entries),
// which fail dsymutil's input verification. DWARF 4 keeps full, valid debug info.
// See tools/debug-symbols.md for the reproduction and removal check.
let debugInfoSettings: [SwiftSetting] = [
    .unsafeFlags(["-dwarf-version=4"], .when(platforms: [.macOS])),
]

let package = Package(
    name: "OpenBoard",
    platforms: [.macOS(.v15)],
    targets: [
        .target(
            name: "OpenBoardCoreFFI",
            linkerSettings: [
                // A full path, not -l: the same folder also holds the .dylib, which the linker would prefer.
                .unsafeFlags([rustCoreLibrary]),
                .linkedLibrary("iconv"),
                // The core uses the system's SQLite (see core/Cargo.toml).
                .linkedLibrary("sqlite3"),
            ]
        ),
        .target(
            name: "OpenBoardCore",
            dependencies: ["OpenBoardCoreFFI"],
            swiftSettings: debugInfoSettings + [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "OpenBoard",
            dependencies: ["OpenBoardCore"],
            swiftSettings: debugInfoSettings + [
                .defaultIsolation(MainActor.self),
                // Smaller code; SwiftUI does the heavy drawing, so the app's own code isn't hot.
                .unsafeFlags([releaseOptimization], .when(configuration: .release)),
            ]
        ),
        .testTarget(
            name: "OpenBoardTests",
            dependencies: ["OpenBoard"],
            swiftSettings: debugInfoSettings
        ),
    ]
)

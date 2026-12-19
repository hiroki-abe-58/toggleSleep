// swift-tools-version: 6.0
import PackageDescription

// scripts/build.sh turns these products into build/ToggleSleep.app.
let package = Package(
    name: "ToggleSleep",
    platforms: [.macOS(.v12)],
    targets: [
        // The rules (state, timer, safeguards) shared by the app and the command-line tool.
        .target(name: "ToggleSleepCore"),
        // The Dock app.
        .executableTarget(name: "ToggleSleep", dependencies: ["ToggleSleepCore"]),
        // Installed as `togglesleep`. The target name differs by more than case from the
        // app's so both build on a case-insensitive volume.
        .executableTarget(name: "ToggleSleepCLI", dependencies: ["ToggleSleepCore"]),
        .testTarget(
            name: "ToggleSleepTests",
            dependencies: ["ToggleSleepCore", "ToggleSleep", "ToggleSleepCLI"]
        ),
    ]
)

// swift-tools-version: 6.0
// YearOSCore holds every rule of the planner that does not need a screen:
// dates, budget math, recurrence, search, onboarding mapping, JSON archives,
// themes and AI prompts. It builds and tests on macOS and Linux.
import PackageDescription

let package = Package(
    name: "YearOSCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "YearOSCore", targets: ["YearOSCore"])
    ],
    targets: [
        .target(name: "YearOSCore"),
        .testTarget(name: "YearOSCoreTests", dependencies: ["YearOSCore"])
    ]
)

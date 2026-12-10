// swift-tools-version: 6.0
import PackageDescription

// Deliberately the CORE products only. A2UISwiftUI (the SwiftUI adapter) fails
// to build with Command Line Tools alone — its @Entry macro needs the
// SwiftUIMacros plugin host that ships with Xcode. See the repo README.
let package = Package(
  name: "A2UISurfaceFixtureHost",
  platforms: [.macOS(.v14)],
  dependencies: [
    .package(url: "https://github.com/a2ui-project/a2ui", exact: "0.13.0+swift"),
  ],
  targets: [
    .target(
      name: "Host",
      dependencies: [
        .product(name: "A2UISwiftCore", package: "a2ui"),
        .product(name: "BasicCatalog", package: "a2ui"),
      ]
    ),
    .testTarget(name: "SurfaceFixtureTests", dependencies: ["Host"]),
  ]
)

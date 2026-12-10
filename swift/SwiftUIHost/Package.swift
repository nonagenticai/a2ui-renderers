// swift-tools-version: 6.0
import PackageDescription

// A SEPARATE package on purpose: its dependency graph includes A2UISwiftUI,
// which needs the SwiftUIMacros shim under Command Line Tools. Keeping it out
// of the parent Package.swift means `swift build` at swift/ stays a
// shim-free, core-only gate. Build this one with:
//   swift build -Xswiftc -load-plugin-library -Xswiftc <shim>/libSwiftUIMacros.dylib
let package = Package(
  name: "A2UISwiftUIHost",
  platforms: [.macOS(.v14)],
  dependencies: [
    .package(url: "https://github.com/a2ui-project/a2ui", exact: "0.13.0+swift"),
  ],
  targets: [
    .executableTarget(name: "SwiftUIRenderCheck", dependencies: ["SwiftUIHost"]),
    .target(
      name: "SwiftUIHost",
      dependencies: [
        .product(name: "A2UISwiftCore", package: "a2ui"),
        .product(name: "A2UISwiftUI", package: "a2ui"),
        .product(name: "BasicCatalog", package: "a2ui"),
        .product(name: "BasicCatalogSwiftUI", package: "a2ui"),
      ]
    ),
  ]
)

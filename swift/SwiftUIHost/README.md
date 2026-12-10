# SwiftUI host — upstream `A2UISwiftUI` renders our fixture

A separate package because its dependency graph includes `A2UISwiftUI`,
which needs the `SwiftUIMacrosCompat` shim under Command Line Tools. Keeping
it out of `../Package.swift` means plain `swift build` there stays a
shim-free, core-only gate.

- `Sources/SwiftUIHost/SwiftUIHost.swift` — `SurfaceHost`: the upstream
  `Surface(viewModel:catalogs:)` view over a processed `SurfaceViewModel`,
  with `BasicCatalogImplementation.allCatalogs`.
- `Sources/SwiftUIRenderCheck/main.swift` — the render proof, an executable
  because the CLT toolchain ships neither XCTest nor Swift Testing.

## Reproduce (from `swift/`, with the shim built)

```bash
./SwiftUIMacrosCompat/build-shim.sh        # -> /tmp/a2ui-swiftui-shim/libSwiftUIMacros.dylib
cd SwiftUIHost
swift build -Xswiftc -load-plugin-library -Xswiftc /tmp/a2ui-swiftui-shim/libSwiftUIMacros.dylib
.build/debug/SwiftUIRenderCheck ../../fixtures/home-hero.json
```

Recorded 2026-12-10:

```
PASS rendered home-hero via A2UISwiftUI: 600x800, 35274 bytes -> /tmp/home-hero-swiftui.png
file /tmp/home-hero-swiftui.png
# PNG image data, 600 x 800, 8-bit/color RGBA, non-interlaced
```

The image contains the hero eyebrow, headline, body, both Buttons
("Explore the design", "Play the Conveyor game demo") and the footer line — the
upstream SwiftUI adapter renders our Basic Catalog surface, not just parses it.

Limits stated plainly:

- This is the **upstream SwiftUI adapter** rendering under CLT via the
  `SwiftUIMacrosCompat` shim. An Xcode toolchain (which ships
  `libSwiftUIMacros.dylib`) remains the supported path.
- No test target: XCTest and Swift Testing are not linkable modules in CLT, so
  the check is an executable with an exit code, not `swift test`.
- A trailing "·" line appears between the body and the buttons; it is the
  adapter's rendering of an empty component slot in the fixture, not a host
  defect. Left as-is rather than patching upstream.

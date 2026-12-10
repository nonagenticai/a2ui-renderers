# Swift hosts

Two levels, two different statuses:

| Piece | Status |
|---|---|
| `A2UISwiftCore` + `BasicCatalog` (this package's `Host` target) | **BUILD PASS** — `swift build` completes |
| `A2UISwiftUI` (the upstream SwiftUI adapter) | **STATUS BLOCKED** with Command Line Tools only |
| `swift test` (the existing XCTest target) | **STATUS BLOCKED** — XCTest is not in CLT |

Toolchain: Apple Swift 6.3.3 (swiftlang-6.3.3.1.3), `xcode-select -p` =
`/Library/Developer/CommandLineTools`; no Xcode installed.

## What passes

```
cd swift && swift build
[286/286] Compiling BasicCatalog RequiredFunction.swift
[288/288] Emitting module Host
Build complete! (130.96s)
```

## What is blocked: the SwiftUI adapter

```
cd swift && swift build --target A2UISwiftUI
```

Exit code 1; 73 `error:` lines across two files, all caused by the missing
macro plugin (SwiftPM compiles files in parallel, so which pair prints first
varies between runs). The two shapes:

```
.../A2UISwiftUI/A2UISurfaceMetadataKey.swift:20:35: error: external macro
implementation type 'SwiftUIMacros.EntryMacro' could not be found for macro
'Entry()'; plugin for module 'SwiftUIMacros' not found

.../A2UISwiftUI/A2UICatalogsKey.swift:23:35: error: extensions must not
contain stored properties
```

(A `--product A2UISwiftUI` build does not even reach the adapter: the product
belongs to the dependency package, so SwiftPM builds the root default targets
and reports success — do not read that as a pass.)

### Why

`SwiftUICore`'s swiftinterface at
`/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk/System/Library/Frameworks/SwiftUICore.framework/Modules/SwiftUICore.swiftmodule/arm64e-apple-macos.swiftinterface:2944`
declares

```swift
@attached(accessor) @attached(peer, names: prefixed(__Key_))
public macro Entry() = #externalMacro(module: "SwiftUIMacros", type: "EntryMacro")
```

The implementation ships as Xcode's
`.../usr/lib/swift/host/plugins/libSwiftUIMacros.dylib`. Command Line Tools
ships only `libObservationMacros.dylib`, `libSwiftMacros.dylib` and
`libTestingMacros.dylib` in that directory; `find / -iname '*SwiftUIMacros*'`
finds nothing. The adapter uses `@Entry` in seven places (5 in
`A2UISwiftUI`, 2 in `BasicCatalogSwiftUI`).

### Experiment: a local `SwiftUIMacros` stand-in

`SwiftUIMacrosCompat/` implements `EntryMacro` (peer `__Key_<name>:
EnvironmentKey` with a computed `defaultValue`, plus get/set accessors) against
the swift-syntax 604.0.0 checkout, and `build.sh` links it into a dylib. Two
things were proven, and neither is a pass:

1. Loaded with
   `swift build --target A2UISwiftUI -Xswiftc -load-plugin-library -Xswiftc <dylib>`,
   the statically linked dylib builds and loads, and the compiler rejects it:
   `error: type 'SwiftUIMacros.EntryMacro' is not a valid macro implementation
   type in library plugin ...`.
2. Linked dynamically against the toolchain's
   `/usr/lib/swift/host/libSwiftSyntax*.dylib` instead, the link fails on
   symbols the toolchain does not export
   (`symbol not found in flat namespace '_$s11SwiftParser0B0V0A7VersionOMn'`,
   `ReplacingChildData.Parent`).

Both failures have one cause: `libSwiftInProcPluginServer.dylib` preloads the
toolchain's own `libSwiftSyntaxMacros.dylib`, so the plugin's macro types must
be built against the *same* swift-syntax build. The toolchain's copy has no
`ReplacingChildData` symbol (swift-syntax 604.0.0 exports it), so it is an
older release — 603.x, matching Swift 6.3 — while the only swift-syntax in the
package cache is 604.0.0.

### What would unblock it

- Xcode installed (its toolchain ships `libSwiftUIMacros.dylib`) — the
  upstream-supported path; or
- rebuild `SwiftUIMacrosCompat` against swift-syntax **603.0.0** and link it
  dynamically against `/usr/lib/swift/host/lib*.dylib` with
  `-rpath /Library/Developer/CommandLineTools/usr/lib/swift/host`; or
- an upstream change that replaces `@Entry` with explicit `EnvironmentKey` +
  computed property declarations.

Until one of those lands, this repository claims no SwiftUI adapter build and
no SwiftUI host. The host to add is an enum wrapping
`Surface.makeWithBasicCatalogs(viewModel:)` over a `MessageProcessor` loaded
with `BasicCatalog.allCatalogs`, plus a `Surface.render(node:using:)`
assertion for the fixture's root node.

## Tests

- `import XCTest` → `error: no such module 'XCTest'` (CLT has no XCTest), so
  the existing `SurfaceFixtureTests` target cannot build and `swift test`
  cannot run it.
- Swift **Testing** *is* present in CLT 6.3:
  `swiftc -typecheck x.swift -F /Library/Developer/CommandLineTools/Library/Developer/Frameworks`
  accepts `import Testing` + `@Test` + `#expect`. It is untested end to end
  here (`swift test` was never reached), and no test in this repository uses
  it yet.

## Reproducing

```bash
cd swift && swift build                 # PASS (core only)
cd swift && swift build --target A2UISwiftUI   # BLOCKED, errors above
./SwiftUIMacrosCompat/build.sh          # experiment; see README
```

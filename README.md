# a2ui-renderers

Proof that nonagentic.ai's committed A2UI 1.0 surfaces render through the
protocol's **upstream** renderer SDKs — not only through our own web client.

Each host does the same three things, and that is the acceptance test:

1. load a committed fixture from [`fixtures/`](fixtures/) — real surfaces the
   live site serves, with their SHA-256 recorded in [`fixtures/SOURCES.md`](fixtures/SOURCES.md);
2. hand the `createSurface` message to the upstream SDK's processor;
3. assert a known string renders, the Button's action is delivered, and the
   surface's accessibility text is present.

A host that cannot resolve or run its upstream package in CI is recorded as
**blocked with the command that proved it** in this README — never claimed.

## Hosts and pinned upstream versions

| Host | SDK | Version | Test | Status |
|---|---|---|---|---|---|
| `web/react` | `@a2ui/react` | 0.17.1 | vitest + jsdom | **PASS** (5 tests) |
| `web/lit` | `@a2ui/lit` | 0.17.1 | vitest + jsdom | **PASS** (3 tests) |
| `web/angular` | `@a2ui/angular` | 0.18.0 | `ng test` (vitest runner) | **PASS** (3 tests) |

All three web hosts resolve a single `@a2ui/web_core` **0.18.0**. That is the
pairing the packages declare: `@a2ui/react` 0.17.1 and `@a2ui/lit` 0.17.1
depend on `web_core ^0.18.0`, while `@a2ui/angular` 0.18.0 does the same.
What 0.18 changed is small for a host: it splits the Lit-free universal host
helpers out to the new `@a2ui/web_core/universal/host` entry point, and the
0.17.1 React/Lit renderers import from there (0.17.0 imported from
`@a2ui/web_core/universal`). The breaking changes are expression-name
validation, strict `ValidationResult.valid`, ChoicePicker width and
accessibility fallback — none touch these fixtures. The trap is the version
pair: a 0.17.0 renderer with web_core 0.18.0 makes Bun/npm install a second
nested web_core 0.17.0, and every universal surface then renders an upgraded
`<a2ui-basic-column>` with no children. `web/react/tests/repro-empty.test.tsx`
guards this: it dumps `container.innerHTML` and fails when the surface is empty.
| `flutter/` | `a2ui_flutter` | 0.6.0 (Flutter 3.50.2) | `flutter test` | **PASS** (1 widget test: fixture text + Button action) |
| `swift/` | `A2UISwiftCore` + `BasicCatalog` | v0.13.0+swift | `swift build` | **BUILD PASS** — `swift test` needs XCTest (Command Line Tools has none); a macos-14 CI job was cancelled by the platform before running any step, so the test is unclaimed |
| `swift/SwiftUIHost/` | `A2UISwiftUI` (upstream adapter) | v0.13.0+swift | `SwiftUIRenderCheck` (executable; CLT has no test framework) | **RENDER PASS** — the adapter renders `home-hero` to a 600×800 PNG containing the hero copy and both Buttons. Built under CLT with the locally built `SwiftUIMacrosCompat` shim; recorded, not in CI |
| `compose/` | `androidx.compose.material3:material3-a2ui` | 1.0.0-alpha03 | `./gradlew test` (Robolectric, JVM) | **PASS** (2 tests) — fixture components render, Button action reaches `outboundEvents`; alpha03 itself accepts only v0.9 envelopes, so the fixture's v1.0 envelope is rejected (proven by the second test) and the test down-converts the envelope. See [`compose/README.md`](compose/README.md) |

Protocol version: A2UI **1.0**. The web renderers are 0.17.1 (Angular 0.18.0)
on `@a2ui/web_core` 0.18.0 while the protocol is 1.0; the fixtures carry
`"version": "1.0"` and the Basic Catalog id.

## Fixtures

`book-editions.json`, `home-hero.json`, `applications.json` and `element-gallery.json` are copied
byte-for-byte from the live site's committed artefacts
(`nonagenticai/nonagentic_homepage`, `assets/a2ui/en/`). They exercise Text,
Column, Row, Card, Image, Button, List and the 35-family gallery (the hero image, products,
downloads and the form's TextField, plus the table, callout and chart compositions), and the site's presentation extension
(`component["@metadata"].extensions.html`) — a host that ignores the extension
still renders a valid tree.

## What this repo does NOT do

- It does not publish or republish any upstream SDK.
- It does not define a new catalog. The fixtures use the A2UI 1.0 Basic Catalog.
- It makes no claim about an SDK whose test does not run here.

## CI

`.github/workflows/web.yml` (React/Lit/Angular), `flutter.yml` and `compose.yml`
run on GitHub-hosted runners for `main` and `master`. All three are green on the
latest main commit. The Compose job installs Android SDK 37.1 and runs the
Robolectric tests on a JVM; no emulator is used.

## Notes per platform

- **Flutter**: `flutter test` renders `fixtures/home-hero.json` through
  `a2ui_flutter` 0.6.0 (Flutter 3.50.2): the known text is found and the
  fixture Button dispatches `open` with its URL.
- **SwiftUI adapter**: the core products build (`swift build`); `A2UISwiftUI`
  also builds under CLT **with the locally built `SwiftUIMacrosCompat` shim**
  (`@Entry`, the `-enable-library-evolution` + Swift 5 mode requirements and the
  renamed `CompilerSwiftSyntax*` namespace are in [`swift/README.md`](swift/README.md)).
  `swift/SwiftUIHost/` then renders `home-hero` through the upstream `Surface`
  view: `SwiftUIRenderCheck` writes a 600×800 PNG with the hero copy and both
  Buttons. Xcode remains the supported toolchain, CLT has no XCTest or Swift
  Testing module, and the macos-14 CI job never starts — so this is a recorded
  proof, not a CI gate.
- **Compose**: `androidx.compose.material3:material3-a2ui:1.0.0-alpha03` is the
  real coordinate (`androidx.a2ui.compose:compose` is 404). It renders on a JVM
  under Robolectric (no emulator); AGP 9.3.1 and compileSdk 37.1 are required
  by the AAR metadata. The upstream parser and catalog are v0.9-only despite the
  artifact name, so the committed v1.0 envelope is rejected with
  `Unsupported protocol version: 1.0. expected: [v0.9, v0.9.1]`; the host
  down-converts only the envelope and renders the committed components.
  Details and exact commands: [`compose/README.md`](compose/README.md).

## Run

```bash
# web hosts
cd web/react && bun install && bun run test   # same shape in web/lit, web/angular
# flutter
cd flutter && flutter test
# swift (core; the XCTest target cannot run under CLT)
cd swift && swift build
# compose
cd compose && ./gradlew test
```

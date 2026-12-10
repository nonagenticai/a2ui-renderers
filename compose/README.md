# Compose host — `androidx.compose.material3:material3-a2ui:1.0.0-alpha03`

JVM proof (Robolectric; no emulator, no GUI) that the upstream Material 3 A2UI renderer draws
this repository's committed A2UI fixture, plus the exact limit of what it accepts.

## Result

`./gradlew test` — **2 tests, 0 failures** (2026-12-10, m4).

| Test | Proves |
|---|---|
| `committedComponentPayloadsRenderThroughMaterial3A2ui` | `fixtures/home-hero.json`'s Text/Column/Button payloads render through upstream `A2uiSurface`; `onNodeWithText` finds `AI that finishes the work…`, `and proves it`, and `Explore the design`; tapping the fixture Button emits `A2uiClientEventMessage(type=open, surfaceId=home-hero-en, componentId=act_a1, context={url=https://conveyor.nonagentic.ai/design/})` on `outboundEvents`. |
| `committedV1EnvelopeIsRejectedByAlpha03` | The fixture **as committed** is rejected: the parser's only supported envelopes are `v0.9`/`v0.9.1`, not `1.0`. Error emitted on `outboundEvents`: `Unsupported protocol version: 1.0. expected: [v0.9, v0.9.1]`. No surface is created. |

### What alpha03 does not support

The artifact version says `1.0.0-alpha03`, but its protocol support is v0.9:

- `A2uiJsonMessageParser.SUPPORTED_VERSIONS` = `[v0.9, v0.9.1]`.
- The Material 3 basic catalog declares `https://a2ui.org/specification/v0_9/catalogs/basic/catalog.json`
  (source TODO `b/547900174`: "update to v1.0 once the support for it is implemented").
- `createSurface` parsing skips inline `components`; the renderer expects a separate
  `updateComponents` message.

`src/main/.../Material3A2uiHost.kt` ships `A2ui10Fixture`, the minimal envelope adapter used by the
render test: protocol `v0.9`, the catalog id the renderer declares, and the fixture's component
array sent as `updateComponents`. The component payloads are passed through untouched.

So this host **does** prove the upstream Compose renderer works on the fixture's components; it
does **not** prove A2UI 1.0 protocol support in alpha03, because there is none.

## Environment used

- Temurin JDK 17.0.21.1 (`~/jdk17`), Gradle 9.9.3 wrapper, AGP 9.3.1 (built-in Kotlin 2.2.20).
- Android SDK: command-line tools 15859902, `platforms;android-37.1`, `build-tools;37.0.0`
  (`ANDROID_HOME=~/Android/Sdk`). AGP requires compileSdk 37.1 (AAR metadata
  `minCompileSdk=37`, `minCompileMinorSdk=1`, `minAndroidGradlePluginVersion=9.3.1`).
- Robolectric 4.18.1 runs the test on runtime SDK 35. SDK 36 needs Java 21
  (`Failed to create a Robolectric sandbox: Android SDK 36 requires Java 21 (have Java 17)`).

## Run

```bash
export JAVA_HOME=~/jdk17/Contents/Home
export ANDROID_HOME=~/Android/Sdk
cd compose && ./gradlew test
```

First run downloads the Gradle distribution and Maven dependencies.

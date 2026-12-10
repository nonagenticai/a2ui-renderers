# Flutter host — A2UI 1.0 fixture

Renders the committed fixture `../fixtures/home-hero.json` (a `createSurface`
for surface `home-hero-en` with Text/Column/Button components) through the
**upstream** `a2ui_flutter` package, using `a2ui_core`'s `MessageProcessor`
and `A2uiSurface`.

Status: **PASS** (2026-12-10). `flutter test` exits 0 with 1 test.

## Pinned versions

| Component | Version |
|---|---|
| Flutter SDK | 3.50.2 stable (macOS arm64), framework rev `7ba05ddf9b` |
| Dart SDK | 3.14.2 (bundled with Flutter 3.50.2) |
| `a2ui_flutter` | 0.6.0 |
| `a2ui_core` | 0.10.0 |

`a2ui_flutter` 0.6.0 requires `flutter >=3.47.0` and Dart `>=3.13.0`;
Flutter 3.50.2 satisfies both. The exact resolved versions are in
`pubspec.lock`.

## Install the SDK (not present on a clean machine)

```bash
mkdir -p ~/flutter-download
curl -fL -o ~/flutter-download/flutter_macos_3.50.2-stable.zip \
  https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_3.50.2-stable.zip
mkdir -p ~/flutter-sdk-stage
/usr/bin/unzip -q ~/flutter-download/flutter_macos_3.50.2-stable.zip -d ~/flutter-sdk-stage
mv ~/flutter-sdk-stage/flutter ~/flutter-sdk
export PATH="$HOME/flutter-sdk/bin:$PATH"
flutter --version   # Flutter 3.50.2 • Dart 3.14.2
```

## Run the checks

Run from this directory (`flutter/`); `flutter test` sets its working
directory to the package root, which is why the test reads
`../fixtures/home-hero.json` and not a copy.

```bash
export PATH="$HOME/flutter-sdk/bin:$PATH"
cd flutter
flutter pub get
flutter test
flutter analyze
```

Observed on 2026-12-10:

```text
$ flutter test
00:00 +0: loading .../test/home_hero_test.dart
00:00 +0: home-hero fixture renders its text and dispatches a button action
00:03 +1: All tests passed!

$ flutter analyze
No issues found!
```

### What the test proves

`test/home_hero_test.dart` loads the real fixture, processes it with
`MessageProcessor<ComponentImplementation>(catalogs: [basicCatalog()], ...)`,
fetches `processor.model.getSurface('home-hero-en')` and pumps an
`A2uiSurface` inside a `MaterialApp`/`Scaffold`:

(a) known fixture text renders — `AI that finishes the work — `,
    `and proves it`, `A production system for AI work`;
(b) the `Button` with id `act_a1` exists as an `OutlinedButton` labelled
    `Explore the design` and, when tapped, dispatches one action with
    `name: open`, `sourceComponentId: act_a1`, `surfaceId: home-hero-en`
    and `context.url == https://conveyor.nonagentic.ai/design/`.

## Running the app interactively

`lib/main.dart` is the host entry point. It resolves `../fixtures/home-hero.json`
by default; override with `--dart-define=FIXTURE=<path>`. This package ships
no platform runner directories (the definition of done is the widget test);
add one if an interactive run is wanted:

```bash
export PATH="$HOME/flutter-sdk/bin:$PATH"
cd flutter
flutter create --platforms=macos .
flutter run -d macos
```

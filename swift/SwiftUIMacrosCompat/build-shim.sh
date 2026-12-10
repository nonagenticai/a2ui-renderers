#!/bin/bash
# Build a SwiftUIMacros stand-in plugin so the upstream SwiftUI adapter builds
# with Command Line Tools only (no Xcode). See ../README.md, update 2026-12-10.
#
# The CLT plugin server preloads swift-syntax under the renamed module
# namespace CompilerSwiftSyntax*. Modules must therefore be generated with
# those names (module aliases), with library evolution, and in Swift 5 mode
# (the toolchain's dylibs are resilient; Swift 6 mode rejects switching over
# the now-resilient enums). Then link the macro dynamically against the
# toolchain's own dylibs so the preloaded images are reused.
set -euo pipefail
TC=/Library/Developer/CommandLineTools
SDK=$TC/SDKs/MacOSX.sdk
HERE=$(cd "$(dirname "$0")" && pwd)
WORK=${1:-/tmp/a2ui-swiftui-shim}
SS_VERSION=603.0.2
SS="$WORK/swift-syntax"
OUT="$WORK/modules"
mkdir -p "$WORK" "$OUT"

if [ ! -d "$SS" ]; then
  git clone --depth 1 --branch "$SS_VERSION" https://github.com/swiftlang/swift-syntax.git "$SS"
fi

COMMON=(
  -swift-version 5 -parse-as-library -target arm64-apple-macosx14.0 -sdk "$SDK"
  -enable-library-evolution -I "$OUT"
  -Xcc -fmodule-map-file=$SS/Sources/_SwiftSyntaxCShims/include/module.modulemap
  -Xcc -I -Xcc $SS/Sources/_SwiftSyntaxCShims/include
  -module-cache-path "$WORK/mcache"
)
ALIASES=(
  -module-alias SwiftSyntax=CompilerSwiftSyntax
  -module-alias SwiftDiagnostics=CompilerSwiftDiagnostics
  -module-alias SwiftParser=CompilerSwiftParser
  -module-alias SwiftBasicFormat=CompilerSwiftBasicFormat
  -module-alias SwiftOperators=CompilerSwiftOperators
  -module-alias SwiftIfConfig=CompilerSwiftIfConfig
  -module-alias SwiftParserDiagnostics=CompilerSwiftParserDiagnostics
  -module-alias SwiftSyntaxBuilder=CompilerSwiftSyntaxBuilder
  -module-alias SwiftSyntaxMacros=CompilerSwiftSyntaxMacros
)
for m in SwiftSyntax509 SwiftSyntax510 SwiftSyntax600 SwiftSyntax601 SwiftSyntax602 SwiftSyntax603; do
  swiftc "${COMMON[@]}" -module-name "$m" -emit-module -emit-module-path "$OUT/$m.swiftmodule" \
    $(find "$SS/Sources/VersionMarkerModules/$m" -name '*.swift')
done

build() {
  local mod="$1" dir="$2"
  swiftc "${COMMON[@]}" "${ALIASES[@]}" -module-name "$mod" \
    -emit-module -emit-module-path "$OUT/$mod.swiftmodule" \
    $(find "$dir" -name '*.swift' ! -path '*Documentation.docc*')
}
build CompilerSwiftSyntax             "$SS/Sources/SwiftSyntax"
build CompilerSwiftDiagnostics        "$SS/Sources/SwiftDiagnostics"
build CompilerSwiftParser             "$SS/Sources/SwiftParser"
build CompilerSwiftBasicFormat        "$SS/Sources/SwiftBasicFormat"
build CompilerSwiftOperators          "$SS/Sources/SwiftOperators"
build CompilerSwiftParserDiagnostics  "$SS/Sources/SwiftParserDiagnostics"
build CompilerSwiftSyntaxBuilder      "$SS/Sources/SwiftSyntaxBuilder"
build CompilerSwiftIfConfig           "$SS/Sources/SwiftIfConfig"
build CompilerSwiftSyntaxMacros       "$SS/Sources/SwiftSyntaxMacros"

# Linker search names for the toolchain's dylibs (their Swift modules are
# Compiler*, the files are libSwiftSyntax*.dylib).
LINK="$WORK/link"; mkdir -p "$LINK"
for pair in "CompilerSwiftSyntax:libSwiftSyntax" "CompilerSwiftSyntaxMacros:libSwiftSyntaxMacros" \
  "CompilerSwiftSyntaxBuilder:libSwiftSyntaxBuilder" "CompilerSwiftParser:libSwiftParser" \
  "CompilerSwiftDiagnostics:libSwiftDiagnostics" "CompilerSwiftIfConfig:libSwiftIfConfig" \
  "CompilerSwiftOperators:libSwiftOperators" "CompilerSwiftBasicFormat:libSwiftBasicFormat" \
  "CompilerSwiftParserDiagnostics:libSwiftParserDiagnostics"; do
  ln -sf "$TC/usr/lib/swift/host/${pair##*:}.dylib" "$LINK/lib${pair%%:*}.dylib"
done

swiftc -emit-library -module-name SwiftUIMacros -parse-as-library \
  -swift-version 5 -target arm64-apple-macosx14.0 -sdk "$SDK" \
  -I "$OUT" "${ALIASES[@]}" \
  -Xcc -fmodule-map-file=$SS/Sources/_SwiftSyntaxCShims/include/module.modulemap \
  -Xcc -I -Xcc $SS/Sources/_SwiftSyntaxCShims/include \
  -L "$LINK" -L "$TC/usr/lib/swift/host" \
  -lCompilerSwiftSyntaxMacros -lCompilerSwiftSyntax -lCompilerSwiftSyntaxBuilder \
  -lCompilerSwiftParser -lCompilerSwiftDiagnostics -lCompilerSwiftIfConfig \
  -lCompilerSwiftOperators -lCompilerSwiftBasicFormat -lCompilerSwiftParserDiagnostics \
  -Xlinker -rpath -Xlinker "$TC/usr/lib/swift/host" \
  -o "$WORK/libSwiftUIMacros.dylib" "$HERE/EntryMacro.swift"

echo "built $WORK/libSwiftUIMacros.dylib"
echo
echo "Build the adapter:"
echo "  cd $(dirname "$HERE") && swift build --target A2UISwiftUI \\"
echo "    -Xswiftc -load-plugin-library -Xswiftc $WORK/libSwiftUIMacros.dylib"

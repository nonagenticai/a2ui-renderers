#!/usr/bin/env bash
# EXPERIMENT — does NOT unblock the adapter yet. See ../README.md.
#
# Builds a local stand-in for Apple's `SwiftUIMacros` plugin (which CLT does
# not ship) from the swift-syntax checkout in swift/.build. The dylib builds
# and loads, but the compiler rejects it with:
#   type 'SwiftUIMacros.EntryMacro' is not a valid macro implementation type
# because the toolchain's libSwiftInProcPluginServer.dylib preloads its own
# libSwiftSyntaxMacros.dylib, and this dylib embeds a second copy (swift-syntax
# 604.0.0, statically linked). The toolchain's copy is older: it has no
# ReplacingChildData symbol, which swift-syntax 604 exports.
#
# Usage: ./build.sh   (requires `swift build` to have run once in swift/)
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"   # swift/SwiftUIMacrosCompat
swift_dir="$(cd "$here/.." && pwd)"                     # swift
syntax="$swift_dir/.build/checkouts/swift-syntax"

if [[ ! -d "$syntax" ]]; then
  echo "swift-syntax checkout missing; run 'swift build' in $swift_dir first" >&2
  exit 1
fi

bin="$(swift build --package-path "$syntax" -c debug --show-bin-path)"
swift build --package-path "$syntax" -c debug \
  --target SwiftCompilerPlugin --target SwiftSyntaxMacros >/dev/null

# Every SwiftSyntax module the plugin needs, statically linked (the shape
# SwiftPM itself uses for macro targets).
objs=(
  "$bin"/SwiftSyntax.build/*.o
  "$bin"/SwiftBasicFormat.build/*.o
  "$bin"/SwiftDiagnostics.build/*.o
  "$bin"/SwiftParser.build/*.o
  "$bin"/SwiftParserDiagnostics.build/*.o
  "$bin"/SwiftSyntaxBuilder.build/*.o
  "$bin"/SwiftSyntaxMacros.build/*.o
  "$bin"/SwiftSyntaxMacroExpansion.build/*.o
  "$bin"/SwiftCompilerPlugin.build/*.o
  "$bin"/SwiftCompilerPluginMessageHandling.build/*.o
  "$bin"/SwiftOperators.build/*.o
  "$bin"/SwiftIfConfig.build/*.o
  "$bin"/_SwiftSyntaxCShims.build/*.o
)

mkdir -p "$here/.build"
swiftc -emit-library -parse-as-library -module-name SwiftUIMacros \
  -I "$bin/Modules" \
  -I "$syntax/Sources/_SwiftSyntaxCShims/include" \
  -I "$syntax/Sources/_SwiftLibraryPluginProviderCShims/include" \
  "$here/Sources/SwiftUIMacros/EntryMacro.swift" \
  "${objs[@]}" \
  -o "$here/.build/libSwiftUIMacros.dylib"

echo "built $here/.build/libSwiftUIMacros.dylib (loads; not accepted — see README)"

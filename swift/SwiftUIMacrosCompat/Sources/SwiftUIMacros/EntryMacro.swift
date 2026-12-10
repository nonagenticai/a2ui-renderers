// A local stand-in for Apple's `SwiftUIMacros` compiler plugin.
//
// SwiftUICore's swiftinterface declares `@Entry` as
//   @attached(accessor) @attached(peer, names: prefixed(__Key_))
//   public macro Entry() = #externalMacro(module: "SwiftUIMacros", type: "EntryMacro")
// but Command Line Tools ships no libSwiftUIMacros.dylib (Xcode does). This
// module implements the documented expansion — a private EnvironmentKey peer
// and a subscript-backed accessor — so the *unmodified* upstream SwiftUI
// adapter sources compile on a CLT-only machine.
//
// It is not Apple's implementation and is never loaded outside this proof.

import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxMacros

public struct EntryMacro: AccessorMacro, PeerMacro {
  public static func expansion(
    of node: AttributeSyntax,
    providingAccessorsOf declaration: some DeclSyntaxProtocol,
    in context: some MacroExpansionContext
  ) throws -> [AccessorDeclSyntax] {
    guard
      let varDecl = declaration.as(VariableDeclSyntax.self),
      let pattern = varDecl.bindings.first?.pattern.as(IdentifierPatternSyntax.self)
    else { return [] }
    let name = pattern.identifier.trimmedDescription
    return [
      AccessorDeclSyntax(stringLiteral: "get { self[__Key_\(name).self] }"),
      AccessorDeclSyntax(stringLiteral: "set { self[__Key_\(name).self] = newValue }"),
    ]
  }

  public static func expansion(
    of node: AttributeSyntax,
    providingPeersOf declaration: some DeclSyntaxProtocol,
    in context: some MacroExpansionContext
  ) throws -> [DeclSyntax] {
    guard
      let varDecl = declaration.as(VariableDeclSyntax.self),
      let binding = varDecl.bindings.first,
      let pattern = binding.pattern.as(IdentifierPatternSyntax.self),
      let type = binding.typeAnnotation?.type
    else { return [] }
    let name = pattern.identifier.trimmedDescription
    let value = binding.initializer?.value.trimmedDescription ?? "fatalError()"
    return [
      DeclSyntax(
        stringLiteral: """
          private struct __Key_\(name): SwiftUICore.EnvironmentKey {
            static var defaultValue: \(type.trimmedDescription) { \(value) }
          }
          """)
    ]
  }
}

@main
struct Plugin: CompilerPlugin {
  let providingMacros: [Macro.Type] = [EntryMacro.self]
}

// Stand-in for the SwiftUICore `@Entry` macro implementation that ships with
// Xcode as libSwiftUIMacros.dylib. Built against swift-syntax 603.0.2 under
// the `CompilerSwiftSyntax*` module names the CLT toolchain preloads.
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

public struct EntryMacro: PeerMacro, AccessorMacro {
  public static func expansion(
    of node: AttributeSyntax,
    providingPeersOf declaration: some DeclSyntaxProtocol,
    in context: some MacroExpansionContext
  ) throws -> [DeclSyntax] {
    guard let varDecl = declaration.as(VariableDeclSyntax.self),
      varDecl.bindingSpecifier.text == "var",
      let binding = varDecl.bindings.first,
      let pattern = binding.pattern.as(IdentifierPatternSyntax.self),
      let type = binding.typeAnnotation?.type,
      let initializer = binding.initializer?.value
    else {
      return []
    }
    let name = pattern.identifier.text
    return [
      """
      private struct __Key_\(raw: name): SwiftUI.EnvironmentKey {
        static var defaultValue: \(type) { \(initializer) }
      }
      """
    ]
  }

  public static func expansion(
    of node: AttributeSyntax,
    providingAccessorsOf declaration: some DeclSyntaxProtocol,
    in context: some MacroExpansionContext
  ) throws -> [AccessorDeclSyntax] {
    guard let varDecl = declaration.as(VariableDeclSyntax.self),
      varDecl.bindingSpecifier.text == "var",
      let binding = varDecl.bindings.first,
      let pattern = binding.pattern.as(IdentifierPatternSyntax.self)
    else {
      return []
    }
    let name = pattern.identifier.text
    return [
      "get { self[__Key_\(raw: name).self] }",
      "set { self[__Key_\(raw: name).self] = newValue }",
    ]
  }
}
